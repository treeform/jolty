{.passC: "-std=c++17".}
{.passC: "-IC:/p/JoltPhysics".}

{.compile: "../Jolt/RegisterTypes.cpp".}
{.compile: "../Jolt/AABBTree/AABBTreeBuilder.cpp".}
{.compile: "../Jolt/Core/Color.cpp".}
{.compile: "../Jolt/Core/Factory.cpp".}
{.compile: "../Jolt/Core/IssueReporting.cpp".}
# {.compile: "../Jolt/Core/JobSystemSingleThreaded.cpp".}
{.compile: "../Jolt/Core/JobSystemThreadPool.cpp".}
{.compile: "../Jolt/Core/JobSystemWithBarrier.cpp".}
{.compile: "../Jolt/Core/LinearCurve.cpp".}
{.compile: "../Jolt/Core/Memory.cpp".}
# {.compile: "../Jolt/Core/Profiler.cpp".}
{.compile: "../Jolt/Core/RTTI.cpp".}
{.compile: "../Jolt/Core/Semaphore.cpp".}
{.compile: "../Jolt/Core/StringTools.cpp".}
# {.compile: "../Jolt/Core/TickCounter.cpp".}
{.compile: "../Jolt/Geometry/ConvexHullBuilder.cpp".}
{.compile: "../Jolt/Geometry/ConvexHullBuilder2D.cpp".}
{.compile: "../Jolt/Geometry/Indexify.cpp".}
{.compile: "../Jolt/Geometry/OrientedBox.cpp".}
# {.compile: "../Jolt/Math/Vec3.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStream.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStreamBinaryIn.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStreamBinaryOut.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStreamIn.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStreamOut.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStreamTextIn.cpp".}
# {.compile: "../Jolt/ObjectStream/ObjectStreamTextOut.cpp".}
{.compile: "../Jolt/ObjectStream/SerializableObject.cpp".}
# {.compile: "../Jolt/ObjectStream/TypeDeclarations.cpp".}
# {.compile: "../Jolt/Physics/DeterminismLog.cpp".}
{.compile: "../Jolt/Physics/IslandBuilder.cpp".}
{.compile: "../Jolt/Physics/LargeIslandSplitter.cpp".}
{.compile: "../Jolt/Physics/PhysicsScene.cpp".}
{.compile: "../Jolt/Physics/PhysicsSystem.cpp".}
{.compile: "../Jolt/Physics/PhysicsUpdateContext.cpp".}
# {.compile: "../Jolt/Physics/StateRecorderImpl.cpp".}
{.compile: "../Jolt/Physics/Body/Body.cpp".}
{.compile: "../Jolt/Physics/Body/BodyCreationSettings.cpp".}
{.compile: "../Jolt/Physics/Body/BodyInterface.cpp".}
{.compile: "../Jolt/Physics/Body/BodyManager.cpp".}
{.compile: "../Jolt/Physics/Body/MassProperties.cpp".}
{.compile: "../Jolt/Physics/Body/MotionProperties.cpp".}
# {.compile: "../Jolt/Physics/Character/Character.cpp".}
# {.compile: "../Jolt/Physics/Character/CharacterBase.cpp".}
# {.compile: "../Jolt/Physics/Character/CharacterVirtual.cpp".}
{.compile: "../Jolt/Physics/Collision/CastConvexVsTriangles.cpp".}
{.compile: "../Jolt/Physics/Collision/CastSphereVsTriangles.cpp".}
{.compile: "../Jolt/Physics/Collision/CollideConvexVsTriangles.cpp".}
{.compile: "../Jolt/Physics/Collision/CollideSphereVsTriangles.cpp".}
{.compile: "../Jolt/Physics/Collision/CollisionDispatch.cpp".}
{.compile: "../Jolt/Physics/Collision/CollisionGroup.cpp".}
# {.compile: "../Jolt/Physics/Collision/EstimateCollisionResponse.cpp".}
{.compile: "../Jolt/Physics/Collision/GroupFilter.cpp".}
{.compile: "../Jolt/Physics/Collision/GroupFilterTable.cpp".}
{.compile: "../Jolt/Physics/Collision/ManifoldBetweenTwoFaces.cpp".}
{.compile: "../Jolt/Physics/Collision/NarrowPhaseQuery.cpp".}
# {.compile: "../Jolt/Physics/Collision/NarrowPhaseStats.cpp".}
{.compile: "../Jolt/Physics/Collision/PhysicsMaterial.cpp".}
{.compile: "../Jolt/Physics/Collision/PhysicsMaterialSimple.cpp".}
{.compile: "../Jolt/Physics/Collision/TransformedShape.cpp".}
{.compile: "../Jolt/Physics/Collision/BroadPhase/BroadPhase.cpp".}
# {.compile: "../Jolt/Physics/Collision/BroadPhase/BroadPhaseBruteForce.cpp".}
{.compile: "../Jolt/Physics/Collision/BroadPhase/BroadPhaseQuadTree.cpp".}
{.compile: "../Jolt/Physics/Collision/BroadPhase/QuadTree.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/BoxShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/CapsuleShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/CompoundShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/ConvexHullShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/ConvexShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/CylinderShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/DecoratedShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/EmptyShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/HeightFieldShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/MeshShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/MutableCompoundShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/OffsetCenterOfMassShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/PlaneShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/RotatedTranslatedShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/ScaledShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/Shape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/SphereShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/StaticCompoundShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/TaperedCapsuleShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/TaperedCylinderShape.cpp".}
{.compile: "../Jolt/Physics/Collision/Shape/TriangleShape.cpp".}
{.compile: "../Jolt/Physics/Constraints/ConeConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/Constraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/ConstraintManager.cpp".}
{.compile: "../Jolt/Physics/Constraints/ContactConstraintManager.cpp".}
{.compile: "../Jolt/Physics/Constraints/DistanceConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/FixedConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/GearConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/HingeConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/MotorSettings.cpp".}
{.compile: "../Jolt/Physics/Constraints/PathConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/PathConstraintPath.cpp".}
{.compile: "../Jolt/Physics/Constraints/PathConstraintPathHermite.cpp".}
{.compile: "../Jolt/Physics/Constraints/PointConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/PulleyConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/RackAndPinionConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/SixDOFConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/SliderConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/SpringSettings.cpp".}
{.compile: "../Jolt/Physics/Constraints/SwingTwistConstraint.cpp".}
{.compile: "../Jolt/Physics/Constraints/TwoBodyConstraint.cpp".}
{.compile: "../Jolt/Physics/Ragdoll/Ragdoll.cpp".}
{.compile: "../Jolt/Physics/SoftBody/SoftBodyCreationSettings.cpp".}
{.compile: "../Jolt/Physics/SoftBody/SoftBodyMotionProperties.cpp".}
{.compile: "../Jolt/Physics/SoftBody/SoftBodyShape.cpp".}
{.compile: "../Jolt/Physics/SoftBody/SoftBodySharedSettings.cpp".}
{.compile: "../Jolt/Physics/Vehicle/MotorcycleController.cpp".}
{.compile: "../Jolt/Physics/Vehicle/TrackedVehicleController.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleAntiRollBar.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleCollisionTester.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleConstraint.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleController.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleDifferential.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleEngine.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleTrack.cpp".}
{.compile: "../Jolt/Physics/Vehicle/VehicleTransmission.cpp".}
{.compile: "../Jolt/Physics/Vehicle/Wheel.cpp".}
{.compile: "../Jolt/Physics/Vehicle/WheeledVehicleController.cpp".}
# {.compile: "../Jolt/Renderer/DebugRenderer.cpp".}
# {.compile: "../Jolt/Renderer/DebugRendererPlayback.cpp".}
# {.compile: "../Jolt/Renderer/DebugRendererRecorder.cpp".}
# {.compile: "../Jolt/Renderer/DebugRendererSimple.cpp".}
{.compile: "../Jolt/Skeleton/SkeletalAnimation.cpp".}
{.compile: "../Jolt/Skeleton/Skeleton.cpp".}
{.compile: "../Jolt/Skeleton/SkeletonMapper.cpp".}
{.compile: "../Jolt/Skeleton/SkeletonPose.cpp".}
{.compile: "../Jolt/TriangleSplitter/TriangleSplitter.cpp".}
{.compile: "../Jolt/TriangleSplitter/TriangleSplitterBinning.cpp".}
{.compile: "../Jolt/TriangleSplitter/TriangleSplitterMean.cpp".}


{.compile: "HelloWorld.cpp".}