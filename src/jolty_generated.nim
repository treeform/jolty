import std/[os, strutils]

const
  packageRoot = currentSourcePath.parentDir().parentDir()
  joltDir = packageRoot / "JoltPhysics"
  joltInclude = joltDir.replace("\\", "/")
  joltRoot = joltInclude & "/"
  generatedCppPath = currentSourcePath.parentDir().replace("\\", "/") & "/jolty_generated.cpp"

{.passC: "-DJPH_DOUBLE_PRECISION".}
{.passC: "-I" & joltInclude.}
{.compile: joltRoot & "Jolt/RegisterTypes.cpp".}
{.compile: joltRoot & "Jolt/AABBTree/AABBTreeBuilder.cpp".}
{.compile: joltRoot & "Jolt/Core/Color.cpp".}
{.compile: joltRoot & "Jolt/Core/Factory.cpp".}
{.compile: joltRoot & "Jolt/Core/IssueReporting.cpp".}
# {.compile: joltRoot & "Jolt/Core/JobSystemSingleThreaded.cpp".}
{.compile: joltRoot & "Jolt/Core/JobSystemThreadPool.cpp".}
{.compile: joltRoot & "Jolt/Core/JobSystemWithBarrier.cpp".}
{.compile: joltRoot & "Jolt/Core/LinearCurve.cpp".}
{.compile: joltRoot & "Jolt/Core/Memory.cpp".}
# {.compile: joltRoot & "Jolt/Core/Profiler.cpp".}
{.compile: joltRoot & "Jolt/Core/RTTI.cpp".}
{.compile: joltRoot & "Jolt/Core/Semaphore.cpp".}
{.compile: joltRoot & "Jolt/Core/StringTools.cpp".}
# {.compile: joltRoot & "Jolt/Core/TickCounter.cpp".}
{.compile: joltRoot & "Jolt/Geometry/ConvexHullBuilder.cpp".}
{.compile: joltRoot & "Jolt/Geometry/ConvexHullBuilder2D.cpp".}
{.compile: joltRoot & "Jolt/Geometry/Indexify.cpp".}
{.compile: joltRoot & "Jolt/Geometry/OrientedBox.cpp".}
# {.compile: joltRoot & "Jolt/Math/Vec3.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStream.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStreamBinaryIn.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStreamBinaryOut.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStreamIn.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStreamOut.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStreamTextIn.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/ObjectStreamTextOut.cpp".}
{.compile: joltRoot & "Jolt/ObjectStream/SerializableObject.cpp".}
# {.compile: joltRoot & "Jolt/ObjectStream/TypeDeclarations.cpp".}
# {.compile: joltRoot & "Jolt/Physics/DeterminismLog.cpp".}
{.compile: joltRoot & "Jolt/Physics/IslandBuilder.cpp".}
{.compile: joltRoot & "Jolt/Physics/LargeIslandSplitter.cpp".}
{.compile: joltRoot & "Jolt/Physics/PhysicsScene.cpp".}
{.compile: joltRoot & "Jolt/Physics/PhysicsSystem.cpp".}
{.compile: joltRoot & "Jolt/Physics/PhysicsUpdateContext.cpp".}
# {.compile: joltRoot & "Jolt/Physics/StateRecorderImpl.cpp".}
{.compile: joltRoot & "Jolt/Physics/Body/Body.cpp".}
{.compile: joltRoot & "Jolt/Physics/Body/BodyCreationSettings.cpp".}
{.compile: joltRoot & "Jolt/Physics/Body/BodyInterface.cpp".}
{.compile: joltRoot & "Jolt/Physics/Body/BodyManager.cpp".}
{.compile: joltRoot & "Jolt/Physics/Body/MassProperties.cpp".}
{.compile: joltRoot & "Jolt/Physics/Body/MotionProperties.cpp".}
# {.compile: joltRoot & "Jolt/Physics/Character/Character.cpp".}
# {.compile: joltRoot & "Jolt/Physics/Character/CharacterBase.cpp".}
# {.compile: joltRoot & "Jolt/Physics/Character/CharacterVirtual.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/CastConvexVsTriangles.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/CastSphereVsTriangles.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/CollideConvexVsTriangles.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/CollideSphereVsTriangles.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/CollisionDispatch.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/CollisionGroup.cpp".}
# {.compile: joltRoot & "Jolt/Physics/Collision/EstimateCollisionResponse.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/GroupFilter.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/GroupFilterTable.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/ManifoldBetweenTwoFaces.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/NarrowPhaseQuery.cpp".}
# {.compile: joltRoot & "Jolt/Physics/Collision/NarrowPhaseStats.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/PhysicsMaterial.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/PhysicsMaterialSimple.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/TransformedShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/BroadPhase/BroadPhase.cpp".}
# {.compile: joltRoot & "Jolt/Physics/Collision/BroadPhase/BroadPhaseBruteForce.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/BroadPhase/BroadPhaseQuadTree.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/BroadPhase/QuadTree.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/BoxShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/CapsuleShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/CompoundShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/ConvexHullShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/ConvexShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/CylinderShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/DecoratedShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/EmptyShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/HeightFieldShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/MeshShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/MutableCompoundShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/OffsetCenterOfMassShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/PlaneShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/RotatedTranslatedShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/ScaledShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/Shape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/SphereShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/StaticCompoundShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/TaperedCapsuleShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/TaperedCylinderShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Collision/Shape/TriangleShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/ConeConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/Constraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/ConstraintManager.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/ContactConstraintManager.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/DistanceConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/FixedConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/GearConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/HingeConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/MotorSettings.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/PathConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/PathConstraintPath.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/PathConstraintPathHermite.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/PointConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/PulleyConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/RackAndPinionConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/SixDOFConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/SliderConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/SpringSettings.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/SwingTwistConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Constraints/TwoBodyConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Ragdoll/Ragdoll.cpp".}
{.compile: joltRoot & "Jolt/Physics/SoftBody/SoftBodyCreationSettings.cpp".}
{.compile: joltRoot & "Jolt/Physics/SoftBody/SoftBodyMotionProperties.cpp".}
{.compile: joltRoot & "Jolt/Physics/SoftBody/SoftBodyShape.cpp".}
{.compile: joltRoot & "Jolt/Physics/SoftBody/SoftBodySharedSettings.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/MotorcycleController.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/TrackedVehicleController.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleAntiRollBar.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleCollisionTester.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleConstraint.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleController.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleDifferential.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleEngine.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleTrack.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/VehicleTransmission.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/Wheel.cpp".}
{.compile: joltRoot & "Jolt/Physics/Vehicle/WheeledVehicleController.cpp".}
# {.compile: joltRoot & "Jolt/Renderer/DebugRenderer.cpp".}
# {.compile: joltRoot & "Jolt/Renderer/DebugRendererPlayback.cpp".}
# {.compile: joltRoot & "Jolt/Renderer/DebugRendererRecorder.cpp".}
# {.compile: joltRoot & "Jolt/Renderer/DebugRendererSimple.cpp".}
{.compile: joltRoot & "Jolt/Skeleton/SkeletalAnimation.cpp".}
{.compile: joltRoot & "Jolt/Skeleton/Skeleton.cpp".}
{.compile: joltRoot & "Jolt/Skeleton/SkeletonMapper.cpp".}
{.compile: joltRoot & "Jolt/Skeleton/SkeletonPose.cpp".}
{.compile: joltRoot & "Jolt/TriangleSplitter/TriangleSplitter.cpp".}
{.compile: joltRoot & "Jolt/TriangleSplitter/TriangleSplitterBinning.cpp".}
{.compile: joltRoot & "Jolt/TriangleSplitter/TriangleSplitterMean.cpp".}


{.compile: generatedCppPath.}

{.emit: """
typedef struct ShapeObj ShapeObj;
typedef struct MutableCompoundShapeSettingsObj MutableCompoundShapeSettingsObj;
typedef struct PhysicsSystemObj PhysicsSystemObj;
typedef struct BodyInterfaceObj BodyInterfaceObj;
typedef struct BodyIDObj BodyIDObj;
typedef struct BodyCreationSettingsObj BodyCreationSettingsObj;

typedef struct JoltFloat3 { float x; float y; float z; } JoltFloat3;
typedef struct JoltFloat4 { float x; float y; float z; float w; } JoltFloat4;
typedef struct JoltQuat { float x; float y; float z; float w; } JoltQuat;
typedef struct JoltMat44 { float m[16]; } JoltMat44;

extern PhysicsSystemObj* newPhysicsSystem(int max_bodies, int max_pairs, int max_constraints);
extern BodyInterfaceObj* bodyInterface(PhysicsSystemObj* sys);
extern BodyIDObj* createAndAddBody(BodyInterfaceObj* bi, BodyCreationSettingsObj* settings, int activation);
extern void RemoveBody(BodyInterfaceObj* bi, BodyIDObj* id);
extern void DestroyBody(BodyInterfaceObj* bi, BodyIDObj* id);
extern void SetGravity(PhysicsSystemObj* sys, float x, float y, float z);
extern void GetPosition(BodyInterfaceObj* bi, BodyIDObj* id, double* x, double* y, double* z);
extern void GetLinearVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z);
extern void GetAngularVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z);
extern void GetRotation(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z, float* w);
extern void GetPointInWorld(BodyInterfaceObj* bi, BodyIDObj* id, float lx, float ly, float lz, double* x, double* y, double* z);
extern float GetBodyMass(PhysicsSystemObj* sys, BodyIDObj* id);
extern int SetBodyMass(PhysicsSystemObj* sys, BodyIDObj* id, float mass);
extern int GetInverseBodyInertia(PhysicsSystemObj* sys, BodyIDObj* id, float* values);
extern ShapeObj* WithShapeCenterOfMass(ShapeObj* shape, float x, float y, float z);
extern void DestroyBodyCreationSettings(BodyCreationSettingsObj* settings);
extern void ReleaseShapeReference(ShapeObj* shape);
extern int WereBodiesInContact(PhysicsSystemObj* sys, BodyIDObj* a, BodyIDObj* b);
extern void SetWorkerThreads(PhysicsSystemObj* sys, int count);
extern void GetShapeCenterOfMass(ShapeObj* shape, float* x, float* y, float* z);
extern void GetCompoundSubShapePosition(ShapeObj* shape, int index, float* x, float* y, float* z);
extern void GetCompoundSubShapePositionCOM(ShapeObj* shape, int index, float* x, float* y, float* z);
extern void SetPosition(BodyInterfaceObj* bi, BodyIDObj* id, double x, double y, double z, int activation);
extern void SetRotation(BodyInterfaceObj* bi, BodyIDObj* id, float x, float y, float z, float w, int activation);
extern void SetLinearAndAngularVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float lx, float ly, float lz, float ax, float ay, float az);
extern void ApplyForce(BodyInterfaceObj* bi, BodyIDObj* id, float fx, float fy, float fz);
extern void ApplyForceAtPosition(BodyInterfaceObj* bi, BodyIDObj* id, float fx, float fy, float fz, double px, double py, double pz);
extern void Update(PhysicsSystemObj* sys, float dt, int num_sub_steps);
extern void OptimizeBroadPhase(PhysicsSystemObj* sys);
extern void Destroy(PhysicsSystemObj* sys);
extern ShapeObj* newBoxShape(float x, float y, float z);
extern ShapeObj* newSphereShape(float radius);
extern ShapeObj* newCylinderShape(float half_height, float radius);
extern ShapeObj* newCapsuleShape(float half_height, float radius);
extern ShapeObj* newTaperedCapsuleShape(float half_height, float top_radius, float bottom_radius);
extern ShapeObj* newTaperedCylinderShape(float half_height, float top_radius, float bottom_radius);
extern MutableCompoundShapeSettingsObj* newMutableCompoundShapeSettings(void);
extern ShapeObj* newMeshShape(const float* vertices, int vertex_count, const uint32_t* indices, int index_count);
extern void compoundAddShape(MutableCompoundShapeSettingsObj* settings, float px, float py, float pz, float qx, float qy, float qz, float qw, ShapeObj* shape);
extern ShapeObj* compoundCreateShape(MutableCompoundShapeSettingsObj* settings);
extern void destroyMutableCompoundShapeSettings(MutableCompoundShapeSettingsObj* settings);
extern ShapeObj* newHeightFieldShape(const float* samples, int sample_count, float offset_x, float offset_y, float offset_z, float scale_x, float scale_y, float scale_z);
extern BodyCreationSettingsObj* newBodyCreationSettings(ShapeObj* shape, double px, double py, double pz, float rx, float ry, float rz, float rw, int motion_type, int layer);
extern void bodyCreationSettingsSetFriction(BodyCreationSettingsObj* settings, float friction);
extern void bodyCreationSettingsSetRestitution(BodyCreationSettingsObj* settings, float restitution);
extern void bodyCreationSettingsSetOverrideMassProperties(BodyCreationSettingsObj* settings, int value);
extern void bodyCreationSettingsSetOverrideMass(BodyCreationSettingsObj* settings, float mass);
extern void bodyCreationSettingsSetLinearDamping(BodyCreationSettingsObj* settings, float damping);
extern void bodyCreationSettingsSetAngularDamping(BodyCreationSettingsObj* settings, float damping);
extern void bodyCreationSettingsSetMaxLinearVelocity(BodyCreationSettingsObj* settings, float velocity);
extern void bodyCreationSettingsSetMaxAngularVelocity(BodyCreationSettingsObj* settings, float velocity);
extern JoltMat44 joltMat44Identity(void);
extern JoltMat44 joltMat44FromMemory(float m0, float m1, float m2, float m3, float m4, float m5, float m6, float m7, float m8, float m9, float m10, float m11, float m12, float m13, float m14, float m15);
extern JoltMat44 joltMat44Scale(float sx, float sy, float sz);
extern JoltMat44 joltMat44Translation(float tx, float ty, float tz);
extern JoltMat44 joltMat44RotationX(float angle);
extern JoltMat44 joltMat44RotationY(float angle);
extern JoltMat44 joltMat44RotationZ(float angle);
extern JoltMat44 joltMat44Multiply(JoltMat44* a, JoltMat44* b);
extern JoltFloat3 joltMat44MultiplyVec3(JoltMat44* m, float x, float y, float z);
extern JoltFloat4 joltMat44MultiplyVec4(JoltMat44* m, float x, float y, float z, float w);
extern JoltMat44 joltMat44GetRotationSafe(JoltMat44* m);
extern JoltQuat joltMat44GetQuaternion(JoltMat44* m);
extern JoltMat44 joltMat44FromQuat(float x, float y, float z, float w);
extern float joltMat44Get(JoltMat44* m, int row, int col);
extern JoltMat44 joltMat44Perspective(float fovy, float aspect, float near_plane, float far_plane);
extern JoltMat44 joltMat44LookAt(float posX, float posY, float posZ, float targetX, float targetY, float targetZ, float upX, float upY, float upZ);
extern JoltFloat3 joltQuatGetEulerAngles(float x, float y, float z, float w);
extern JoltMat44 joltMat44Inverse(JoltMat44* m);
extern JoltFloat3 joltVec3Cross(float ax, float ay, float az, float bx, float by, float bz);
extern JoltQuat joltQuatSlerp(float ax, float ay, float az, float aw, float bx, float by, float bz, float bw, float t);
extern JoltQuat joltQuatFromTo(float fromX, float fromY, float fromZ, float toX, float toY, float toZ);
extern JoltQuat joltQuatInverse(float x, float y, float z, float w);
extern JoltFloat4 joltQuatGetAxisAngle(float x, float y, float z, float w);
extern JoltFloat3 joltVec3Normalize(float x, float y, float z);
extern JoltQuat joltQuatIdentity(void);
extern JoltQuat joltQuatRotation(float ax, float ay, float az, float angle);
extern JoltQuat joltQuatMultiply(float ax, float ay, float az, float aw, float bx, float by, float bz, float bw);
extern JoltFloat3 joltQuatRotateVec3(float qx, float qy, float qz, float qw, float vx, float vy, float vz);
""".}

import vmath

# Math bridge types
type
  ObjectLayer* = uint16
  JoltFloat3* {.importc: "JoltFloat3", bycopy.} = object
    x*, y*, z*: float32
  JoltFloat4* {.importc: "JoltFloat4", bycopy.} = object
    x*, y*, z*, w*: float32
  JoltQuat* {.importc: "JoltQuat", bycopy.} = object
    x*, y*, z*, w*: float32
  JoltMat44* {.importc: "JoltMat44", bycopy.} = object
    m*: array[16, float32]

# Math bridge procs
proc joltMat44Identity*(): JoltMat44 {.importc, nodecl.}
proc joltMat44FromMemory*(m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44Scale*(sx, sy, sz: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44Translation*(tx, ty, tz: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44RotationX*(angle: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44RotationY*(angle: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44RotationZ*(angle: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44Multiply*(a, b: ptr JoltMat44): JoltMat44 {.importc, nodecl.}
proc joltMat44MultiplyVec3*(m: ptr JoltMat44; x, y, z: float32): JoltFloat3 {.importc, nodecl.}
proc joltMat44MultiplyVec4*(m: ptr JoltMat44; x, y, z, w: float32): JoltFloat4 {.importc, nodecl.}
proc joltMat44GetRotationSafe*(m: ptr JoltMat44): JoltMat44 {.importc, nodecl.}
proc joltMat44GetQuaternion*(m: ptr JoltMat44): JoltQuat {.importc, nodecl.}
proc joltMat44FromQuat*(x, y, z, w: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44Get*(m: ptr JoltMat44; row, col: int32): float32 {.importc, nodecl.}
proc joltMat44Perspective*(fovy, aspect, near, far: float32): JoltMat44 {.importc, nodecl.}
proc joltMat44LookAt*(posX, posY, posZ, targetX, targetY, targetZ, upX, upY, upZ: float32): JoltMat44 {.importc, nodecl.}
proc joltQuatGetEulerAngles*(x, y, z, w: float32): JoltFloat3 {.importc, nodecl.}
proc joltMat44Inverse*(m: ptr JoltMat44): JoltMat44 {.importc, nodecl.}
proc joltVec3Cross*(ax, ay, az, bx, by, bz: float32): JoltFloat3 {.importc, nodecl.}
proc joltQuatSlerp*(ax, ay, az, aw, bx, by, bz, bw, t: float32): JoltQuat {.importc, nodecl.}
proc joltQuatFromTo*(fromX, fromY, fromZ, toX, toY, toZ: float32): JoltQuat {.importc, nodecl.}
proc joltQuatInverse*(x, y, z, w: float32): JoltQuat {.importc, nodecl.}
proc joltQuatGetAxisAngle*(x, y, z, w: float32): JoltFloat4 {.importc, nodecl.}
proc joltVec3Normalize*(x, y, z: float32): JoltFloat3 {.importc, nodecl.}
proc joltQuatIdentity*(): JoltQuat {.importc, nodecl.}
proc joltQuatRotation*(ax, ay, az, angle: float32): JoltQuat {.importc, nodecl.}
proc joltQuatMultiply*(ax, ay, az, aw, bx, by, bz, bw: float32): JoltQuat {.importc, nodecl.}
proc joltQuatRotateVec3*(qx, qy, qz, qw, vx, vy, vz: float32): JoltFloat3 {.importc, nodecl.}

const Static* = 0
const Kinematic* = 1
const Dynamic* = 2
const AllLayers* = 0

type
  RVec3* = DVec3
  ShapeObj {.importc: "ShapeObj".} = object
  Shape* = pointer
  BoxShape* = Shape
  SphereShape* = Shape
  CylinderShape* = Shape
  CapsuleShape* = Shape
  TaperedCapsuleShape* = Shape
  TaperedCylinderShape* = Shape
  MutableCompoundShapeSettingsObj {.importc: "MutableCompoundShapeSettingsObj".} = object
  MutableCompoundShapeSettings* = pointer
  HeightFieldShape* = Shape

  PhysicsSystemObj {.importc: "PhysicsSystemObj".} = object
  PhysicsSystem* = pointer

  BodyInterfaceObj {.importc: "BodyInterfaceObj".} = object
  BodyInterface* = pointer

  BodyIDObj {.importc: "BodyIDObj".} = object
  BodyID* = pointer

  BodyCreationSettingsObj {.importc: "BodyCreationSettingsObj".} = object
  BodyCreationSettings* = pointer

  EActivation* = distinct int
  EOverrideMassProperties* = distinct int32
  EMotionType* = distinct int32
const Activate* = EActivation(0)
const DontActivate* = EActivation(1)
const CalculateMassAndInertia* = EOverrideMassProperties(0)
const CalculateInertia* = EOverrideMassProperties(1)
const MassAndInertiaProvided* = EOverrideMassProperties(2)

proc toRVec3*(value: Vec3): RVec3 =
  dvec3(value.x.float64, value.y.float64, value.z.float64)

proc toVec3(value: RVec3): Vec3 =
  vec3(value.x.float32, value.y.float32, value.z.float32)

proc toVec3(value: JoltFloat3): Vec3 =
  vec3(value.x, value.y, value.z)

proc toVec4(value: JoltFloat4): Vec4 =
  vec4(value.x, value.y, value.z, value.w)

proc toJoltQuat(rot: Quat): JoltQuat =
  ## VMath 3.x and Jolt use the same quaternion convention and component order.
  ## This is a direct passthrough, not a handedness flip or transpose-style fixup.
  JoltQuat(x: rot.x, y: rot.y, z: rot.z, w: rot.w)

proc toVMathQuat(rot: JoltQuat): Quat =
  ## Jolt quaternions map directly back into VMath.
  quat(rot.x, rot.y, rot.z, rot.w)

proc toJoltMat44(m: Mat4): JoltMat44 =
  ## Jolt Mat44 and modern VMath Mat4 share the same stored 16-scalar layout.
  ## This copies the matrix exactly as stored, with no transpose or axis remap.
  for col in 0 ..< 4:
    for row in 0 ..< 4:
      result.m[col * 4 + row] = m[row, col]

proc toMat4(m: JoltMat44): Mat4 =
  ## Jolt Mat44 and modern VMath Mat4 share the same stored 16-scalar layout.
  ## This copies the matrix exactly as stored, with no transpose or axis remap.
  for col in 0 ..< 4:
    for row in 0 ..< 4:
      result[row, col] = m.m[col * 4 + row]

proc newPhysicsSystemRaw(maxBodies: int, maxPairs: int, maxConstraints: int): PhysicsSystem {.importc: "newPhysicsSystem", nodecl.}
proc bodyInterfaceRaw(physics: PhysicsSystem): BodyInterface {.importc: "bodyInterface", nodecl.}
proc createAndAddBodyRaw(bi: BodyInterface, settings: BodyCreationSettings, activation: EActivation): BodyID {.importc: "createAndAddBody", nodecl.}
proc removeBodyRaw(bi: BodyInterface, bodyId: BodyID) {.importc: "RemoveBody", nodecl.}
proc destroyBodyRaw(bi: BodyInterface, bodyId: BodyID) {.importc: "DestroyBody", nodecl.}

proc newPhysicsSystem*(maxBodies: int, maxPairs: int, maxConstraints: int): PhysicsSystem =
  newPhysicsSystemRaw(maxBodies, maxPairs, maxConstraints)

proc bodyInterface*(physics: PhysicsSystem): BodyInterface =
  bodyInterfaceRaw(physics)

proc createAndAddBody*(bi: BodyInterface, settings: BodyCreationSettings, activation: EActivation): BodyID =
  createAndAddBodyRaw(bi, settings, activation)

proc removeBody*(bi: BodyInterface, bodyId: BodyID) =
  removeBodyRaw(bi, bodyId)

proc destroyBody*(bi: BodyInterface, bodyId: BodyID) =
  destroyBodyRaw(bi, bodyId)
proc setGravity*(physics: PhysicsSystem, gravity: Vec3) =
  proc setGravityInternal(physics: PhysicsSystem, x, y, z: float32) {.importc: "SetGravity", nodecl.}
  setGravityInternal(physics, gravity.x, gravity.y, gravity.z)

proc setPosition*(bi: BodyInterface, bodyId: BodyID, pos: RVec3, activation: EActivation = Activate) =
  proc setPositionInternal(bi: BodyInterface, bodyId: BodyID, x, y, z: float64, activation: int) {.importc: "SetPosition", nodecl.}
  setPositionInternal(bi, bodyId, pos.x, pos.y, pos.z, activation.int)

proc setPosition*(bi: BodyInterface, bodyId: BodyID, pos: Vec3, activation: EActivation = Activate) =
  bi.setPosition(bodyId, pos.toRVec3, activation)

proc setRotation*(bi: BodyInterface, bodyId: BodyID, rot: Quat, activation: EActivation = Activate) =
  proc setRotationInternal(bi: BodyInterface, bodyId: BodyID, x, y, z, w: float32, activation: int) {.importc: "SetRotation", nodecl.}
  let joltRot = normalize(rot).toJoltQuat
  setRotationInternal(
    bi,
    bodyId,
    joltRot.x,
    joltRot.y,
    joltRot.z,
    joltRot.w,
    activation.int
  )

proc setLinearAndAngularVelocity*(bi: BodyInterface, bodyId: BodyID, linear, angular: Vec3) =
  proc setLinearAndAngularVelocityInternal(bi: BodyInterface, bodyId: BodyID, lx, ly, lz, ax, ay, az: float32) {.importc: "SetLinearAndAngularVelocity", nodecl.}
  setLinearAndAngularVelocityInternal(bi, bodyId, linear.x, linear.y, linear.z, angular.x, angular.y, angular.z)

proc addForce*(bi: BodyInterface, bodyId: BodyID, force: Vec3) =
  proc addForceInternal(bi: BodyInterface, bodyId: BodyID, fx, fy, fz: float32) {.importc: "ApplyForce", nodecl.}
  addForceInternal(bi, bodyId, force.x, force.y, force.z)

proc addForceAtPosition*(bi: BodyInterface, bodyId: BodyID, force: Vec3, point: RVec3) =
  proc addForceAtPositionInternal(bi: BodyInterface, bodyId: BodyID, fx, fy, fz: float32, px, py, pz: float64) {.importc: "ApplyForceAtPosition", nodecl.}
  addForceAtPositionInternal(bi, bodyId, force.x, force.y, force.z, point.x, point.y, point.z)

proc addForceAtPosition*(bi: BodyInterface, bodyId: BodyID, force, point: Vec3) =
  bi.addForceAtPosition(bodyId, force, point.toRVec3)

proc getPosition*(bi: BodyInterface, bodyId: BodyID): RVec3 =
  var x, y, z: float64
  proc getPositionInternal(bi: BodyInterface, bodyId: BodyID, x, y, z: ptr float64) {.importc: "GetPosition", nodecl.}
  getPositionInternal(bi, bodyId, addr x, addr y, addr z)
  result = dvec3(x, y, z)

proc getLinearVelocity*(bi: BodyInterface, bodyId: BodyID): Vec3 =
  var x, y, z: float32
  proc getLinearVelocityInternal(bi: BodyInterface, bodyId: BodyID, x, y, z: ptr float32) {.importc: "GetLinearVelocity", nodecl.}
  getLinearVelocityInternal(bi, bodyId, addr x, addr y, addr z)
  result = vec3(x, y, z)

proc getAngularVelocity*(bi: BodyInterface, bodyId: BodyID): Vec3 =
  var x, y, z: float32
  proc getAngularVelocityInternal(bi: BodyInterface, bodyId: BodyID, x, y, z: ptr float32) {.importc: "GetAngularVelocity", nodecl.}
  getAngularVelocityInternal(bi, bodyId, addr x, addr y, addr z)
  result = vec3(x, y, z)

proc getRotation*(bi: BodyInterface, bodyId: BodyID): Quat =
  var x, y, z, w: float32
  proc getRotationInternal(bi: BodyInterface, bodyId: BodyID, x, y, z, w: ptr float32) {.importc: "GetRotation", nodecl.}
  getRotationInternal(bi, bodyId, addr x, addr y, addr z, addr w)
  result = JoltQuat(x: x, y: y, z: z, w: w).toVMathQuat

proc getPointInWorld*(bi: BodyInterface, bodyId: BodyID, localPoint: Vec3): RVec3 =
  var x, y, z: float64
  proc getPointInWorldInternal(
    bi: BodyInterface,
    bodyId: BodyID,
    lx, ly, lz: float32,
    x, y, z: ptr float64
  ) {.importc: "GetPointInWorld", nodecl.}
  getPointInWorldInternal(
    bi,
    bodyId,
    localPoint.x,
    localPoint.y,
    localPoint.z,
    addr x,
    addr y,
    addr z
  )
  result = dvec3(x, y, z)

proc getBodyMass*(physics: PhysicsSystem, bodyId: BodyID): float32 =
  proc getBodyMassInternal(physics: PhysicsSystem, bodyId: BodyID): float32 {.importc: "GetBodyMass", nodecl.}
  getBodyMassInternal(physics, bodyId)

proc getShapeCenterOfMass*(shape: Shape): Vec3 =
  var x, y, z: float32
  proc getShapeCenterOfMassInternal(shape: Shape, x, y, z: ptr float32) {.importc: "GetShapeCenterOfMass", nodecl.}
  getShapeCenterOfMassInternal(shape, addr x, addr y, addr z)
  result = vec3(x, y, z)

proc getCompoundSubShapePosition*(shape: Shape, index: int): Vec3 =
  var x, y, z: float32
  proc getCompoundSubShapePositionInternal(shape: Shape, index: int, x, y, z: ptr float32) {.importc: "GetCompoundSubShapePosition", nodecl.}
  getCompoundSubShapePositionInternal(shape, index, addr x, addr y, addr z)
  result = vec3(x, y, z)

proc getCompoundSubShapePositionCOM*(shape: Shape, index: int): Vec3 =
  var x, y, z: float32
  proc getCompoundSubShapePositionCOMInternal(shape: Shape, index: int, x, y, z: ptr float32) {.importc: "GetCompoundSubShapePositionCOM", nodecl.}
  getCompoundSubShapePositionCOMInternal(shape, index, addr x, addr y, addr z)
  result = vec3(x, y, z)

proc updateRaw(physics: PhysicsSystem, dt: float, numSubSteps: int) {.importc: "Update", nodecl.}
proc optimizeBroadPhaseRaw(physics: PhysicsSystem) {.importc: "OptimizeBroadPhase", nodecl.}
proc destroyRaw(physics: PhysicsSystem) {.importc: "Destroy", nodecl.}

proc update*(physics: PhysicsSystem, dt: float, numSubSteps: int) =
  updateRaw(physics, dt, numSubSteps)

proc optimizeBroadPhase*(physics: PhysicsSystem) =
  optimizeBroadPhaseRaw(physics)

proc destroy*(physics: PhysicsSystem) =
  destroyRaw(physics)

proc newBoxShape*(size: Vec3): BoxShape =
  proc newBoxShapeInternal(x, y, z: float32): BoxShape {.importc: "newBoxShape", nodecl.}
  newBoxShapeInternal(size.x, size.y, size.z)

proc newSphereShape*(radius: float32): SphereShape =
  proc newSphereShapeInternal(radius: float32): SphereShape {.importc: "newSphereShape", nodecl.}
  newSphereShapeInternal(radius)

proc newCylinderShape*(halfHeight, radius: float32): CylinderShape =
  proc newCylinderShapeInternal(halfHeight, radius: float32): CylinderShape {.importc: "newCylinderShape", nodecl.}
  newCylinderShapeInternal(halfHeight, radius)

proc newCapsuleShape*(halfHeight, radius: float32): CapsuleShape =
  proc newCapsuleShapeInternal(halfHeight, radius: float32): CapsuleShape {.importc: "newCapsuleShape", nodecl.}
  newCapsuleShapeInternal(halfHeight, radius)

proc newTaperedCapsuleShape*(halfHeight, topRadius, bottomRadius: float32): TaperedCapsuleShape =
  proc newTaperedCapsuleShapeInternal(halfHeight, topRadius, bottomRadius: float32): TaperedCapsuleShape {.importc: "newTaperedCapsuleShape", nodecl.}
  newTaperedCapsuleShapeInternal(halfHeight, topRadius, bottomRadius)

proc newTaperedCylinderShape*(halfHeight, topRadius, bottomRadius: float32): TaperedCylinderShape =
  proc newTaperedCylinderShapeInternal(halfHeight, topRadius, bottomRadius: float32): TaperedCylinderShape {.importc: "newTaperedCylinderShape", nodecl.}
  newTaperedCylinderShapeInternal(halfHeight, topRadius, bottomRadius)

proc newMeshShape*(vertices: ptr float32, vertexCount: int, indices: ptr uint32, indexCount: int): Shape =
  proc newMeshShapeInternal(vertices: ptr float32, vertexCount: int, indices: ptr uint32, indexCount: int): Shape {.importc: "newMeshShape", nodecl.}
  newMeshShapeInternal(vertices, vertexCount, indices, indexCount)

proc newMutableCompoundShapeSettingsRaw(): MutableCompoundShapeSettings {.importc: "newMutableCompoundShapeSettings", nodecl.}
proc compoundAddShape*(settings: MutableCompoundShapeSettings, pos: Vec3, rot: Quat, shape: Shape) =
  proc compoundAddShapeInternal(settings: MutableCompoundShapeSettings, px, py, pz, qx, qy, qz, qw: float32, shape: Shape) {.importc: "compoundAddShape", nodecl.}
  let joltRot = normalize(rot).toJoltQuat
  compoundAddShapeInternal(
    settings,
    pos.x,
    pos.y,
    pos.z,
    joltRot.x,
    joltRot.y,
    joltRot.z,
    joltRot.w,
    shape
  )
proc compoundCreateShapeRaw(settings: MutableCompoundShapeSettings): Shape {.importc: "compoundCreateShape", nodecl.}
proc destroyMutableCompoundShapeSettingsRaw(settings: MutableCompoundShapeSettings) {.importc: "destroyMutableCompoundShapeSettings", nodecl.}

proc newMutableCompoundShapeSettings*(): MutableCompoundShapeSettings =
  newMutableCompoundShapeSettingsRaw()

proc compoundCreateShape*(settings: MutableCompoundShapeSettings): Shape =
  compoundCreateShapeRaw(settings)

proc destroyMutableCompoundShapeSettings*(settings: MutableCompoundShapeSettings) =
  destroyMutableCompoundShapeSettingsRaw(settings)
proc newHeightFieldShape*(samples: ptr float32, sampleCount: int, offset, scale: Vec3): HeightFieldShape =
  proc newHeightFieldShapeInternal(samples: ptr float32, sampleCount: int, offsetX, offsetY, offsetZ, scaleX, scaleY, scaleZ: float32): HeightFieldShape {.importc: "newHeightFieldShape", nodecl.}
  newHeightFieldShapeInternal(samples, sampleCount, offset.x, offset.y, offset.z, scale.x, scale.y, scale.z)

proc newBodyCreationSettings*(shape: Shape, position: RVec3, rotation: Quat, motionType: int, layer: int): BodyCreationSettings =
  proc newBodyCreationSettingsInternal(shape: Shape, px, py, pz: float64, rx, ry, rz, rw: float32, motionType, layer: int): BodyCreationSettings {.importc: "newBodyCreationSettings", nodecl.}
  let joltRot = normalize(rotation).toJoltQuat
  newBodyCreationSettingsInternal(
    shape,
    position.x,
    position.y,
    position.z,
    joltRot.x,
    joltRot.y,
    joltRot.z,
    joltRot.w,
    motionType,
    layer
  )

proc newBodyCreationSettings*(shape: Shape, position: Vec3, rotation: Quat, motionType: int, layer: int): BodyCreationSettings =
  newBodyCreationSettings(shape, position.toRVec3, rotation, motionType, layer)

proc bodyCreationSettingsSetFriction(settings: BodyCreationSettings, friction: float32) {.importc, nodecl.}
proc bodyCreationSettingsSetRestitution(settings: BodyCreationSettings, restitution: float32) {.importc, nodecl.}
proc bodyCreationSettingsSetOverrideMassProperties(settings: BodyCreationSettings, value: int32) {.importc, nodecl.}
proc bodyCreationSettingsSetOverrideMass(settings: BodyCreationSettings, mass: float32) {.importc, nodecl.}
proc bodyCreationSettingsSetLinearDamping(settings: BodyCreationSettings, damping: float32) {.importc, nodecl.}
proc bodyCreationSettingsSetAngularDamping(settings: BodyCreationSettings, damping: float32) {.importc, nodecl.}
proc bodyCreationSettingsSetMaxLinearVelocity(settings: BodyCreationSettings, velocity: float32) {.importc, nodecl.}
proc bodyCreationSettingsSetMaxAngularVelocity(settings: BodyCreationSettings, velocity: float32) {.importc, nodecl.}

proc `friction=`*(settings: BodyCreationSettings, friction: float32) =
  bodyCreationSettingsSetFriction(settings, friction)

proc `restitution=`*(settings: BodyCreationSettings, restitution: float32) =
  bodyCreationSettingsSetRestitution(settings, restitution)

proc `overrideMassProperties=`*(settings: BodyCreationSettings, value: EOverrideMassProperties) =
  bodyCreationSettingsSetOverrideMassProperties(settings, value.int32)

proc `overrideMass=`*(settings: BodyCreationSettings, mass: float32) =
  bodyCreationSettingsSetOverrideMass(settings, mass)
proc `mass=`*(settings: BodyCreationSettings, mass: float32) =
  settings.overrideMassProperties = CalculateInertia
  settings.overrideMass = mass
proc `linearDamping=`*(settings: BodyCreationSettings, damping: float32) =
  bodyCreationSettingsSetLinearDamping(settings, damping)

proc `angularDamping=`*(settings: BodyCreationSettings, damping: float32) =
  bodyCreationSettingsSetAngularDamping(settings, damping)

proc `maxLinearVelocity=`*(settings: BodyCreationSettings, velocity: float32) =
  bodyCreationSettingsSetMaxLinearVelocity(settings, velocity)

proc `maxAngularVelocity=`*(settings: BodyCreationSettings, velocity: float32) =
  bodyCreationSettingsSetMaxAngularVelocity(settings, velocity)


type
  BodyCreationSettingsData* = object

template isNil*(value: typed): bool =
  cast[pointer](value) == nil
