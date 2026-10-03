#pragma once

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct ShapeObj ShapeObj;
typedef struct MutableCompoundShapeSettingsObj MutableCompoundShapeSettingsObj;
typedef struct PhysicsSystemObj PhysicsSystemObj;
typedef struct BodyInterfaceObj BodyInterfaceObj;
typedef struct BodyIDObj BodyIDObj;
typedef struct BodyCreationSettingsObj BodyCreationSettingsObj;

typedef struct JoltFloat3 { float x, y, z; } JoltFloat3;
typedef struct JoltFloat4 { float x, y, z, w; } JoltFloat4;
typedef struct JoltQuat { float x, y, z, w; } JoltQuat;
typedef struct JoltMat44 { float m[16]; } JoltMat44;

enum EOverrideMassProperties
{
    CalculateMassAndInertia,
    CalculateInertia,
    MassAndInertiaProvided
};

JoltMat44 joltMat44Identity(void);
JoltMat44 joltMat44FromMemory(float m0, float m1, float m2, float m3,
                              float m4, float m5, float m6, float m7,
                              float m8, float m9, float m10, float m11,
                              float m12, float m13, float m14, float m15);
JoltMat44 joltMat44Scale(float sx, float sy, float sz);
JoltMat44 joltMat44Translation(float tx, float ty, float tz);
JoltMat44 joltMat44RotationX(float angle);
JoltMat44 joltMat44RotationY(float angle);
JoltMat44 joltMat44RotationZ(float angle);
JoltMat44 joltMat44Multiply(JoltMat44* a, JoltMat44* b);
JoltFloat3 joltMat44MultiplyVec3(JoltMat44* m, float x, float y, float z);
JoltFloat4 joltMat44MultiplyVec4(JoltMat44* m, float x, float y, float z, float w);
JoltMat44 joltMat44GetRotationSafe(JoltMat44* m);
JoltQuat joltMat44GetQuaternion(JoltMat44* m);
JoltMat44 joltMat44FromQuat(float x, float y, float z, float w);
float joltMat44Get(JoltMat44* m, int row, int col);
JoltMat44 joltMat44Perspective(float fovy, float aspect, float near, float far);
JoltMat44 joltMat44LookAt(float posX, float posY, float posZ,
                          float targetX, float targetY, float targetZ,
                          float upX, float upY, float upZ);
JoltFloat3 joltQuatGetEulerAngles(float x, float y, float z, float w);
JoltMat44 joltMat44Inverse(JoltMat44* m);
JoltFloat3 joltVec3Cross(float ax, float ay, float az, float bx, float by, float bz);
JoltQuat joltQuatSlerp(float ax, float ay, float az, float aw,
                       float bx, float by, float bz, float bw, float t);
JoltQuat joltQuatFromTo(float fromX, float fromY, float fromZ,
                        float toX, float toY, float toZ);
JoltQuat joltQuatInverse(float x, float y, float z, float w);
JoltFloat4 joltQuatGetAxisAngle(float x, float y, float z, float w);
JoltFloat3 joltVec3Normalize(float x, float y, float z);
JoltQuat joltQuatIdentity(void);
JoltQuat joltQuatRotation(float ax, float ay, float az, float angle);
JoltQuat joltQuatMultiply(float ax, float ay, float az, float aw,
                          float bx, float by, float bz, float bw);
JoltFloat3 joltQuatRotateVec3(float qx, float qy, float qz, float qw,
                              float vx, float vy, float vz);

PhysicsSystemObj* newPhysicsSystem(int max_bodies, int max_pairs, int max_constraints);
int SetBodyMass(PhysicsSystemObj* sys, BodyIDObj* id, float mass);
void DestroyBodyCreationSettings(BodyCreationSettingsObj* settings);
void ReleaseShapeReference(ShapeObj* shape);
int WereBodiesInContact(PhysicsSystemObj* sys, BodyIDObj* a, BodyIDObj* b);
void SetWorkerThreads(PhysicsSystemObj* sys, int count);
BodyInterfaceObj* bodyInterface(PhysicsSystemObj* sys);
BodyIDObj* createAndAddBody(BodyInterfaceObj* bi, BodyCreationSettingsObj* settings, int activation);
void RemoveBody(BodyInterfaceObj* bi, BodyIDObj* id);
void DestroyBody(BodyInterfaceObj* bi, BodyIDObj* id);
void GetPosition(BodyInterfaceObj* bi, BodyIDObj* id, double* x, double* y, double* z);
void GetLinearVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z);
void GetAngularVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z);
void GetRotation(BodyInterfaceObj* bi, BodyIDObj* id, float* x, float* y, float* z, float* w);
void GetPointInWorld(BodyInterfaceObj* bi, BodyIDObj* id, float lx, float ly, float lz, double* x, double* y, double* z);
float GetBodyMass(PhysicsSystemObj* sys, BodyIDObj* id);
void GetShapeCenterOfMass(ShapeObj* shape, float* x, float* y, float* z);
void GetCompoundSubShapePosition(ShapeObj* shape, int index, float* x, float* y, float* z);
void GetCompoundSubShapePositionCOM(ShapeObj* shape, int index, float* x, float* y, float* z);
void SetPosition(BodyInterfaceObj* bi, BodyIDObj* id, double x, double y, double z, int activation);
void SetRotation(BodyInterfaceObj* bi, BodyIDObj* id, float x, float y, float z, float w, int activation);
void SetLinearAndAngularVelocity(BodyInterfaceObj* bi, BodyIDObj* id, float lx, float ly, float lz, float ax, float ay, float az);
void ApplyForce(BodyInterfaceObj* bi, BodyIDObj* id, float fx, float fy, float fz);
void ApplyForceAtPosition(BodyInterfaceObj* bi, BodyIDObj* id, float fx, float fy, float fz, double px, double py, double pz);
void Update(PhysicsSystemObj* sys, float dt, int num_sub_steps);
void OptimizeBroadPhase(PhysicsSystemObj* sys);
void Destroy(PhysicsSystemObj* sys);
void SetGravity(PhysicsSystemObj* sys, float x, float y, float z);

ShapeObj* newBoxShape(float x, float y, float z);
ShapeObj* newSphereShape(float radius);
ShapeObj* newCylinderShape(float half_height, float radius);
ShapeObj* newCapsuleShape(float half_height, float radius);
ShapeObj* newTaperedCapsuleShape(float half_height, float top_radius, float bottom_radius);
ShapeObj* newTaperedCylinderShape(float half_height, float top_radius, float bottom_radius);
ShapeObj* newMeshShape(const float* vertices, int vertex_count, const uint32_t* indices, int index_count);
MutableCompoundShapeSettingsObj* newMutableCompoundShapeSettings(void);
void compoundAddShape(MutableCompoundShapeSettingsObj* settings, float px, float py, float pz, float qx, float qy, float qz, float qw, ShapeObj* shape);
ShapeObj* compoundCreateShape(MutableCompoundShapeSettingsObj* settings);
void destroyMutableCompoundShapeSettings(MutableCompoundShapeSettingsObj* settings);
ShapeObj* newHeightFieldShape(const float* samples, int sample_count, float offset_x, float offset_y, float offset_z, float scale_x, float scale_y, float scale_z);
BodyCreationSettingsObj* newBodyCreationSettings(ShapeObj* shape, double px, double py, double pz, float rx, float ry, float rz, float rw, int motion_type, int layer);

void bodyCreationSettingsSetFriction(BodyCreationSettingsObj* settings, float friction);
void bodyCreationSettingsSetRestitution(BodyCreationSettingsObj* settings, float restitution);
void bodyCreationSettingsSetOverrideMassProperties(BodyCreationSettingsObj* settings, int value);
void bodyCreationSettingsSetOverrideMass(BodyCreationSettingsObj* settings, float mass);
void bodyCreationSettingsSetLinearDamping(BodyCreationSettingsObj* settings, float damping);
void bodyCreationSettingsSetAngularDamping(BodyCreationSettingsObj* settings, float damping);
void bodyCreationSettingsSetMaxLinearVelocity(BodyCreationSettingsObj* settings, float velocity);
void bodyCreationSettingsSetMaxAngularVelocity(BodyCreationSettingsObj* settings, float velocity);

#ifdef __cplusplus
}
#endif
