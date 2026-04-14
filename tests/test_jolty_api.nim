import
  std/[unittest],
  vmath,
  ../src/jolty

const
  PosEps = 1e-4
  VelEps = 1e-4'f32
  TestLayer = AllLayers

proc checkClose(actual, expected: float64, eps = PosEps) =
  check abs(actual - expected) <= eps

proc checkClose(actual, expected: float32, eps = VelEps) =
  check abs(actual - expected) <= eps

proc checkClose(actual, expected: RVec3, eps = PosEps) =
  checkClose(actual.x, expected.x, eps)
  checkClose(actual.y, expected.y, eps)
  checkClose(actual.z, expected.z, eps)

proc checkClose(actual, expected: Vec3, eps = VelEps) =
  checkClose(actual.x, expected.x, eps)
  checkClose(actual.y, expected.y, eps)
  checkClose(actual.z, expected.z, eps)

proc checkClose(actual, expected: Quat, eps = VelEps) =
  let
    direct =
      abs(actual.x - expected.x) <= eps and
      abs(actual.y - expected.y) <= eps and
      abs(actual.z - expected.z) <= eps and
      abs(actual.w - expected.w) <= eps
    negated =
      abs(actual.x + expected.x) <= eps and
      abs(actual.y + expected.y) <= eps and
      abs(actual.z + expected.z) <= eps and
      abs(actual.w + expected.w) <= eps
  check direct or negated

proc newTestPhysics(): PhysicsSystem =
  result = newPhysicsSystem(
    maxBodies = 512,
    maxPairs = 512,
    maxConstraints = 512
  )
  result.setGravity(vec3(0, 0, 0))

proc dynamicSettings(shape: Shape, position: RVec3, rotation: Quat): BodyCreationSettings =
  result = newBodyCreationSettings(shape, position, rotation, Dynamic, TestLayer)
  result.mass = 2.5
  result.linearDamping = 0
  result.angularDamping = 0

suite "jolty api":
  test "physics system initializes and exposes a body interface":
    let physics = newTestPhysics()
    check not physics.isNil
    let bi = physics.bodyInterface
    check not bi.isNil
    physics.destroy()

  test "all exported shapes can be created":
    let physics = newTestPhysics()

    let box = newBoxShape(vec3(1, 2, 3))
    let sphere = newSphereShape(2)
    let cylinder = newCylinderShape(3, 1.5)
    let capsule = newCapsuleShape(4, 0.5)
    let taperedCapsule = newTaperedCapsuleShape(4, 0.25, 0.75)
    let taperedCylinder = newTaperedCylinderShape(5, 0.5, 1.25)

    let meshVertices = [
      0.0'f32, 0.0'f32, 0.0'f32,
      1.0'f32, 0.0'f32, 0.0'f32,
      0.0'f32, 0.0'f32, 1.0'f32
    ]
    let meshIndices = [0'u32, 1'u32, 2'u32]
    let mesh = newMeshShape(
      unsafeAddr meshVertices[0],
      meshVertices.len div 3,
      unsafeAddr meshIndices[0],
      meshIndices.len
    )

    let heightSamples = [
      0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32,
      0.0'f32, 1.0'f32, 1.0'f32, 0.0'f32,
      0.0'f32, 1.0'f32, 2.0'f32, 0.0'f32,
      0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32
    ]
    let heightfield = newHeightFieldShape(
      unsafeAddr heightSamples[0],
      4,
      vec3(-1, 0, -1),
      vec3(1, 1, 1)
    )

    let compoundSettings = newMutableCompoundShapeSettings()
    compoundAddShape(compoundSettings, vec3(0, 0, 0), quat(0, 0, 0, 1), box)
    compoundAddShape(compoundSettings, vec3(0, 3, 0), quatRotateZ(0.2'f32), sphere)
    let compound = compoundCreateShape(compoundSettings)
    destroyMutableCompoundShapeSettings(compoundSettings)

    check not box.isNil
    check not sphere.isNil
    check not cylinder.isNil
    check not capsule.isNil
    check not taperedCapsule.isNil
    check not taperedCylinder.isNil
    check not mesh.isNil
    check not heightfield.isNil
    check not compound.isNil

    checkClose(box.getShapeCenterOfMass(), vec3(0, 0, 0))
    checkClose(sphere.getShapeCenterOfMass(), vec3(0, 0, 0))
    checkClose(cylinder.getShapeCenterOfMass(), vec3(0, 0, 0))
    checkClose(capsule.getShapeCenterOfMass(), vec3(0, 0, 0))
    checkClose(taperedCapsule.getShapeCenterOfMass(), vec3(0, -0.25, 0))
    checkClose(taperedCylinder.getShapeCenterOfMass(), vec3(0, -1.3461537, 0))
    checkClose(compound.getCompoundSubShapePosition(0), vec3(0, 0, 0))
    checkClose(compound.getCompoundSubShapePosition(1), vec3(0, 3, 0))

    physics.destroy()

  test "dynamic body creation preserves exact position and rotation":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 2, 3))
    let spawnPos = dvec3(100.0, 200.0, 300.0)
    let spawnRot = fromAxisAngle(normalize(vec3(1, 2, 3)), 0.75)
    let settings = dynamicSettings(shape, spawnPos, spawnRot)

    let body = bi.createAndAddBody(settings, Activate)
    check not body.isNil
    checkClose(bi.getPosition(body), spawnPos)
    checkClose(bi.getRotation(body), spawnRot)
    checkClose(physics.getBodyMass(body), 2.5'f32)

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "setters update body transform and velocity":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    let settings = dynamicSettings(shape, dvec3(0, 0, 0), quat(0, 0, 0, 1))
    let body = bi.createAndAddBody(settings, Activate)
    check not body.isNil

    let targetPos = dvec3(-10.0, 25.0, 50.0)
    let targetRot = normalize(quatRotateY(0.4'f32) * quatRotateX(-0.2'f32))
    let targetLinear = vec3(4, 5, 6)
    let targetAngular = vec3(-1, 2, -3)

    bi.setPosition(body, targetPos)
    bi.setRotation(body, targetRot)
    bi.setLinearAndAngularVelocity(body, targetLinear, targetAngular)

    checkClose(bi.getPosition(body), targetPos)
    checkClose(bi.getRotation(body), targetRot)
    checkClose(bi.getLinearVelocity(body), targetLinear)
    checkClose(bi.getAngularVelocity(body), targetAngular)

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "point in world and compound offsets match vmath":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface

    let baseShape = newCylinderShape(2, 1)
    let tipShape = newTaperedCylinderShape(1, 0.25, 1)
    let compoundSettings = newMutableCompoundShapeSettings()
    let tipOffset = vec3(0, 3, 0)
    compoundAddShape(compoundSettings, vec3(0, 0, 0), quat(0, 0, 0, 1), baseShape)
    compoundAddShape(compoundSettings, tipOffset, quatRotateX(0.3'f32), tipShape)
    let compoundShape = compoundCreateShape(compoundSettings)
    destroyMutableCompoundShapeSettings(compoundSettings)

    let spawnPos = dvec3(10.0, 20.0, 30.0)
    let spawnRot = fromAxisAngle(normalize(vec3(2, -1, 4)), 0.5)
    let settings = dynamicSettings(compoundShape, spawnPos, spawnRot)
    let body = bi.createAndAddBody(settings, Activate)
    let localPoint = vec3(0.5, -1.0, 1.5)

    checkClose(compoundShape.getCompoundSubShapePosition(0), vec3(0, 0, 0))
    checkClose(compoundShape.getCompoundSubShapePosition(1), tipOffset)
    checkClose(
      bi.getPointInWorld(body, localPoint),
      spawnPos + (spawnRot * localPoint).toRVec3
    )

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "force integration changes motion in simulation":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newCapsuleShape(1, 0.5)
    let settings = dynamicSettings(shape, dvec3(0.0, 0.0, 0.0), quat(0, 0, 0, 1))
    let body = bi.createAndAddBody(settings, Activate)
    check not body.isNil

    bi.addForce(body, vec3(0, 120, 0))
    physics.update(1.0 / 60.0, 1)

    let linear = bi.getLinearVelocity(body)
    let pos = bi.getPosition(body)
    check linear.y > 0
    check pos.y > 0

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "static mesh and heightfield bodies can be added and removed":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface

    let meshVertices = [
      -1.0'f32, 0.0'f32, -1.0'f32,
       1.0'f32, 0.0'f32, -1.0'f32,
       1.0'f32, 0.0'f32,  1.0'f32,
      -1.0'f32, 0.0'f32,  1.0'f32
    ]
    let meshIndices = [0'u32, 1'u32, 2'u32, 0'u32, 2'u32, 3'u32]
    let mesh = newMeshShape(
      unsafeAddr meshVertices[0],
      meshVertices.len div 3,
      unsafeAddr meshIndices[0],
      meshIndices.len
    )
    let meshBody = bi.createAndAddBody(
      newBodyCreationSettings(mesh, dvec3(5.0, 6.0, 7.0), quat(0, 0, 0, 1), Static, TestLayer),
      DontActivate
    )

    let heightSamples = [
      0.0'f32, 0.0'f32, 0.0'f32,
      0.0'f32, 1.0'f32, 0.0'f32,
      0.0'f32, 0.0'f32, 0.0'f32
    ]
    let heightfield = newHeightFieldShape(
      unsafeAddr heightSamples[0],
      3,
      vec3(-1, 0, -1),
      vec3(1, 1, 1)
    )
    let heightBody = bi.createAndAddBody(
      newBodyCreationSettings(heightfield, dvec3(-5.0, -2.0, 8.0), quat(0, 0, 0, 1), Static, TestLayer),
      DontActivate
    )

    check not mesh.isNil
    check not meshBody.isNil
    check not heightfield.isNil
    check not heightBody.isNil
    checkClose(bi.getPosition(meshBody), dvec3(5.0, 6.0, 7.0))
    checkClose(bi.getPosition(heightBody), dvec3(-5.0, -2.0, 8.0))

    bi.removeBody(meshBody)
    bi.destroyBody(meshBody)
    bi.removeBody(heightBody)
    bi.destroyBody(heightBody)
    physics.destroy()
