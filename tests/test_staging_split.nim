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

suite "staging split":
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
