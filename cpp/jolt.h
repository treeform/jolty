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

extern "C" {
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
