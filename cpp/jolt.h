#pragma once

#include <Jolt/Jolt.h>
#include <Jolt/Physics/Body/BodyCreationSettings.h>
#include <Jolt/Physics/Body/BodyInterface.h>
#include <Jolt/Physics/Body/BodyLock.h>
#include <Jolt/Physics/Body/BodyLockInterface.h>
#include <Jolt/Physics/Collision/Shape/BoxShape.h>
#include <Jolt/Physics/Collision/Shape/CompoundShape.h>
#include <Jolt/Physics/Collision/Shape/MutableCompoundShape.h>
#include <Jolt/Physics/Collision/Shape/MeshShape.h>

struct MyPhysicsSystem;
struct NimVec3 { double x, y, z; };
struct NimQuat { float x, y, z, w; };

// Math bridge types
struct JoltFloat3 { float x, y, z; };
struct JoltFloat4 { float x, y, z, w; };
struct JoltQuat { float x, y, z, w; };
struct JoltMat44 { float m[16]; };

extern "C" {
    // Math bridge functions
    JoltMat44 joltMat44Identity();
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
    JoltQuat joltQuatIdentity();
    JoltQuat joltQuatRotation(float ax, float ay, float az, float angle);
    JoltQuat joltQuatMultiply(float ax, float ay, float az, float aw,
                               float bx, float by, float bz, float bw);
    JoltFloat3 joltQuatRotateVec3(float qx, float qy, float qz, float qw,
                                   float vx, float vy, float vz);
    MyPhysicsSystem* newPhysicsSystem(int max_bodies, int max_pairs, int max_constraints);
    JPH::BodyInterface* bodyInterface(MyPhysicsSystem* sys);
    JPH::BodyID* createAndAddBody(JPH::BodyInterface* bi, JPH::BodyCreationSettings* settings, int activation);
    void RemoveBody(JPH::BodyInterface* bi, JPH::BodyID* id);
    void DestroyBody(JPH::BodyInterface* bi, JPH::BodyID* id);
    void GetPosition(JPH::BodyInterface* bi, JPH::BodyID* id, double* x, double* y, double* z);
    void GetLinearVelocity(JPH::BodyInterface* bi, JPH::BodyID* id, float* x, float* y, float* z);
    void GetAngularVelocity(JPH::BodyInterface* bi, JPH::BodyID* id, float* x, float* y, float* z);
    void GetRotation(JPH::BodyInterface* bi, JPH::BodyID* id, float* x, float* y, float* z, float* w);
    void GetPointInWorld(JPH::BodyInterface* bi, JPH::BodyID* id, float lx, float ly, float lz, double* x, double* y, double* z);
    float GetBodyMass(MyPhysicsSystem* sys, JPH::BodyID* id);
    void GetShapeCenterOfMass(JPH::Shape* shape, float* x, float* y, float* z);
    void GetCompoundSubShapePosition(JPH::Shape* shape, int index, float* x, float* y, float* z);
    void GetCompoundSubShapePositionCOM(JPH::Shape* shape, int index, float* x, float* y, float* z);
    void SetPosition(JPH::BodyInterface* bi, JPH::BodyID* id, double x, double y, double z, int activation);
    void SetRotation(JPH::BodyInterface* bi, JPH::BodyID* id, float x, float y, float z, float w, int activation);
    void SetLinearAndAngularVelocity(JPH::BodyInterface* bi, JPH::BodyID* id, float lx, float ly, float lz, float ax, float ay, float az);
    void ApplyForce(JPH::BodyInterface* bi, JPH::BodyID* id, float fx, float fy, float fz);
    void ApplyForceAtPosition(JPH::BodyInterface* bi, JPH::BodyID* id, float fx, float fy, float fz, double px, double py, double pz);
    void Update(MyPhysicsSystem* sys, float dt, int num_sub_steps);
    void OptimizeBroadPhase(MyPhysicsSystem* sys);
    void Destroy(MyPhysicsSystem* sys);
    void SetGravity(MyPhysicsSystem* sys, float x, float y, float z);
    JPH::Shape* newBoxShape(float x, float y, float z);
    JPH::Shape* newSphereShape(float radius);
    JPH::Shape* newCylinderShape(float half_height, float radius);
    JPH::Shape* newCapsuleShape(float half_height, float radius);
    JPH::Shape* newTaperedCapsuleShape(float half_height, float top_radius, float bottom_radius);
    JPH::Shape* newTaperedCylinderShape(float half_height, float top_radius, float bottom_radius);
    JPH::Shape* newMeshShape(const float* vertices, int vertex_count, const uint32_t* indices, int index_count);
    JPH::MutableCompoundShapeSettings* newMutableCompoundShapeSettings();
    void compoundAddShape(JPH::MutableCompoundShapeSettings* settings, float px, float py, float pz, float qx, float qy, float qz, float qw, JPH::Shape* shape);
    JPH::Shape* compoundCreateShape(JPH::MutableCompoundShapeSettings* settings);
    void destroyMutableCompoundShapeSettings(JPH::MutableCompoundShapeSettings* settings);
    JPH::Shape* newHeightFieldShape(const float* samples, int sample_count, float offset_x, float offset_y, float offset_z, float scale_x, float scale_y, float scale_z);
    JPH::BodyCreationSettings* newBodyCreationSettings(JPH::Shape* shape, double px, double py, double pz, float rx, float ry, float rz, float rw, int motion_type, int layer);
}
