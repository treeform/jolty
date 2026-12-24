// Wheeled vehicles over Jolt's VehicleConstraint. Plain C entry points, so the
// bindings link from both `nim c` and `nim cpp`.
#include <Jolt/Jolt.h>
#include <Jolt/Physics/PhysicsSystem.h>
#include <Jolt/Physics/Body/BodyLock.h>
#include <Jolt/Physics/Vehicle/VehicleConstraint.h>
#include <Jolt/Physics/Vehicle/VehicleCollisionTester.h>
#include <Jolt/Physics/Vehicle/WheeledVehicleController.h>

using namespace JPH;

// Field order matches WheelSettings and VehicleSettings in vehicles.nim.
struct JoltyWheel {
    float position[3];
    float radius, width;
    float suspensionMin, suspensionMax, frequency, damping;
    float maxSteer, brakeTorque, handBrakeTorque;
    float forwardGrip, sideGrip;
    float inertia;
};

struct JoltyVehicle {
    float forward[3];
    float up[3];
    float maxTorque, minRpm, maxRpm, engineInertia;
    float shiftUpRpm, shiftDownRpm, switchTime, clutchStrength;
    float finalDrive, reverseRatio, limitedSlip;
    float frontTorque;
    float antiRoll;
    float maxPitchRoll;
    float slideGrip;
    int gearCount;
    float gears[8];
};

struct Vehicle {
    PhysicsSystem *physics;
    BodyID body;
    Ref<VehicleConstraint> constraint;
    WheeledVehicleController *controller;
};

// The bridge's world object starts with its PhysicsSystem pointer.
static PhysicsSystem *systemOf(void *world) { return *reinterpret_cast<PhysicsSystem **>(world); }
static Vec3 vec(const float *v) { return Vec3(v[0], v[1], v[2]); }

static void scaleCurve(LinearCurve &curve, float grip)
{
    for (LinearCurve::Point &p : curve.mPoints) p.mY *= grip;
}

extern "C" void *joltyNewVehicle(void *world, void *bodyHandle, const JoltyWheel *wheels, int wheelCount, const JoltyVehicle *spec)
{
    // Wheels come in left and right pairs, front axle first.
    if (wheelCount < 2 || wheelCount > 16 || wheelCount % 2 != 0) return nullptr;
    if (spec->gearCount < 1 || spec->gearCount > 8) return nullptr;
    PhysicsSystem *physics = systemOf(world);
    BodyID id = *reinterpret_cast<BodyID *>(bodyHandle);

    VehicleConstraintSettings settings;
    settings.mForward = vec(spec->forward);
    settings.mUp = vec(spec->up);
    settings.mMaxPitchRollAngle = spec->maxPitchRoll;
    for (int i = 0; i < wheelCount; ++i) {
        const JoltyWheel &from = wheels[i];
        WheelSettingsWV *wheel = new WheelSettingsWV;
        wheel->mPosition = vec(from.position);
        wheel->mSuspensionDirection = -settings.mUp;
        wheel->mSteeringAxis = settings.mUp;
        wheel->mWheelUp = settings.mUp;
        wheel->mWheelForward = settings.mForward;
        wheel->mRadius = from.radius;
        wheel->mWidth = from.width;
        wheel->mSuspensionMinLength = from.suspensionMin;
        wheel->mSuspensionMaxLength = from.suspensionMax;
        wheel->mSuspensionSpring.mFrequency = from.frequency;
        wheel->mSuspensionSpring.mDamping = from.damping;
        wheel->mMaxSteerAngle = from.maxSteer;
        wheel->mMaxBrakeTorque = from.brakeTorque;
        wheel->mMaxHandBrakeTorque = from.handBrakeTorque;
        wheel->mInertia = from.inertia;
        scaleCurve(wheel->mLongitudinalFriction, from.forwardGrip);
        scaleCurve(wheel->mLateralFriction, from.sideGrip);
        settings.mWheels.push_back(wheel);
    }

    WheeledVehicleControllerSettings *drive = new WheeledVehicleControllerSettings;
    settings.mController = drive;
    drive->mEngine.mMaxTorque = spec->maxTorque;
    drive->mEngine.mMinRPM = spec->minRpm;
    drive->mEngine.mMaxRPM = spec->maxRpm;
    drive->mEngine.mInertia = spec->engineInertia;
    drive->mTransmission.mShiftUpRPM = spec->shiftUpRpm;
    drive->mTransmission.mShiftDownRPM = spec->shiftDownRpm;
    drive->mTransmission.mSwitchTime = spec->switchTime;
    drive->mTransmission.mClutchStrength = spec->clutchStrength;
    drive->mTransmission.mGearRatios.clear();
    for (int i = 0; i < spec->gearCount; ++i) drive->mTransmission.mGearRatios.push_back(spec->gears[i]);
    drive->mTransmission.mReverseGearRatios = { -spec->reverseRatio };
    drive->mDifferentialLimitedSlipRatio = spec->limitedSlip;
    // The first axle takes frontTorque of the engine. The rest share what is left.
    const int axles = wheelCount / 2;
    for (int i = 0; i < axles; ++i) {
        float share = axles == 1 ? 1.0f : i == 0 ? spec->frontTorque : (1.0f - spec->frontTorque) / float(axles - 1);
        if (share <= 0.0f) continue;
        VehicleDifferentialSettings differential;
        differential.mLeftWheel = i * 2;
        differential.mRightWheel = i * 2 + 1;
        differential.mDifferentialRatio = spec->finalDrive;
        differential.mLimitedSlipRatio = spec->limitedSlip;
        differential.mEngineTorqueRatio = share;
        drive->mDifferentials.push_back(differential);
    }
    if (spec->antiRoll > 0.0f)
        for (int i = 0; i < axles; ++i) {
            VehicleAntiRollBar bar;
            bar.mLeftWheel = i * 2;
            bar.mRightWheel = i * 2 + 1;
            bar.mStiffness = spec->antiRoll;
            settings.mAntiRollBars.push_back(bar);
        }

    Vehicle *vehicle = new Vehicle { physics, id, nullptr, nullptr };
    {
        BodyLockWrite lock(physics->GetBodyLockInterface(), id);
        if (!lock.Succeeded() || !lock.GetBody().IsDynamic()) {
            delete vehicle;
            return nullptr;
        }
        vehicle->constraint = new VehicleConstraint(lock.GetBody(), settings);
    }
    vehicle->controller = static_cast<WheeledVehicleController *>(vehicle->constraint->GetController());
    // A tyre that locks or spins loses its hold sideways. Jolt keeps the two
    // apart, which would leave the handbrake unable to swing the tail out.
    const float slide = spec->slideGrip;
    vehicle->controller->SetTireMaxImpulseCallback(
        [slide](uint, float &along, float &across, float load, float alongGrip, float acrossGrip, float slip, float, float) {
            along = alongGrip * load;
            float loss = Clamp((abs(slip) - 0.15f) / 0.6f, 0.0f, 1.0f);
            across = acrossGrip * load * (1.0f + (slide - 1.0f) * loss);
        });
    // A rolling cylinder rides over triangle edges that would trip a ray.
    vehicle->constraint->SetVehicleCollisionTester(new VehicleCollisionTesterCastCylinder(0));
    physics->AddConstraint(vehicle->constraint);
    physics->AddStepListener(vehicle->constraint);
    return vehicle;
}

extern "C" void joltyDestroyVehicle(void *handle)
{
    // Call before destroying the body or the world.
    Vehicle *vehicle = static_cast<Vehicle *>(handle);
    vehicle->physics->RemoveStepListener(vehicle->constraint);
    vehicle->physics->RemoveConstraint(vehicle->constraint);
    delete vehicle;
}

extern "C" void joltyVehicleInput(void *handle, float forward, float right, float brake, float handBrake)
{
    Vehicle *vehicle = static_cast<Vehicle *>(handle);
    vehicle->controller->SetDriverInput(forward, right, brake, handBrake);
    // A parked car sleeps. Any pedal wakes it.
    if (forward != 0.0f || right != 0.0f || brake != 0.0f || handBrake != 0.0f)
        vehicle->physics->GetBodyInterface().ActivateBody(vehicle->body);
}

// Rpm, gear (-1 reverse, 0 neutral), clutch friction and whether it is shifting.
extern "C" void joltyVehicleEngine(void *handle, float *values)
{
    const Vehicle *vehicle = static_cast<Vehicle *>(handle);
    const VehicleTransmission &gearbox = vehicle->controller->GetTransmission();
    values[0] = vehicle->controller->GetEngine().GetCurrentRPM();
    values[1] = float(gearbox.GetCurrentGear());
    values[2] = gearbox.GetClutchFriction();
    values[3] = gearbox.IsSwitchingGear() ? 1.0f : 0.0f;
}

// Bring the drive train to rest, for when a game puts the car somewhere else.
extern "C" void joltyVehicleReset(void *handle)
{
    Vehicle *vehicle = static_cast<Vehicle *>(handle);
    vehicle->controller->SetDriverInput(0.0f, 0.0f, 0.0f, 0.0f);
    vehicle->controller->GetEngine().SetCurrentRPM(vehicle->controller->GetEngine().mMinRPM);
    vehicle->controller->GetTransmission().Set(0, 1.0f);
    for (Wheel *wheel : vehicle->constraint->GetWheels()) wheel->SetAngularVelocity(0.0f);
}

// Suspension length, steer angle, roll angle, spin, contact, both slips and
// the suspension impulse of the last step.
extern "C" int joltyVehicleWheel(void *handle, int index, float *values)
{
    const Vehicle *vehicle = static_cast<Vehicle *>(handle);
    if (index < 0 || index >= int(vehicle->constraint->GetWheels().size())) return 0;
    const WheelWV *wheel = static_cast<const WheelWV *>(vehicle->constraint->GetWheel(uint(index)));
    values[0] = wheel->GetSuspensionLength();
    values[1] = wheel->GetSteerAngle();
    values[2] = wheel->GetRotationAngle();
    values[3] = wheel->GetAngularVelocity();
    values[4] = wheel->HasContact() ? 1.0f : 0.0f;
    values[5] = wheel->mLongitudinalSlip;
    values[6] = wheel->mLateralSlip;
    values[7] = wheel->GetSuspensionLambda();
    return 1;
}
