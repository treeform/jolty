#include <Jolt/Jolt.h>

#include <Jolt/RegisterTypes.h>
#include <Jolt/Core/Factory.h>
#include <Jolt/Core/TempAllocator.h>
#include <Jolt/Core/JobSystemThreadPool.h>

#include <Jolt/Physics/PhysicsSystem.h>
#include <Jolt/Physics/Body/BodyCreationSettings.h>
#include <Jolt/Physics/Body/BodyInterface.h>
#include <Jolt/Physics/Body/BodyLock.h>
#include <Jolt/Physics/Body/BodyLockInterface.h>

#include <Jolt/Physics/Collision/Shape/BoxShape.h>
#include <Jolt/Physics/Collision/Shape/SphereShape.h>
#include <Jolt/Physics/Collision/Shape/CylinderShape.h>
#include <Jolt/Physics/Collision/Shape/CapsuleShape.h>
#include <Jolt/Physics/Collision/Shape/TaperedCapsuleShape.h>
#include <Jolt/Physics/Collision/Shape/TaperedCylinderShape.h>
#include <Jolt/Physics/Collision/Shape/Shape.h>
#include <Jolt/Physics/Collision/Shape/MutableCompoundShape.h>
#include <Jolt/Physics/Collision/Shape/OffsetCenterOfMassShape.h>
#include <Jolt/Physics/Collision/Shape/HeightFieldShape.h>
#include <Jolt/Physics/Collision/Shape/MeshShape.h>
#include <Jolt/Geometry/IndexedTriangle.h>

#include <Jolt/Math/Mat44.h>
// Auto-generated from JoltPhysics headers by tools/generate_api.nim.
// Do not edit manually.

struct ShapeObj;
struct MutableCompoundShapeSettingsObj;
struct PhysicsSystemObj;
struct BodyInterfaceObj;
struct BodyIDObj;
struct BodyCreationSettingsObj;

struct JoltFloat3 { float x, y, z; };
struct JoltFloat4 { float x, y, z, w; };
struct JoltQuat { float x, y, z, w; };
struct JoltMat44 { float m[16]; };

static_assert(sizeof(JPH::Quat) == sizeof(JoltQuat), "Quat layout drifted");


static JPH::Shape *toJPHShape(ShapeObj *shape) {
    return reinterpret_cast<JPH::Shape *>(shape);
}

static const JPH::Shape *toJPHShape(const ShapeObj *shape) {
    return reinterpret_cast<const JPH::Shape *>(shape);
}

static JPH::MutableCompoundShapeSettings *toJPHCompoundSettings(MutableCompoundShapeSettingsObj *settings) {
    return reinterpret_cast<JPH::MutableCompoundShapeSettings *>(settings);
}

static JPH::BodyInterface *toJPHBodyInterface(BodyInterfaceObj *bi) {
    return reinterpret_cast<JPH::BodyInterface *>(bi);
}

static JPH::BodyID *toJPHBodyID(BodyIDObj *id) {
    return reinterpret_cast<JPH::BodyID *>(id);
}

static JPH::BodyCreationSettings *toJPHBodyCreationSettings(BodyCreationSettingsObj *settings) {
    return reinterpret_cast<JPH::BodyCreationSettings *>(settings);
}

// Math bridge helpers
static JPH::Mat44 toJPHMat(const JoltMat44& m) {
    return JPH::Mat44(
        JPH::Vec4(m.m[0], m.m[1], m.m[2], m.m[3]),
        JPH::Vec4(m.m[4], m.m[5], m.m[6], m.m[7]),
        JPH::Vec4(m.m[8], m.m[9], m.m[10], m.m[11]),
        JPH::Vec4(m.m[12], m.m[13], m.m[14], m.m[15])
    );
}

static JoltMat44 fromJPHMat(const JPH::Mat44& m) {
    JoltMat44 result;
    for (int c = 0; c < 4; c++) {
        JPH::Vec4 col = m.GetColumn4(c);
        result.m[c*4+0] = col.GetX();
        result.m[c*4+1] = col.GetY();
        result.m[c*4+2] = col.GetZ();
        result.m[c*4+3] = col.GetW();
    }
    return result;
}

// ------------------------------------------------------------
// Minimal "everything collides with everything" layer plumbing
// ------------------------------------------------------------

namespace Layers
{
    static constexpr JPH::ObjectLayer ALL = 0;
    static constexpr JPH::ObjectLayer NUM = 1;
}

namespace BroadPhaseLayers
{
    static constexpr JPH::BroadPhaseLayer ALL(0);
    static constexpr JPH::uint NUM = 1;
}

class BPLayerInterface final : public JPH::BroadPhaseLayerInterface
{
public:
    JPH::uint GetNumBroadPhaseLayers() const override { return BroadPhaseLayers::NUM; }

    JPH::BroadPhaseLayer GetBroadPhaseLayer(JPH::ObjectLayer) const override
    {
        return BroadPhaseLayers::ALL;
    }
};

class ObjectVsBPLayerFilter final : public JPH::ObjectVsBroadPhaseLayerFilter
{
public:
    bool ShouldCollide(JPH::ObjectLayer, JPH::BroadPhaseLayer) const override
    {
        return true;
    }
};

class MyObjectLayerPairFilter final : public JPH::ObjectLayerPairFilter
{
public:
    bool ShouldCollide(JPH::ObjectLayer inLayer1, JPH::ObjectLayer inLayer2) const override
    {
        return true;
    }
};

// ------------------------------------------------------------
// Nim Helpers
// ------------------------------------------------------------

struct MyPhysicsSystem
{
    JPH::PhysicsSystem*          physics;
    JPH::TempAllocatorImpl*      temp_allocator;
    JPH::JobSystemThreadPool*    job_system;
    BPLayerInterface*       bp_interface;
    ObjectVsBPLayerFilter*  obj_vs_bp;
    MyObjectLayerPairFilter* obj_vs_obj;
};

static MyPhysicsSystem *toJPHPhysicsSystem(PhysicsSystemObj *sys) {
    return reinterpret_cast<MyPhysicsSystem *>(sys);
}

extern "C" PhysicsSystemObj* newPhysicsSystem(int max_bodies, int max_pairs, int max_constraints)
{
    JPH::RegisterDefaultAllocator();
    JPH::Factory::sInstance = new JPH::Factory();
    JPH::RegisterTypes();

    MyPhysicsSystem* sys = new MyPhysicsSystem();
    sys->physics = new JPH::PhysicsSystem();
    sys->temp_allocator = new JPH::TempAllocatorImpl(10 * 1024 * 1024);
    sys->job_system = new JPH::JobSystemThreadPool(JPH::cMaxPhysicsJobs, JPH::cMaxPhysicsBarriers, std::thread::hardware_concurrency() - 1);
    sys->bp_interface = new BPLayerInterface();
    sys->obj_vs_bp = new ObjectVsBPLayerFilter();
    sys->obj_vs_obj = new MyObjectLayerPairFilter();

    sys->physics->Init(
        max_bodies,
        0,
        max_pairs,
        max_constraints,
        *sys->bp_interface,
        *sys->obj_vs_bp,
        *sys->obj_vs_obj
    );

    return reinterpret_cast<PhysicsSystemObj *>(sys);
}

extern "C" BodyInterfaceObj* bodyInterface(PhysicsSystemObj* sys)
{
    return reinterpret_cast<BodyInterfaceObj *>(&toJPHPhysicsSystem(sys)->physics->GetBodyInterface());
}

extern "C" void SetGravity(PhysicsSystemObj* sys, float x, float y, float z)
{
    toJPHPhysicsSystem(sys)->physics->SetGravity(JPH::Vec3(x, y, z));
}

extern "C" BodyIDObj* createAndAddBody(BodyInterfaceObj* bi, BodyCreationSettingsObj* settings, int activation)
{
    JPH::BodyID id = toJPHBodyInterface(bi)->CreateAndAddBody(*toJPHBodyCreationSettings(settings), (JPH::EActivation)activation);
    return reinterpret_cast<BodyIDObj *>(new JPH::BodyID(id));
}

extern "C" void RemoveBody(BodyInterfaceObj* bi, BodyIDObj* id)
{
    toJPHBodyInterface(bi)->RemoveBody(*toJPHBodyID(id));
}

extern "C" void DestroyBodyCreationSettings(BodyCreationSettingsObj* settings)
{
    delete toJPHBodyCreationSettings(settings);
}

extern "C" void ReleaseShapeReference(ShapeObj* shape)
{
    if (shape != nullptr) toJPHShape(shape)->Release();
}

extern "C" void DestroyBody(BodyInterfaceObj* bi, BodyIDObj* id)
{
    toJPHBodyInterface(bi)->DestroyBody(*toJPHBodyID(id));
    delete toJPHBodyID(id);
}

extern "C" void GetPosition(BodyInterfaceObj* bi, BodyIDObj* id, double* x, double* y, double* z)
{
    JPH::RVec3 pos = toJPHBodyInterface(bi)->GetPosition(*toJPHBodyID(id));
    *x = pos.GetX();
    *y = pos.GetY();
    *z = pos.GetZ();
}

extern "C" void GetLinearVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z)
{
    JPH::Vec3 velocity = toJPHBodyInterface(bi)->GetLinearVelocity(*toJPHBodyID(id));
    *x = velocity.GetX();
    *y = velocity.GetY();
    *z = velocity.GetZ();
}

extern "C" void GetAngularVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z)
{
    JPH::Vec3 velocity = toJPHBodyInterface(bi)->GetAngularVelocity(*toJPHBodyID(id));
    *x = velocity.GetX();
    *y = velocity.GetY();
    *z = velocity.GetZ();
}

extern "C" void GetRotation(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z, float* w)
{
    JPH::Quat q = toJPHBodyInterface(bi)->GetRotation(*toJPHBodyID(id));
    *x = q.GetX();
    *y = q.GetY();
    *z = q.GetZ();
    *w = q.GetW();
}

extern "C" void GetPointInWorld(BodyInterfaceObj* bi, BodyIDObj* id, float lx, float ly, float lz, double* x, double* y, double* z)
{
    JPH::RVec3 pos = toJPHBodyInterface(bi)->GetPosition(*toJPHBodyID(id));
    JPH::Quat rot = toJPHBodyInterface(bi)->GetRotation(*toJPHBodyID(id));
    JPH::Vec3 local(lx, ly, lz);
    JPH::RVec3 world = pos + JPH::RVec3(rot * local);
    *x = world.GetX();
    *y = world.GetY();
    *z = world.GetZ();
}

extern "C" float GetBodyMass(PhysicsSystemObj* sys, BodyIDObj* id)
{
    MyPhysicsSystem* actual = toJPHPhysicsSystem(sys);
    JPH::BodyLockRead lock(actual->physics->GetBodyLockInterfaceNoLock(), *toJPHBodyID(id));
    if (!lock.Succeeded())
        return 0.0f;

    const JPH::Body &body = lock.GetBody();
    if (!body.IsDynamic())
        return 0.0f;

    const JPH::MotionProperties *motion = body.GetMotionProperties();
    if (motion == nullptr)
        return 0.0f;

    float inv_mass = motion->GetInverseMass();
    return inv_mass > 0.0f ? 1.0f / inv_mass : 0.0f;
}

extern "C" int SetBodyMass(PhysicsSystemObj* sys, BodyIDObj* id, float mass)
{
    if (!(mass > 0.0f) || !std::isfinite(mass)) return 0;
    auto *actual = toJPHPhysicsSystem(sys);
    JPH::BodyLockWrite lock(actual->physics->GetBodyLockInterface(), *toJPHBodyID(id));
    if (!lock.Succeeded() || !lock.GetBody().IsDynamic()) return 0;
    auto &body = lock.GetBody();
    auto properties = body.GetShape()->GetMassProperties();
    properties.ScaleToMass(mass);
    auto *motion = body.GetMotionProperties();
    motion->SetMassProperties(motion->GetAllowedDOFs(), properties);
    return 1;
}

extern "C" int GetInverseBodyInertia(PhysicsSystemObj* sys, BodyIDObj* id, float* values)
{
    auto *actual = toJPHPhysicsSystem(sys);
    JPH::BodyLockRead lock(actual->physics->GetBodyLockInterfaceNoLock(), *toJPHBodyID(id));
    if (!lock.Succeeded() || !lock.GetBody().IsDynamic()) return 0;
    const auto inverse = lock.GetBody().GetInverseInertia();
    for (int column = 0; column < 3; ++column)
        for (int row = 0; row < 3; ++row)
            values[column * 3 + row] = inverse(row, column);
    return 1;
}

extern "C" ShapeObj* WithShapeCenterOfMass(ShapeObj* shape, float x, float y, float z)
{
    auto *inner = toJPHShape(shape);
    auto *result = new JPH::OffsetCenterOfMassShape(inner,
        JPH::Vec3(x, y, z) - inner->GetCenterOfMass());
    result->AddRef();
    return reinterpret_cast<ShapeObj *>(result);
}

extern "C" int WereBodiesInContact(PhysicsSystemObj* sys, BodyIDObj* a, BodyIDObj* b)
{
    return toJPHPhysicsSystem(sys)->physics->WereBodiesInContact(*toJPHBodyID(a), *toJPHBodyID(b));
}

extern "C" void SetWorkerThreads(PhysicsSystemObj* sys, int count)
{
    toJPHPhysicsSystem(sys)->job_system->SetNumThreads(std::max(0, count));
}

extern "C" void GetShapeCenterOfMass(ShapeObj* shape, float* x, float* y, float* z)
{
    JPH::Vec3 com = toJPHShape(shape)->GetCenterOfMass();
    *x = com.GetX();
    *y = com.GetY();
    *z = com.GetZ();
}

extern "C" void GetCompoundSubShapePosition(ShapeObj* shape, int index, float* x, float* y, float* z)
{
    auto *compound = static_cast<JPH::CompoundShape *>(toJPHShape(shape));
    const auto &subshape = compound->GetSubShape((JPH::uint)index);
    JPH::Vec3 pos =
        subshape.GetPositionCOM()
        + compound->GetCenterOfMass()
        - subshape.GetRotation() * subshape.mShape->GetCenterOfMass();
    *x = pos.GetX();
    *y = pos.GetY();
    *z = pos.GetZ();
}

extern "C" void GetCompoundSubShapePositionCOM(ShapeObj* shape, int index, float* x, float* y, float* z)
{
    auto *compound = static_cast<JPH::CompoundShape *>(toJPHShape(shape));
    const auto &subshape = compound->GetSubShape((JPH::uint)index);
    JPH::Vec3 pos = subshape.GetPositionCOM();
    *x = pos.GetX();
    *y = pos.GetY();
    *z = pos.GetZ();
}

extern "C" void SetPosition(BodyInterfaceObj* bi, BodyIDObj* id, double x, double y, double z, int activation)
{
    toJPHBodyInterface(bi)->SetPosition(*toJPHBodyID(id), JPH::RVec3(x, y, z), (JPH::EActivation)activation);
}

extern "C" void SetRotation(BodyInterfaceObj* bi, BodyIDObj* id, float x, float y, float z, float w, int activation)
{
    toJPHBodyInterface(bi)->SetRotation(*toJPHBodyID(id), JPH::Quat(x, y, z, w), (JPH::EActivation)activation);
}

extern "C" void SetLinearAndAngularVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float lx, float ly, float lz, float ax, float ay, float az)
{
    toJPHBodyInterface(bi)->SetLinearAndAngularVelocity(*toJPHBodyID(id), JPH::Vec3(lx, ly, lz), JPH::Vec3(ax, ay, az));
}

extern "C" void ApplyForce(BodyInterfaceObj* bi, BodyIDObj* id, float fx, float fy, float fz)
{
    toJPHBodyInterface(bi)->AddForce(*toJPHBodyID(id), JPH::Vec3(fx, fy, fz), JPH::EActivation::Activate);
}

extern "C" void ApplyForceAtPosition(BodyInterfaceObj* bi, BodyIDObj* id, float fx, float fy, float fz, double px, double py, double pz)
{
    JPH::Vec3 force(fx, fy, fz);
    JPH::RVec3 point(px, py, pz);
    JPH::RVec3 com = toJPHBodyInterface(bi)->GetCenterOfMassPosition(*toJPHBodyID(id));
    JPH::Vec3 torque = JPH::Vec3(point - com).Cross(force);
    toJPHBodyInterface(bi)->AddForceAndTorque(*toJPHBodyID(id), force, torque, JPH::EActivation::Activate);
}

extern "C" void Update(PhysicsSystemObj* sys, float dt, int num_sub_steps)
{
    MyPhysicsSystem* actual = toJPHPhysicsSystem(sys);
    actual->physics->Update(dt, num_sub_steps, actual->temp_allocator, actual->job_system);
}

extern "C" void OptimizeBroadPhase(PhysicsSystemObj* sys)
{
    toJPHPhysicsSystem(sys)->physics->OptimizeBroadPhase();
}

extern "C" void Destroy(PhysicsSystemObj* sys)
{
    MyPhysicsSystem* actual = toJPHPhysicsSystem(sys);
    delete actual->physics;
    delete actual->temp_allocator;
    delete actual->job_system;
    delete actual->bp_interface;
    delete actual->obj_vs_bp;
    delete actual->obj_vs_obj;
    delete actual;

    JPH::UnregisterTypes();
    delete JPH::Factory::sInstance;
    JPH::Factory::sInstance = nullptr;
}

extern "C" ShapeObj* newBoxShape(float x, float y, float z)
{
    return reinterpret_cast<ShapeObj *>(new JPH::BoxShape(JPH::Vec3(x, y, z)));
}

extern "C" ShapeObj* newSphereShape(float radius)
{
    return reinterpret_cast<ShapeObj *>(new JPH::SphereShape(radius));
}

extern "C" ShapeObj* newCylinderShape(float half_height, float radius)
{
    return reinterpret_cast<ShapeObj *>(new JPH::CylinderShape(half_height, radius));
}

extern "C" ShapeObj* newCapsuleShape(float half_height, float radius)
{
    return reinterpret_cast<ShapeObj *>(new JPH::CapsuleShape(half_height, radius));
}

extern "C" ShapeObj* newTaperedCapsuleShape(float half_height, float top_radius, float bottom_radius)
{
    JPH::TaperedCapsuleShapeSettings settings(half_height, top_radius, bottom_radius);
    JPH::Shape::ShapeResult result = settings.Create();
    if (result.HasError())
        return nullptr;
    JPH::Shape* shape = result.Get().GetPtr();
    shape->AddRef(); // keep alive beyond result scope
    return reinterpret_cast<ShapeObj *>(shape);
}

extern "C" ShapeObj* newTaperedCylinderShape(float half_height, float top_radius, float bottom_radius)
{
    JPH::TaperedCylinderShapeSettings settings(half_height, top_radius, bottom_radius);
    JPH::Shape::ShapeResult result = settings.Create();
    if (result.HasError())
        return nullptr;
    JPH::Shape* shape = result.Get().GetPtr();
    shape->AddRef(); // keep alive beyond result scope
    return reinterpret_cast<ShapeObj *>(shape);
}

extern "C" MutableCompoundShapeSettingsObj* newMutableCompoundShapeSettings()
{
    return reinterpret_cast<MutableCompoundShapeSettingsObj *>(new JPH::MutableCompoundShapeSettings());
}

extern "C" ShapeObj* newMeshShape(const float* vertices, int vertex_count, const uint32_t* indices, int index_count)
{
    using namespace JPH;
    if (vertices == nullptr || indices == nullptr || vertex_count <= 0 || index_count <= 0 || (index_count % 3) != 0)
        return nullptr;

    Array<Float3> verts;
    verts.reserve((uint32)vertex_count);
    for (int i = 0; i < vertex_count; ++i)
    {
        const float* v = vertices + i * 3;
        verts.push_back(Float3(v[0], v[1], v[2]));
    }

    Array<IndexedTriangle> tris;
    tris.reserve((uint32)index_count / 3);
    for (int i = 0; i < index_count; i += 3)
    {
        tris.push_back(IndexedTriangle(indices[i + 0], indices[i + 1], indices[i + 2]));
    }

    MeshShapeSettings settings(verts, tris);
    Shape::ShapeResult result = settings.Create();
    if (result.HasError())
        return nullptr;
    Shape* shape = result.Get().GetPtr();
    shape->AddRef();
    return reinterpret_cast<ShapeObj *>(shape);
}

extern "C" void compoundAddShape(MutableCompoundShapeSettingsObj* settings, float px, float py, float pz, float qx, float qy, float qz, float qw, ShapeObj* shape)
{
    toJPHCompoundSettings(settings)->AddShape(JPH::Vec3(px, py, pz), JPH::Quat(qx, qy, qz, qw), toJPHShape(shape));
}

extern "C" ShapeObj* compoundCreateShape(MutableCompoundShapeSettingsObj* settings)
{
    JPH::Shape::ShapeResult result = toJPHCompoundSettings(settings)->Create();
    if (result.HasError())
        return nullptr;
    JPH::Shape* shape = result.Get().GetPtr();
    shape->AddRef();
    return reinterpret_cast<ShapeObj *>(shape);
}

extern "C" void destroyMutableCompoundShapeSettings(MutableCompoundShapeSettingsObj* settings)
{
    delete toJPHCompoundSettings(settings);
}

extern "C" ShapeObj* newHeightFieldShape(const float* samples, int sample_count, float offset_x, float offset_y, float offset_z, float scale_x, float scale_y, float scale_z)
{
    using namespace JPH;
    HeightFieldShapeSettings settings(samples, Vec3(offset_x, offset_y, offset_z), Vec3(scale_x, scale_y, scale_z), (uint32)sample_count);
    Shape::ShapeResult result = settings.Create();
    if (result.HasError())
        return nullptr;
    Shape* shape = result.Get().GetPtr();
    shape->AddRef();
    return reinterpret_cast<ShapeObj *>(shape);
}

extern "C" BodyCreationSettingsObj* newBodyCreationSettings(ShapeObj* shape, double px, double py, double pz, float rx, float ry, float rz, float rw, int motion_type, int layer)
{
    return reinterpret_cast<BodyCreationSettingsObj *>(
        new JPH::BodyCreationSettings(toJPHShape(shape), JPH::RVec3(px, py, pz), JPH::Quat(rx, ry, rz, rw), (JPH::EMotionType)motion_type, (JPH::ObjectLayer)layer)
    );
}

extern "C" void bodyCreationSettingsSetFriction(BodyCreationSettingsObj* settings, float friction)
{
    toJPHBodyCreationSettings(settings)->mFriction = friction;
}

extern "C" void bodyCreationSettingsSetRestitution(BodyCreationSettingsObj* settings, float restitution)
{
    toJPHBodyCreationSettings(settings)->mRestitution = restitution;
}

extern "C" void bodyCreationSettingsSetOverrideMassProperties(BodyCreationSettingsObj* settings, int value)
{
    toJPHBodyCreationSettings(settings)->mOverrideMassProperties = (JPH::EOverrideMassProperties)value;
}

extern "C" void bodyCreationSettingsSetOverrideMass(BodyCreationSettingsObj* settings, float mass)
{
    toJPHBodyCreationSettings(settings)->mMassPropertiesOverride.mMass = mass;
}

extern "C" void bodyCreationSettingsSetLinearDamping(BodyCreationSettingsObj* settings, float damping)
{
    toJPHBodyCreationSettings(settings)->mLinearDamping = damping;
}

extern "C" void bodyCreationSettingsSetAngularDamping(BodyCreationSettingsObj* settings, float damping)
{
    toJPHBodyCreationSettings(settings)->mAngularDamping = damping;
}

extern "C" void bodyCreationSettingsSetMaxLinearVelocity(BodyCreationSettingsObj* settings, float velocity)
{
    toJPHBodyCreationSettings(settings)->mMaxLinearVelocity = velocity;
}

extern "C" void bodyCreationSettingsSetMaxAngularVelocity(BodyCreationSettingsObj* settings, float velocity)
{
    toJPHBodyCreationSettings(settings)->mMaxAngularVelocity = velocity;
}

// ------------------------------------------------------------
// Math bridge functions
// ------------------------------------------------------------

extern "C" JoltMat44 joltMat44Identity() {
    return fromJPHMat(JPH::Mat44::sIdentity());
}

extern "C" JoltMat44 joltMat44FromMemory(
    float m0, float m1, float m2, float m3,
    float m4, float m5, float m6, float m7,
    float m8, float m9, float m10, float m11,
    float m12, float m13, float m14, float m15)
{
    JoltMat44 result = {{m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15}};
    return result;
}

extern "C" JoltMat44 joltMat44Scale(float sx, float sy, float sz) {
    return fromJPHMat(JPH::Mat44::sScale(JPH::Vec3(sx, sy, sz)));
}

extern "C" JoltMat44 joltMat44Translation(float tx, float ty, float tz) {
    return fromJPHMat(JPH::Mat44::sTranslation(JPH::Vec3(tx, ty, tz)));
}

extern "C" JoltMat44 joltMat44RotationX(float angle) {
    return fromJPHMat(JPH::Mat44::sRotationX(angle));
}

extern "C" JoltMat44 joltMat44RotationY(float angle) {
    return fromJPHMat(JPH::Mat44::sRotationY(angle));
}

extern "C" JoltMat44 joltMat44RotationZ(float angle) {
    return fromJPHMat(JPH::Mat44::sRotationZ(angle));
}

extern "C" JoltMat44 joltMat44Multiply(JoltMat44* a, JoltMat44* b) {
    JPH::Mat44 ja = toJPHMat(*a);
    JPH::Mat44 jb = toJPHMat(*b);
    return fromJPHMat(ja * jb);
}

extern "C" JoltFloat3 joltMat44MultiplyVec3(JoltMat44* m, float x, float y, float z) {
    JPH::Mat44 jm = toJPHMat(*m);
    JPH::Vec3 result = jm * JPH::Vec3(x, y, z);
    return {result.GetX(), result.GetY(), result.GetZ()};
}

extern "C" JoltFloat4 joltMat44MultiplyVec4(JoltMat44* m, float x, float y, float z, float w) {
    JPH::Mat44 jm = toJPHMat(*m);
    JPH::Vec4 result = jm * JPH::Vec4(x, y, z, w);
    return {result.GetX(), result.GetY(), result.GetZ(), result.GetW()};
}

extern "C" JoltMat44 joltMat44GetRotationSafe(JoltMat44* m) {
    JPH::Mat44 jm = toJPHMat(*m);
    return fromJPHMat(jm.GetRotation());
}

extern "C" JoltQuat joltMat44GetQuaternion(JoltMat44* m) {
    JPH::Mat44 jm = toJPHMat(*m);
    JPH::Quat q = jm.GetQuaternion();
    return {q.GetX(), q.GetY(), q.GetZ(), q.GetW()};
}

extern "C" JoltMat44 joltMat44FromQuat(float x, float y, float z, float w) {
    return fromJPHMat(JPH::Mat44::sRotation(JPH::Quat(x, y, z, w)));
}

extern "C" float joltMat44Get(JoltMat44* m, int row, int col) {
    JPH::Mat44 jm = toJPHMat(*m);
    return jm(row, col);
}

extern "C" JoltMat44 joltMat44Perspective(float fovy, float aspect, float near, float far) {
    return fromJPHMat(JPH::Mat44::sPerspective(fovy, aspect, near, far));
}

extern "C" JoltMat44 joltMat44LookAt(float posX, float posY, float posZ,
                                      float targetX, float targetY, float targetZ,
                                      float upX, float upY, float upZ) {
    return fromJPHMat(JPH::Mat44::sLookAt(
        JPH::Vec3(posX, posY, posZ),
        JPH::Vec3(targetX, targetY, targetZ),
        JPH::Vec3(upX, upY, upZ)));
}

extern "C" JoltFloat3 joltQuatGetEulerAngles(float x, float y, float z, float w) {
    JPH::Vec3 angles = JPH::Quat(x, y, z, w).GetEulerAngles();
    return {angles.GetX(), angles.GetY(), angles.GetZ()};
}

extern "C" JoltMat44 joltMat44Inverse(JoltMat44* m) {
    JPH::Mat44 jm = toJPHMat(*m);
    return fromJPHMat(jm.Inversed());
}

extern "C" JoltFloat3 joltVec3Cross(float ax, float ay, float az, float bx, float by, float bz) {
    JPH::Vec3 result = JPH::Vec3(ax, ay, az).Cross(JPH::Vec3(bx, by, bz));
    return {result.GetX(), result.GetY(), result.GetZ()};
}

extern "C" JoltQuat joltQuatSlerp(float ax, float ay, float az, float aw,
                                   float bx, float by, float bz, float bw, float t) {
    JPH::Quat result = JPH::Quat(ax, ay, az, aw).SLERP(JPH::Quat(bx, by, bz, bw), t);
    return {result.GetX(), result.GetY(), result.GetZ(), result.GetW()};
}

extern "C" JoltQuat joltQuatFromTo(float fromX, float fromY, float fromZ,
                                    float toX, float toY, float toZ) {
    JPH::Quat result = JPH::Quat::sFromTo(
        JPH::Vec3(fromX, fromY, fromZ).Normalized(),
        JPH::Vec3(toX, toY, toZ).Normalized());
    return {result.GetX(), result.GetY(), result.GetZ(), result.GetW()};
}

extern "C" JoltQuat joltQuatInverse(float x, float y, float z, float w) {
    JPH::Quat result = JPH::Quat(x, y, z, w).Inversed();
    return {result.GetX(), result.GetY(), result.GetZ(), result.GetW()};
}

extern "C" JoltFloat4 joltQuatGetAxisAngle(float x, float y, float z, float w) {
    JPH::Vec3 axis;
    float angle;
    JPH::Quat(x, y, z, w).GetAxisAngle(axis, angle);
    return {axis.GetX(), axis.GetY(), axis.GetZ(), angle};
}

extern "C" JoltFloat3 joltVec3Normalize(float x, float y, float z) {
    JPH::Vec3 v = JPH::Vec3(x, y, z).Normalized();
    return {v.GetX(), v.GetY(), v.GetZ()};
}

extern "C" JoltQuat joltQuatIdentity() {
    return {0.0f, 0.0f, 0.0f, 1.0f};
}

extern "C" JoltQuat joltQuatRotation(float ax, float ay, float az, float angle) {
    JPH::Quat q = JPH::Quat::sRotation(JPH::Vec3(ax, ay, az), angle);
    return {q.GetX(), q.GetY(), q.GetZ(), q.GetW()};
}

extern "C" JoltQuat joltQuatMultiply(float ax, float ay, float az, float aw,
                                      float bx, float by, float bz, float bw) {
    JPH::Quat qa(ax, ay, az, aw);
    JPH::Quat qb(bx, by, bz, bw);
    JPH::Quat result = qa * qb;
    return {result.GetX(), result.GetY(), result.GetZ(), result.GetW()};
}

extern "C" JoltFloat3 joltQuatRotateVec3(float qx, float qy, float qz, float qw,
                                          float vx, float vy, float vz) {
    JPH::Quat q(qx, qy, qz, qw);
    JPH::Vec3 v(vx, vy, vz);
    JPH::Vec3 result = q * v;
    return {result.GetX(), result.GetY(), result.GetZ()};
}
