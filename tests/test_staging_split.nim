import
  std/[unittest],
  vmath,
  ../src/jolty

const
  TestCylinderHalfHeight = 20.0f
  TestCylinderRadius = 5.0f
  TestConeHalfHeight = 8.0f
  TestConeTipRadius = 0.5f
  TestCylinderMass = 1.0f
  TestConeMass = 1.0f
  TestCombinedMass = TestCylinderMass + TestConeMass
  TestLayer = AllLayers
  PosEps = 1e-4
  VelEps = 1e-5

proc checkClose(actual, expected: float64, eps = PosEps) =
  check abs(actual - expected) <= eps

proc checkClose(actual, expected: float32, eps = VelEps.float32) =
  check abs(actual - expected) <= eps

proc checkClose(actual, expected: RVec3, eps = PosEps) =
  checkClose(actual.x, expected.x, eps)
  checkClose(actual.y, expected.y, eps)
  checkClose(actual.z, expected.z, eps)

proc checkClose(actual, expected: Vec3, eps = VelEps.float32) =
  checkClose(actual.x, expected.x, eps)
  checkClose(actual.y, expected.y, eps)
  checkClose(actual.z, expected.z, eps)

proc checkClose(actual, expected: Quat, eps = VelEps.float32) =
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

proc checkClose(actual, expected: Mat4, eps = VelEps.float32) =
  for row in 0 ..< 4:
    for col in 0 ..< 4:
      checkClose(actual[row, col], expected[row, col], eps)

proc storedScalars(m: Mat4): array[16, float32] =
  cast[array[16, float32]](m)

suite "staging split":
  test "quaternion conversion between VMath and Jolt is identity":
    let rotationCases = [
      quat(0, 0, 0, 1),
      quatRotateX(PI.float32 / 2),
      quatRotateY(PI.float32 / 2),
      quatRotateZ(PI.float32 / 3),
      fromAxisAngle(normalize(vec3(1, 2, 3)), PI.float32 / 5)
    ]

    for rot in rotationCases:
      let joltRot = rot.toJoltQuat
      checkClose(joltRot.toVMathQuat, rot)
      checkClose(quat(joltRot.x, joltRot.y, joltRot.z, joltRot.w), rot)

  test "matrix conversion between VMath and Jolt is direct storage with no transpose":
    let vmathMat = mat4(
      1.0f, 2.0f, 3.0f, 4.0f,
      5.0f, 6.0f, 7.0f, 8.0f,
      9.0f, 10.0f, 11.0f, 12.0f,
      13.0f, 14.0f, 15.0f, 16.0f
    )
    let joltMat = vmathMat.toJoltMat44

    check joltMat.m == vmathMat.storedScalars

    for row in 0 ..< 4:
      for col in 0 ..< 4:
        checkClose(joltMat44Get(addr joltMat, row.int32, col.int32), vmathMat[row, col])

    checkClose(joltMat.toMat4, vmathMat)

  test "Jolt matrix helpers match VMath matrices directly":
    let rotation = fromAxisAngle(normalize(vec3(1, -2, 3)), PI.float32 / 5)
    let vmathMat = translate(vec3(4, 5, 6)) * mat4(rotation)
    let joltMat = vmathMat.toJoltMat44
    let point = vec3(0.25, 1.5, -0.75)

    checkClose(joltMat.toMat4, vmathMat)
    checkClose(joltMat44GetQuaternion(addr joltMat).toVMathQuat, rotation)
    checkClose(joltMat44MultiplyVec3(addr joltMat, point.x, point.y, point.z).toVec3, vmathMat * point)

  test "body rotation roundtrips through Jolt for multiple quaternions":
    let physics = newPhysicsSystem(
      maxBodies = 64,
      maxPairs = 64,
      maxConstraints = 64
    )
    physics.setGravity(vec3(0, 0, 0))
    let bi = physics.bodyInterface

    let boxShape = newBoxShape(vec3(1, 2, 3))
    check not boxShape.isNil

    let spawnPos = dvec3(12.0, 34.0, 56.0)
    let rotationCases = [
      quat(0, 0, 0, 1),
      quatRotateX(PI.float32 / 2),
      quatRotateY(PI.float32 / 2),
      quatRotateZ(PI.float32 / 3),
      fromAxisAngle(normalize(vec3(1, 2, 3)), PI.float32 / 5)
    ]

    for i, spawnRot in rotationCases:
      let settings = newBodyCreationSettings(
        boxShape,
        spawnPos,
        spawnRot,
        Dynamic,
        TestLayer
      )
      settings.mass = 1.0
      settings.linearDamping = 0.0
      settings.angularDamping = 0.0

      let body = bi.createAndAddBody(settings, Activate)
      check not body.isNil
      checkClose(bi.getRotation(body), spawnRot)

      let updatedRot = rotationCases[(i + 1) mod rotationCases.len]
      bi.setRotation(body, updatedRot, Activate)
      checkClose(bi.getRotation(body), updatedRot)

      bi.removeBody(body)
      bi.destroyBody(body)

    physics.destroy()

  test "body rotation matches vmath rotated world points":
    let physics = newPhysicsSystem(
      maxBodies = 64,
      maxPairs = 64,
      maxConstraints = 64
    )
    physics.setGravity(vec3(0, 0, 0))
    let bi = physics.bodyInterface

    let boxShape = newBoxShape(vec3(1, 2, 3))
    check not boxShape.isNil

    let spawnPos = dvec3(10.0, 20.0, 30.0)
    let localPoint = vec3(0.25, 1.5, -0.75)
    let rotationCases = [
      quat(0, 0, 0, 1),
      quatRotateX(PI.float32 / 2),
      quatRotateY(PI.float32 / 2),
      quatRotateZ(PI.float32 / 3),
      fromAxisAngle(normalize(vec3(1, -2, 3)), PI.float32 / 5)
    ]

    for rot in rotationCases:
      let settings = newBodyCreationSettings(
        boxShape,
        spawnPos,
        rot,
        Dynamic,
        TestLayer
      )
      settings.mass = 1.0
      settings.linearDamping = 0.0
      settings.angularDamping = 0.0

      let body = bi.createAndAddBody(settings, Activate)
      check not body.isNil

      let expectedWorld = spawnPos + (rot * localPoint).toRVec3
      checkClose(bi.getPointInWorld(body, localPoint), expectedWorld)

      bi.removeBody(body)
      bi.destroyBody(body)

    physics.destroy()

  test "compound subshape origin survives rotated local quaternions":
    let physics = newPhysicsSystem(
      maxBodies = 64,
      maxPairs = 64,
      maxConstraints = 64
    )
    let coneShape = newTaperedCylinderShape(TestConeHalfHeight, TestConeTipRadius, TestCylinderRadius)
    check not coneShape.isNil

    let localPos = vec3(3, 7, -11)
    let rotationCases = [
      quat(0, 0, 0, 1),
      quatRotateX(PI.float32 / 2),
      quatRotateY(PI.float32 / 2),
      quatRotateZ(PI.float32 / 2),
      fromAxisAngle(normalize(vec3(2, -1, 4)), PI.float32 / 7)
    ]

    for localRot in rotationCases:
      let settings = newMutableCompoundShapeSettings()
      compoundAddShape(settings, localPos, localRot, coneShape)
      let compoundShape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      check not compoundShape.isNil
      checkClose(compoundShape.getCompoundSubShapePosition(0), localPos)

    physics.destroy()

  test "compound split preserves placement in zero gravity":
    let physics = newPhysicsSystem(
      maxBodies = 128,
      maxPairs = 128,
      maxConstraints = 128
    )
    physics.setGravity(vec3(0, 0, 0))
    let bi = physics.bodyInterface

    let bodyShape = newCylinderShape(TestCylinderHalfHeight, TestCylinderRadius)
    let coneShape = newTaperedCylinderShape(TestConeHalfHeight, TestConeTipRadius, TestCylinderRadius)
    check not bodyShape.isNil
    check not coneShape.isNil

    let noseLocalPos = vec3(0, TestCylinderHalfHeight + TestConeHalfHeight, 0)
    let compoundSettings = newMutableCompoundShapeSettings()
    compoundAddShape(compoundSettings, vec3(0, 0, 0), quat(0, 0, 0, 1), bodyShape)
    compoundAddShape(compoundSettings, noseLocalPos, quat(0, 0, 0, 1), coneShape)
    let compoundShape = compoundCreateShape(compoundSettings)
    destroyMutableCompoundShapeSettings(compoundSettings)
    check not compoundShape.isNil

    # Jolt should report the same child origins we used to build the compound.
    checkClose(compoundShape.getCompoundSubShapePosition(0), vec3(0, 0, 0))
    checkClose(compoundShape.getCompoundSubShapePosition(1), noseLocalPos)

    let spawnPos = dvec3(1000.0, 2000.0, 3000.0)
    let spawnRot = quat(0, 0, 0, 1)
    let combinedSettings = newBodyCreationSettings(
      compoundShape,
      spawnPos,
      spawnRot,
      Dynamic,
      TestLayer
    )
    combinedSettings.mass = TestCombinedMass
    combinedSettings.linearDamping = 0.0
    combinedSettings.angularDamping = 0.0

    let combinedBody = bi.createAndAddBody(combinedSettings, Activate)
    check not combinedBody.isNil
    bi.setLinearAndAngularVelocity(combinedBody, vec3(0, 0, 0), vec3(0, 0, 0))

    for _ in 0 ..< 10:
      echo "combined body position: ", bi.getPosition(combinedBody)
      physics.update(1.0 / 60.0, 1)

    let combinedOrigin = bi.getPosition(combinedBody)
    let combinedLinearVelocity = bi.getLinearVelocity(combinedBody)
    let combinedAngularVelocity = bi.getAngularVelocity(combinedBody)
    let combinedRot = bi.getRotation(combinedBody)

    checkClose(combinedOrigin, spawnPos)
    checkClose(combinedLinearVelocity, vec3(0, 0, 0))
    checkClose(combinedAngularVelocity, vec3(0, 0, 0))

    let lowerOriginLocal = compoundShape.getCompoundSubShapePosition(0)
    let upperOriginLocal = compoundShape.getCompoundSubShapePosition(1)
    let lowerComLocal = compoundShape.getCompoundSubShapePositionCOM(0)
    let upperComLocal = compoundShape.getCompoundSubShapePositionCOM(1)

    let lowerExpectedOrigin = combinedOrigin + lowerOriginLocal.toRVec3
    let upperExpectedOrigin = combinedOrigin + upperOriginLocal.toRVec3
    let lowerExpectedVelocity = combinedLinearVelocity + combinedAngularVelocity.cross(lowerComLocal)
    let upperExpectedVelocity = combinedLinearVelocity + combinedAngularVelocity.cross(upperComLocal)
    echo "lower expected origin: ", lowerExpectedOrigin
    echo "upper expected origin: ", upperExpectedOrigin

    # Split the combined body into 2 bodies using Jolt's reported child transforms.
    bi.removeBody(combinedBody)
    bi.destroyBody(combinedBody)

    let lowerSettings = newBodyCreationSettings(
      bodyShape,
      lowerExpectedOrigin,
      combinedRot,
      Dynamic,
      TestLayer
    )
    lowerSettings.mass = TestCylinderMass
    lowerSettings.linearDamping = 0.0
    lowerSettings.angularDamping = 0.0
    let lowerBody = bi.createAndAddBody(lowerSettings, Activate)
    bi.setLinearAndAngularVelocity(lowerBody, lowerExpectedVelocity, combinedAngularVelocity)

    let upperSettings = newBodyCreationSettings(
      coneShape,
      upperExpectedOrigin,
      combinedRot,
      Dynamic,
      TestLayer
    )
    upperSettings.mass = TestConeMass
    upperSettings.linearDamping = 0.0
    upperSettings.angularDamping = 0.0
    let upperBody = bi.createAndAddBody(upperSettings, Activate)
    bi.setLinearAndAngularVelocity(upperBody, upperExpectedVelocity, combinedAngularVelocity)

    checkClose(bi.getPosition(lowerBody), lowerExpectedOrigin)
    checkClose(bi.getPosition(upperBody), upperExpectedOrigin)
    checkClose(bi.getLinearVelocity(lowerBody), lowerExpectedVelocity)
    checkClose(bi.getLinearVelocity(upperBody), upperExpectedVelocity)

    for _ in 0 ..< 10:
      echo "lower body position: ", bi.getPosition(lowerBody)
      echo "upper body position: ", bi.getPosition(upperBody)
      physics.update(1.0 / 60.0, 1)

    # With zero gravity and zero starting motion, nothing should drift after the split.
    checkClose(bi.getPosition(lowerBody), lowerExpectedOrigin)
    checkClose(bi.getPosition(upperBody), upperExpectedOrigin)
    checkClose(bi.getLinearVelocity(lowerBody), lowerExpectedVelocity)
    checkClose(bi.getLinearVelocity(upperBody), upperExpectedVelocity)

    bi.removeBody(lowerBody)
    bi.destroyBody(lowerBody)
    bi.removeBody(upperBody)
    bi.destroyBody(upperBody)
    physics.destroy()
