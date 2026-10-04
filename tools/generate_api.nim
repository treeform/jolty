import std/[os, re, strformat, strutils]

type
  EnumDef = object
    name: string
    baseType: string
    values: seq[string]

  BodyFieldDef = object
    cppType: string
    name: string

const
  GeneratedCppName = "jolty_generated.cpp"
  GeneratedNimName = "jolty_generated.nim"

  MotionTypeHeader = "Jolt/Physics/Body/MotionType.h"
  ActivationHeader = "Jolt/Physics/EActivation.h"
  OverrideMassHeader = "Jolt/Physics/Body/BodyCreationSettings.h"
  BodyCreationSettingsHeader = "Jolt/Physics/Body/BodyCreationSettings.h"

  CppIncludes = [
    "Jolt/Jolt.h",
    "Jolt/RegisterTypes.h",
    "Jolt/Core/Factory.h",
    "Jolt/Core/TempAllocator.h",
    "Jolt/Core/JobSystemThreadPool.h",
    "Jolt/Physics/PhysicsSystem.h",
    "Jolt/Physics/Body/BodyCreationSettings.h",
    "Jolt/Physics/Body/BodyInterface.h",
    "Jolt/Physics/Body/BodyLock.h",
    "Jolt/Physics/Body/BodyLockInterface.h",
    "Jolt/Physics/Collision/Shape/BoxShape.h",
    "Jolt/Physics/Collision/Shape/SphereShape.h",
    "Jolt/Physics/Collision/Shape/CylinderShape.h",
    "Jolt/Physics/Collision/Shape/CapsuleShape.h",
    "Jolt/Physics/Collision/Shape/TaperedCapsuleShape.h",
    "Jolt/Physics/Collision/Shape/TaperedCylinderShape.h",
    "Jolt/Physics/Collision/Shape/Shape.h",
    "Jolt/Physics/Collision/Shape/MutableCompoundShape.h",
    "Jolt/Physics/Collision/Shape/HeightFieldShape.h",
    "Jolt/Physics/Collision/Shape/MeshShape.h",
    "Jolt/Geometry/IndexedTriangle.h",
    "Jolt/Math/Mat44.h",
    "thread"
  ]

  JoltCppSources = [
    "Jolt/RegisterTypes.cpp",
    "Jolt/AABBTree/AABBTreeBuilder.cpp",
    "Jolt/Core/Color.cpp",
    "Jolt/Core/Factory.cpp",
    "Jolt/Core/IssueReporting.cpp",
    "Jolt/Core/JobSystemThreadPool.cpp",
    "Jolt/Core/JobSystemWithBarrier.cpp",
    "Jolt/Core/LinearCurve.cpp",
    "Jolt/Core/Memory.cpp",
    "Jolt/Core/RTTI.cpp",
    "Jolt/Core/Semaphore.cpp",
    "Jolt/Core/StringTools.cpp",
    "Jolt/Geometry/ConvexHullBuilder.cpp",
    "Jolt/Geometry/ConvexHullBuilder2D.cpp",
    "Jolt/Geometry/Indexify.cpp",
    "Jolt/Geometry/OrientedBox.cpp",
    "Jolt/ObjectStream/SerializableObject.cpp",
    "Jolt/Physics/IslandBuilder.cpp",
    "Jolt/Physics/LargeIslandSplitter.cpp",
    "Jolt/Physics/PhysicsScene.cpp",
    "Jolt/Physics/PhysicsSystem.cpp",
    "Jolt/Physics/PhysicsUpdateContext.cpp",
    "Jolt/Physics/Body/Body.cpp",
    "Jolt/Physics/Body/BodyCreationSettings.cpp",
    "Jolt/Physics/Body/BodyInterface.cpp",
    "Jolt/Physics/Body/BodyManager.cpp",
    "Jolt/Physics/Body/MassProperties.cpp",
    "Jolt/Physics/Body/MotionProperties.cpp",
    "Jolt/Physics/Collision/CastConvexVsTriangles.cpp",
    "Jolt/Physics/Collision/CastSphereVsTriangles.cpp",
    "Jolt/Physics/Collision/CollideConvexVsTriangles.cpp",
    "Jolt/Physics/Collision/CollideSphereVsTriangles.cpp",
    "Jolt/Physics/Collision/CollisionDispatch.cpp",
    "Jolt/Physics/Collision/CollisionGroup.cpp",
    "Jolt/Physics/Collision/GroupFilter.cpp",
    "Jolt/Physics/Collision/GroupFilterTable.cpp",
    "Jolt/Physics/Collision/ManifoldBetweenTwoFaces.cpp",
    "Jolt/Physics/Collision/NarrowPhaseQuery.cpp",
    "Jolt/Physics/Collision/PhysicsMaterial.cpp",
    "Jolt/Physics/Collision/PhysicsMaterialSimple.cpp",
    "Jolt/Physics/Collision/TransformedShape.cpp",
    "Jolt/Physics/Collision/BroadPhase/BroadPhase.cpp",
    "Jolt/Physics/Collision/BroadPhase/BroadPhaseQuadTree.cpp",
    "Jolt/Physics/Collision/BroadPhase/QuadTree.cpp",
    "Jolt/Physics/Collision/Shape/BoxShape.cpp",
    "Jolt/Physics/Collision/Shape/CapsuleShape.cpp",
    "Jolt/Physics/Collision/Shape/CompoundShape.cpp",
    "Jolt/Physics/Collision/Shape/ConvexHullShape.cpp",
    "Jolt/Physics/Collision/Shape/ConvexShape.cpp",
    "Jolt/Physics/Collision/Shape/CylinderShape.cpp",
    "Jolt/Physics/Collision/Shape/DecoratedShape.cpp",
    "Jolt/Physics/Collision/Shape/EmptyShape.cpp",
    "Jolt/Physics/Collision/Shape/HeightFieldShape.cpp",
    "Jolt/Physics/Collision/Shape/MeshShape.cpp",
    "Jolt/Physics/Collision/Shape/MutableCompoundShape.cpp",
    "Jolt/Physics/Collision/Shape/OffsetCenterOfMassShape.cpp",
    "Jolt/Physics/Collision/Shape/PlaneShape.cpp",
    "Jolt/Physics/Collision/Shape/RotatedTranslatedShape.cpp",
    "Jolt/Physics/Collision/Shape/ScaledShape.cpp",
    "Jolt/Physics/Collision/Shape/Shape.cpp",
    "Jolt/Physics/Collision/Shape/SphereShape.cpp",
    "Jolt/Physics/Collision/Shape/StaticCompoundShape.cpp",
    "Jolt/Physics/Collision/Shape/TaperedCapsuleShape.cpp",
    "Jolt/Physics/Collision/Shape/TaperedCylinderShape.cpp",
    "Jolt/Physics/Collision/Shape/TriangleShape.cpp",
    "Jolt/Physics/Constraints/ConeConstraint.cpp",
    "Jolt/Physics/Constraints/Constraint.cpp",
    "Jolt/Physics/Constraints/ConstraintManager.cpp",
    "Jolt/Physics/Constraints/ContactConstraintManager.cpp",
    "Jolt/Physics/Constraints/DistanceConstraint.cpp",
    "Jolt/Physics/Constraints/FixedConstraint.cpp",
    "Jolt/Physics/Constraints/GearConstraint.cpp",
    "Jolt/Physics/Constraints/HingeConstraint.cpp",
    "Jolt/Physics/Constraints/MotorSettings.cpp",
    "Jolt/Physics/Constraints/PathConstraint.cpp",
    "Jolt/Physics/Constraints/PathConstraintPath.cpp",
    "Jolt/Physics/Constraints/PathConstraintPathHermite.cpp",
    "Jolt/Physics/Constraints/PointConstraint.cpp",
    "Jolt/Physics/Constraints/PulleyConstraint.cpp",
    "Jolt/Physics/Constraints/RackAndPinionConstraint.cpp",
    "Jolt/Physics/Constraints/SixDOFConstraint.cpp",
    "Jolt/Physics/Constraints/SliderConstraint.cpp",
    "Jolt/Physics/Constraints/SpringSettings.cpp",
    "Jolt/Physics/Constraints/SwingTwistConstraint.cpp",
    "Jolt/Physics/Constraints/TwoBodyConstraint.cpp",
    "Jolt/Physics/Ragdoll/Ragdoll.cpp",
    "Jolt/Physics/SoftBody/SoftBodyCreationSettings.cpp",
    "Jolt/Physics/SoftBody/SoftBodyMotionProperties.cpp",
    "Jolt/Physics/SoftBody/SoftBodyShape.cpp",
    "Jolt/Physics/SoftBody/SoftBodySharedSettings.cpp",
    "Jolt/Physics/Vehicle/MotorcycleController.cpp",
    "Jolt/Physics/Vehicle/TrackedVehicleController.cpp",
    "Jolt/Physics/Vehicle/VehicleAntiRollBar.cpp",
    "Jolt/Physics/Vehicle/VehicleCollisionTester.cpp",
    "Jolt/Physics/Vehicle/VehicleConstraint.cpp",
    "Jolt/Physics/Vehicle/VehicleController.cpp",
    "Jolt/Physics/Vehicle/VehicleDifferential.cpp",
    "Jolt/Physics/Vehicle/VehicleEngine.cpp",
    "Jolt/Physics/Vehicle/VehicleTrack.cpp",
    "Jolt/Physics/Vehicle/VehicleTransmission.cpp",
    "Jolt/Physics/Vehicle/Wheel.cpp",
    "Jolt/Physics/Vehicle/WheeledVehicleController.cpp",
    "Jolt/Skeleton/SkeletalAnimation.cpp",
    "Jolt/Skeleton/Skeleton.cpp",
    "Jolt/Skeleton/SkeletonMapper.cpp",
    "Jolt/Skeleton/SkeletonPose.cpp",
    "Jolt/TriangleSplitter/TriangleSplitter.cpp",
    "Jolt/TriangleSplitter/TriangleSplitterBinning.cpp",
    "Jolt/TriangleSplitter/TriangleSplitterMean.cpp"
  ]

  ExpectedHeaderSnippets = [
    ("Jolt/Math/Mat44.h", "static JPH_INLINE Mat44\t\tsIdentity();"),
    ("Jolt/Math/Mat44.h", "JPH_INLINE Mat44\t\t\toperator * (Mat44Arg inM) const;"),
    ("Jolt/Math/Quat.h", "JPH_INLINE static Quat\t\tsRotation(Vec3Arg inAxis, float inAngle);"),
    ("Jolt/Math/Quat.h", "JPH_INLINE Quat\t\t\t\tSLERP(QuatArg inDestination, float inFraction) const;"),
    ("Jolt/Physics/Body/BodyInterface.h", "CreateAndAddBody"),
    ("Jolt/Physics/Body/BodyInterface.h", "SetRotation"),
    ("Jolt/Physics/PhysicsSystem.h", "SetGravity"),
    ("Jolt/Physics/Collision/Shape/TaperedCylinderShape.h", "TaperedCylinderShapeSettings")
  ]

proc findBlock(text: string; startMarker: string): string =
  let start = text.find(startMarker)
  if start < 0:
    return ""
  let braceStart = text.find('{', start)
  if braceStart < 0:
    return ""
  var depth = 0
  for i in braceStart ..< text.len:
    case text[i]
    of '{':
      inc depth
    of '}':
      dec depth
      if depth == 0:
        return text[braceStart + 1 ..< i]
    else:
      discard

proc extractEnumDef(headerText, enumName: string): EnumDef =
  let rx = re("enum class\\s+" & enumName & "(?:\\s*:\\s*([A-Za-z0-9_]+))?\\s*\\{([\\s\\S]*?)\\};")
  var m: array[3, string]
  if headerText.find(rx, m) < 0:
    raise newException(ValueError, "Could not find enum " & enumName)
  result.name = enumName
  result.baseType = if m[1].len == 0: "int32" else: m[1]
  for rawValue in m[2].split(','):
    let line = rawValue.split("///<")[0].strip()
    if line.len == 0:
      continue
    result.values.add(line.split('=')[0].strip())

proc extractBodyCreationSettingsFields(headerText: string): seq[BodyFieldDef] =
  let body = findBlock(headerText, "class JPH_EXPORT BodyCreationSettings")
  if body.len == 0:
    raise newException(ValueError, "Could not find BodyCreationSettings class body")
  var inPublic = false
  for rawLine in body.splitLines():
    var line = rawLine.strip()
    if line == "public:":
      inPublic = true
      continue
    if line == "private:":
      break
    if not inPublic:
      continue
    if "///<" in line:
      line = line.split("///<")[0].strip()
    if line.len == 0 or '(' in line or ')' in line or not line.endsWith(";"):
      continue
    if line.startsWith("using ") or line.startsWith("static ") or line.startsWith("const "):
      continue
    line = line[0 ..< line.len - 1].strip()
    let pieces = line.splitWhitespace()
    if pieces.len < 2:
      continue
    result.add BodyFieldDef(cppType: pieces[0 .. ^2].join(" "), name: pieces[^1])

proc requireHeaderSnippets(joltRoot: string) =
  for (relPath, snippet) in ExpectedHeaderSnippets:
    let fullPath = joltRoot / relPath.replace('/', DirSep)
    let text = readFile(fullPath)
    if snippet notin text:
      raise newException(ValueError, &"Expected snippet not found in {relPath}: {snippet}")

proc cppFieldSupported(cppType: string): bool =
  cppType in [
    "RVec3", "Quat", "Vec3", "uint64", "ObjectLayer", "EMotionType", "bool",
    "float", "uint", "EOverrideMassProperties"
  ]

proc nimFieldType(cppType: string): string =
  case cppType
  of "RVec3": "RVec3"
  of "Quat": "JoltQuat"
  of "Vec3": "JoltFloat3"
  of "uint64": "uint64"
  of "ObjectLayer": "ObjectLayer"
  of "EMotionType": "EMotionType"
  of "bool": "bool"
  of "float": "float32"
  of "uint": "uint32"
  of "EOverrideMassProperties": "EOverrideMassProperties"
  else: raise newException(ValueError, "Unsupported Nim field type: " & cppType)

proc enumBaseToNim(baseType: string): string =
  case baseType
  of "uint8": "uint8"
  of "uint16": "uint16"
  of "uint32": "uint32"
  else: "int32"

proc emitCPrototypes(): string =
  result = """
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
"""

proc emitGeneratedCpp(root: string): string =
  var text = readFile(root / "cpp" / "jolt.cpp")
  let shimPrelude = """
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
"""
  text = text.replace("#include \"jolt.h\"", shimPrelude)
  text = text.replace("#include <iostream>\n", "")
  result = text

proc injectAfter(source, needle, addition: string): string =
  let idx = source.find(needle)
  if idx < 0:
    raise newException(ValueError, "Could not find insertion point: " & needle)
  let insertPos = idx + needle.len
  source[0 ..< insertPos] & addition & source[insertPos .. ^1]

proc emitGeneratedNim(root: string; motionType, activation, overrideMass: EnumDef; bodyFields: seq[BodyFieldDef]): string =
  let joltyPath = root / "src" / "jolty.nim"
  let generatedPath = root / "src" / GeneratedNimName
  let joltyText = readFile(joltyPath)
  let templatePath =
    if ("export jolty_generated" in joltyText or "include ./jolty_generated" in joltyText) and fileExists(generatedPath):
      generatedPath
    else:
      joltyPath
  var text = readFile(templatePath)
  text = text.replace("import std/[os, strutils]\n", "import std/[os, strutils]\n")
  text = text.replace("  cppDir = packageRoot / \"cpp\"\n", "")
  text = text.replace("  cppInclude = cppDir.replace(\"\\\\\", \"/\")\n", "")
  text = text.replace("{.passC: \"-I\" & cppInclude.}\n", "")
  text = text.replace("{.compile: cppInclude & \"/jolt.cpp\".}\n", "{.compile: generatedCppPath.}\n")
  text = text.replace("  cppInclude = cppDir.replace(\"\\\\\", \"/\")\n", "")
  text = text.replace("  joltRoot = joltInclude & \"/\"\n", "  joltRoot = joltInclude & \"/\"\n  generatedCppPath = currentSourcePath.parentDir().replace(\"\\\\\", \"/\") & \"/" & GeneratedCppName & "\"\n")
  block:
    let generatedLine = "  generatedCppPath = currentSourcePath.parentDir().replace(\"\\\\\", \"/\") & \"/" & GeneratedCppName & "\""
    var seenGeneratedLine = false
    var normalized: seq[string]
    for line in text.splitLines():
      if line == generatedLine:
        if seenGeneratedLine:
          continue
        seenGeneratedLine = true
      normalized.add(line)
    text = normalized.join("\n")
  text = text.replace(", header: \"jolt.h\", bycopy.}", ", bycopy, nodecl.}")
  text = text.replace(", header: \"jolt.h\", nodecl.}", ", nodecl.}")
  text = text.replace(", header: \"jolt.h\".}", ", nodecl.}")
  text = text.replace(", header: \"jolt.h\"", ", nodecl")
  for typeName in ["JoltFloat3", "JoltFloat4", "JoltQuat", "JoltMat44", "ShapeObj", "MutableCompoundShapeSettingsObj", "PhysicsSystemObj", "BodyInterfaceObj", "BodyIDObj", "BodyCreationSettingsObj"]:
    text = text.replace(&"{typeName}* {{.importc: \"{typeName}\", bycopy, nodecl.}}", &"{typeName}* {{.importc: \"{typeName}\", bycopy.}}")
    text = text.replace(&"{typeName} {{.importc: \"{typeName}\", bycopy, nodecl.}}", &"{typeName} {{.importc: \"{typeName}\", bycopy.}}")
    text = text.replace(&"{typeName}* {{.importc: \"{typeName}\", nodecl.}}", &"{typeName}* {{.importc: \"{typeName}\".}}")
    text = text.replace(&"{typeName} {{.importc: \"{typeName}\", nodecl.}}", &"{typeName} {{.importc: \"{typeName}\".}}")
  text = text.replace("  Shape* = ptr ShapeObj", "  Shape* = distinct pointer")
  text = text.replace("  MutableCompoundShapeSettings* = ptr MutableCompoundShapeSettingsObj", "  MutableCompoundShapeSettings* = distinct pointer")
  text = text.replace("  PhysicsSystem* = ptr PhysicsSystemObj", "  PhysicsSystem* = distinct pointer")
  text = text.replace("  BodyInterface* = ptr BodyInterfaceObj", "  BodyInterface* = distinct pointer")
  text = text.replace("  BodyID* = ptr BodyIDObj", "  BodyID* = distinct pointer")
  text = text.replace("  BodyCreationSettings* = ptr BodyCreationSettingsObj", "  BodyCreationSettings* = distinct pointer")

  let emitBlock = "{.emit: \"\"\"\n" & emitCPrototypes() & "\"\"\".}\n\n"
  # Replace the declaration block rather than duplicating it when the API grows.
  let declarationStart = "{.emit: \"\"\"\ntypedef struct ShapeObj ShapeObj;"
  var declarationIndex = text.find(declarationStart)
  while declarationIndex >= 0:
    let declarationEnd = text.find("\"\"\".}", declarationIndex)
    if declarationEnd < 0:
      raise newException(ValueError, "Unterminated C API declaration block")
    var after = declarationEnd + 5
    while after < text.len and text[after] in {'\r', '\n'}: inc after
    let before = text[0 ..< declarationIndex].strip(leading=false, chars={'\r', '\n'})
    text = before & "\n" & text[after .. ^1]
    declarationIndex = text.find(declarationStart)
  text = injectAfter(text, "{.compile: generatedCppPath.}\n", "\n" & emitBlock)

  let objectLayerLine = "  ObjectLayer* = uint16\n"
  if objectLayerLine notin text:
    text = injectAfter(text, "type\n", "  ObjectLayer* = uint16\n")

  let motionLine = "  EMotionType* = distinct " & enumBaseToNim(motionType.baseType) & "\n"
  if motionLine notin text:
    text = injectAfter(text, "  EOverrideMassProperties* = distinct int32\n", motionLine)

  for (name, enumDef) in [("EActivation", activation), ("EMotionType", motionType), ("EOverrideMassProperties", overrideMass)]:
    discard name
    for index, value in enumDef.values:
      for oldIndex in 0 .. 8:
        let oldLine = "const " & value & "* = " & enumDef.name & "(" & $oldIndex & ")"
        let newLine = "const " & value & "* = " & enumDef.name & "(" & $index & ")"
        text = text.replace(oldLine, newLine)

  var bodyDataLines = @["", "type", "  BodyCreationSettingsData* = object"]
  for field in bodyFields:
    if cppFieldSupported(field.cppType):
      bodyDataLines.add(&"    {field.name}*: {nimFieldType(field.cppType)}")
  if "BodyCreationSettingsData* = object" notin text:
    text.add("\n" & bodyDataLines.join("\n") & "\n")
  for exportedName in ["toJoltQuat*", "toVMathQuat*", "toJoltMat44*", "toMat4*"]:
    text = text.replace("proc " & exportedName & "(", "proc " & exportedName.replace("*", "") & "(")
  for overload in [
    "proc isNil*(shape: Shape): bool =\n  cast[pointer](shape) == nil",
    "proc isNil*(settings: MutableCompoundShapeSettings): bool =\n  cast[pointer](settings) == nil",
    "proc isNil*(physics: PhysicsSystem): bool =\n  cast[pointer](physics) == nil",
    "proc isNil*(bodyInterface: BodyInterface): bool =\n  cast[pointer](bodyInterface) == nil",
    "proc isNil*(bodyId: BodyID): bool =\n  cast[pointer](bodyId) == nil",
    "proc isNil*(settings: BodyCreationSettings): bool =\n  cast[pointer](settings) == nil"
  ]:
    text = text.replace(overload & "\n\n", "")
    text = text.replace(overload & "\n", "")
  if "template isNil*(value: typed): bool =" notin text:
    text.add("\ntemplate isNil*(value: typed): bool =\n  cast[pointer](value) == nil\n")
  result = text

proc main() =
  let
    root = currentSourcePath.parentDir().parentDir()
    joltRoot = root / "JoltPhysics"
    srcRoot = root / "src"
  requireHeaderSnippets(joltRoot)

  let
    motionType = extractEnumDef(readFile(joltRoot / MotionTypeHeader.replace('/', DirSep)), "EMotionType")
    activation = extractEnumDef(readFile(joltRoot / ActivationHeader.replace('/', DirSep)), "EActivation")
    overrideMass = extractEnumDef(readFile(joltRoot / OverrideMassHeader.replace('/', DirSep)), "EOverrideMassProperties")
    bodyFields = extractBodyCreationSettingsFields(readFile(joltRoot / BodyCreationSettingsHeader.replace('/', DirSep)))

  writeFile(srcRoot / GeneratedCppName, emitGeneratedCpp(root))
  writeFile(srcRoot / GeneratedNimName, emitGeneratedNim(root, motionType, activation, overrideMass, bodyFields))
  echo &"Generated src/{GeneratedCppName} and src/{GeneratedNimName} from JoltPhysics headers"

when isMainModule:
  main()
