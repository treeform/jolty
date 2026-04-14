import
  std/[unittest],
  vmath,
  ../src/jolty

# Coverage notes:
# 1. Runtime physics init and teardown
# 2. Shape construction across primitive, mesh, heightfield, and compound types
# 3. Body creation, transform roundtrips, force application, and velocity writes
# 4. Matrix and quaternion helper coverage through direct math sweeps
# 5. Broad-phase, gravity, and repeated world rebuild scenarios
# 6. Multi-system independence checks
# 7. Mixed static/dynamic interaction coverage
# 8. Larger transform and point stress tables for regression protection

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

type
  AxisAngleCase = object
    axis: Vec3
    angle: float32

  TransformCase = object
    position: RVec3
    axis: Vec3
    angle: float32

const
  AxisAngleCases = [
    AxisAngleCase(axis: vec3(1, 0, 0), angle: 0.1'f32),
    AxisAngleCase(axis: vec3(0, 1, 0), angle: 0.2'f32),
    AxisAngleCase(axis: vec3(0, 0, 1), angle: 0.3'f32),
    AxisAngleCase(axis: normalize(vec3(1, 1, 0)), angle: 0.4'f32),
    AxisAngleCase(axis: normalize(vec3(1, 0, 1)), angle: 0.5'f32),
    AxisAngleCase(axis: normalize(vec3(0, 1, 1)), angle: 0.6'f32),
    AxisAngleCase(axis: normalize(vec3(1, 2, 3)), angle: 0.7'f32),
    AxisAngleCase(axis: normalize(vec3(-2, 1, 4)), angle: 0.8'f32),
    AxisAngleCase(axis: normalize(vec3(3, -1, 2)), angle: 0.9'f32),
    AxisAngleCase(axis: normalize(vec3(-1, -2, 5)), angle: 1.0'f32)
  ]

  TransformCases = [
    TransformCase(position: dvec3(0.0, 0.0, 0.0), axis: vec3(1, 0, 0), angle: 0.0'f32),
    TransformCase(position: dvec3(1.0, 2.0, 3.0), axis: vec3(1, 0, 0), angle: 0.15'f32),
    TransformCase(position: dvec3(-5.0, 4.0, 3.0), axis: vec3(0, 1, 0), angle: 0.25'f32),
    TransformCase(position: dvec3(9.0, -2.0, 7.0), axis: vec3(0, 0, 1), angle: 0.35'f32),
    TransformCase(position: dvec3(10.0, 20.0, 30.0), axis: normalize(vec3(1, 1, 0)), angle: 0.45'f32),
    TransformCase(position: dvec3(-10.0, 5.0, 2.0), axis: normalize(vec3(1, 0, 1)), angle: 0.55'f32),
    TransformCase(position: dvec3(100.0, 200.0, -50.0), axis: normalize(vec3(0, 1, 1)), angle: 0.65'f32),
    TransformCase(position: dvec3(-100.0, 50.0, 25.0), axis: normalize(vec3(1, 2, 3)), angle: 0.75'f32),
    TransformCase(position: dvec3(3.5, 4.5, 5.5), axis: normalize(vec3(-2, 1, 4)), angle: 0.85'f32),
    TransformCase(position: dvec3(-3.5, -4.5, -5.5), axis: normalize(vec3(3, -1, 2)), angle: 0.95'f32)
  ]

proc caseQuat(c: AxisAngleCase): Quat =
  fromAxisAngle(c.axis, c.angle)

proc caseQuat(c: TransformCase): Quat =
  fromAxisAngle(c.axis, c.angle)

proc quadMeshShape(): Shape =
  let meshVertices = [
    -1.0'f32, 0.0'f32, -1.0'f32,
     1.0'f32, 0.0'f32, -1.0'f32,
     1.0'f32, 0.0'f32,  1.0'f32,
    -1.0'f32, 0.0'f32,  1.0'f32
  ]
  let meshIndices = [0'u32, 1'u32, 2'u32, 0'u32, 2'u32, 3'u32]
  newMeshShape(
    unsafeAddr meshVertices[0],
    meshVertices.len div 3,
    unsafeAddr meshIndices[0],
    meshIndices.len
  )

proc smallHeightfieldShape(): HeightFieldShape =
  let samples = [
    0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32,
    0.0'f32, 1.0'f32, 1.0'f32, 0.0'f32,
    0.0'f32, 1.0'f32, 2.0'f32, 0.0'f32,
    0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32
  ]
  newHeightFieldShape(
    unsafeAddr samples[0],
    4,
    vec3(-1, 0, -1),
    vec3(1, 1, 1)
  )

type
  ForceCase = object
    force: Vec3
    point: Vec3

  ViewCase = object
    eye: Vec3
    target: Vec3
    up: Vec3

const
  ForceCases = [
    ForceCase(force: vec3(0, 50, 0), point: vec3(2, 0, 0)),
    ForceCase(force: vec3(0, 60, 0), point: vec3(-2, 0, 0)),
    ForceCase(force: vec3(40, 0, 0), point: vec3(0, 2, 0)),
    ForceCase(force: vec3(-40, 0, 0), point: vec3(0, -2, 0)),
    ForceCase(force: vec3(0, 0, 30), point: vec3(0, 2, 0)),
    ForceCase(force: vec3(0, 0, -30), point: vec3(0, -2, 0)),
    ForceCase(force: vec3(25, 10, 0), point: vec3(0, 0, 2)),
    ForceCase(force: vec3(-25, 10, 0), point: vec3(0, 0, -2))
  ]

  ViewCases = [
    ViewCase(eye: vec3(0, 0, 5), target: vec3(0, 0, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(5, 5, 5), target: vec3(0, 0, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-5, 3, 7), target: vec3(1, 0, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(2, 8, -4), target: vec3(0, 1, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-7, 6, -3), target: vec3(-1, 2, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(3, 4, 9), target: vec3(1, -1, 2), up: vec3(0, 1, 0))
  ]

  ScaleCases = [
    vec3(1, 1, 1),
    vec3(2, 1, 1),
    vec3(1, 2, 1),
    vec3(1, 1, 2),
    vec3(2, 3, 4),
    vec3(0.5, 1.5, 2.5),
    vec3(3, 0.75, 1.25),
    vec3(1.2, 1.4, 1.6)
  ]

  TranslationCases = [
    vec3(0, 0, 0),
    vec3(1, 2, 3),
    vec3(-1, 2, -3),
    vec3(10, 20, 30),
    vec3(-10, 5, 2),
    vec3(100, -50, 25),
    vec3(3.5, 4.5, 5.5),
    vec3(-3.5, -4.5, -5.5)
  ]

  GravityCases = [
    vec3(0, 0, 0),
    vec3(0, -9.8, 0),
    vec3(0, 9.8, 0),
    vec3(1, -2, 3),
    vec3(-4, 5, -6),
    vec3(0.5, 0.25, -0.75)
  ]

  LocalPointCases = [
    vec3(0, 0, 0),
    vec3(1, 0, 0),
    vec3(0, 1, 0),
    vec3(0, 0, 1),
    vec3(1, 2, 3),
    vec3(-1, -2, -3),
    vec3(0.25, -0.5, 0.75),
    vec3(-0.25, 1.5, -2.0),
    vec3(4, -1, 2),
    vec3(-3, 5, 1)
  ]

  ProjectionCases = [
    (PI.float32 / 6, 1.0'f32, 0.1'f32, 10.0'f32),
    (PI.float32 / 4, 4'f32 / 3'f32, 0.1'f32, 100.0'f32),
    (PI.float32 / 3, 16'f32 / 9'f32, 0.5'f32, 250.0'f32),
    (PI.float32 / 2, 21'f32 / 9'f32, 1.0'f32, 500.0'f32),
    (0.9'f32, 1.5'f32, 0.01'f32, 1000.0'f32)
  ]

  ExtendedAxisAngleCases = [
    AxisAngleCase(
      axis: normalize(vec3(2, 3, 4)),
      angle: 0.11'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(-4, 1, 2)),
      angle: 0.21'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(5, -2, 1)),
      angle: 0.31'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(1, -3, 2)),
      angle: 0.41'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(2, 5, -1)),
      angle: 0.51'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(-1, 4, 3)),
      angle: 0.61'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(3, 2, -5)),
      angle: 0.71'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(-5, 2, 3)),
      angle: 0.81'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(4, -4, 1)),
      angle: 0.91'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(1, 5, 5)),
      angle: 1.01'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(-3, -2, 6)),
      angle: 1.11'f32
    ),
    AxisAngleCase(
      axis: normalize(vec3(6, 1, -2)),
      angle: 1.21'f32
    )
  ]

  ExtendedTransformCases = [
    TransformCase(
      position: dvec3(11.0, 12.0, 13.0),
      axis: normalize(vec3(2, 3, 4)),
      angle: 0.11'f32
    ),
    TransformCase(
      position: dvec3(-11.0, 7.0, 9.0),
      axis: normalize(vec3(-4, 1, 2)),
      angle: 0.21'f32
    ),
    TransformCase(
      position: dvec3(21.0, -8.0, 4.0),
      axis: normalize(vec3(5, -2, 1)),
      angle: 0.31'f32
    ),
    TransformCase(
      position: dvec3(-31.0, 18.0, -14.0),
      axis: normalize(vec3(1, -3, 2)),
      angle: 0.41'f32
    ),
    TransformCase(
      position: dvec3(41.0, 2.5, -7.0),
      axis: normalize(vec3(2, 5, -1)),
      angle: 0.51'f32
    ),
    TransformCase(
      position: dvec3(-51.0, 6.0, 17.0),
      axis: normalize(vec3(-1, 4, 3)),
      angle: 0.61'f32
    ),
    TransformCase(
      position: dvec3(61.0, -16.0, 27.0),
      axis: normalize(vec3(3, 2, -5)),
      angle: 0.71'f32
    ),
    TransformCase(
      position: dvec3(-71.0, 26.0, -37.0),
      axis: normalize(vec3(-5, 2, 3)),
      angle: 0.81'f32
    ),
    TransformCase(
      position: dvec3(81.0, -36.0, 47.0),
      axis: normalize(vec3(4, -4, 1)),
      angle: 0.91'f32
    ),
    TransformCase(
      position: dvec3(-91.0, 46.0, 57.0),
      axis: normalize(vec3(1, 5, 5)),
      angle: 1.01'f32
    ),
    TransformCase(
      position: dvec3(101.0, -56.0, -67.0),
      axis: normalize(vec3(-3, -2, 6)),
      angle: 1.11'f32
    ),
    TransformCase(
      position: dvec3(-111.0, 66.0, 77.0),
      axis: normalize(vec3(6, 1, -2)),
      angle: 1.21'f32
    )
  ]

  DeepAxisAngleCases = [
    AxisAngleCase(axis: normalize(vec3(7, 2, 1)), angle: 0.13'f32),
    AxisAngleCase(axis: normalize(vec3(-6, 3, 2)), angle: 0.23'f32),
    AxisAngleCase(axis: normalize(vec3(5, -4, 3)), angle: 0.33'f32),
    AxisAngleCase(axis: normalize(vec3(4, 5, -2)), angle: 0.43'f32),
    AxisAngleCase(axis: normalize(vec3(-3, 6, 1)), angle: 0.53'f32),
    AxisAngleCase(axis: normalize(vec3(2, -7, 4)), angle: 0.63'f32),
    AxisAngleCase(axis: normalize(vec3(1, 8, -5)), angle: 0.73'f32),
    AxisAngleCase(axis: normalize(vec3(-2, 5, 7)), angle: 0.83'f32),
    AxisAngleCase(axis: normalize(vec3(3, -6, 8)), angle: 0.93'f32),
    AxisAngleCase(axis: normalize(vec3(-4, 7, -3)), angle: 1.03'f32),
    AxisAngleCase(axis: normalize(vec3(5, 8, 2)), angle: 1.13'f32),
    AxisAngleCase(axis: normalize(vec3(-6, 1, 9)), angle: 1.23'f32),
    AxisAngleCase(axis: normalize(vec3(7, -2, 4)), angle: 1.33'f32),
    AxisAngleCase(axis: normalize(vec3(-8, 3, 5)), angle: 1.43'f32),
    AxisAngleCase(axis: normalize(vec3(9, 4, -1)), angle: 1.53'f32),
    AxisAngleCase(axis: normalize(vec3(-5, -5, 6)), angle: 1.63'f32),
    AxisAngleCase(axis: normalize(vec3(4, 9, -2)), angle: 1.73'f32),
    AxisAngleCase(axis: normalize(vec3(-3, 8, 7)), angle: 1.83'f32),
    AxisAngleCase(axis: normalize(vec3(2, -9, 5)), angle: 1.93'f32),
    AxisAngleCase(axis: normalize(vec3(-1, 7, -8)), angle: 2.03'f32)
  ]

  DeepTransformCases = [
    TransformCase(position: dvec3(121.0, 11.0, -21.0), axis: normalize(vec3(7, 2, 1)), angle: 0.13'f32),
    TransformCase(position: dvec3(-131.0, 12.0, 22.0), axis: normalize(vec3(-6, 3, 2)), angle: 0.23'f32),
    TransformCase(position: dvec3(141.0, -13.0, 23.0), axis: normalize(vec3(5, -4, 3)), angle: 0.33'f32),
    TransformCase(position: dvec3(-151.0, 14.0, -24.0), axis: normalize(vec3(4, 5, -2)), angle: 0.43'f32),
    TransformCase(position: dvec3(161.0, 15.0, 25.0), axis: normalize(vec3(-3, 6, 1)), angle: 0.53'f32),
    TransformCase(position: dvec3(-171.0, -16.0, 26.0), axis: normalize(vec3(2, -7, 4)), angle: 0.63'f32),
    TransformCase(position: dvec3(181.0, 17.0, -27.0), axis: normalize(vec3(1, 8, -5)), angle: 0.73'f32),
    TransformCase(position: dvec3(-191.0, 18.0, 28.0), axis: normalize(vec3(-2, 5, 7)), angle: 0.83'f32),
    TransformCase(position: dvec3(201.0, -19.0, 29.0), axis: normalize(vec3(3, -6, 8)), angle: 0.93'f32),
    TransformCase(position: dvec3(-211.0, 20.0, -30.0), axis: normalize(vec3(-4, 7, -3)), angle: 1.03'f32),
    TransformCase(position: dvec3(221.0, 21.0, 31.0), axis: normalize(vec3(5, 8, 2)), angle: 1.13'f32),
    TransformCase(position: dvec3(-231.0, -22.0, 32.0), axis: normalize(vec3(-6, 1, 9)), angle: 1.23'f32),
    TransformCase(position: dvec3(241.0, 23.0, -33.0), axis: normalize(vec3(7, -2, 4)), angle: 1.33'f32),
    TransformCase(position: dvec3(-251.0, 24.0, 34.0), axis: normalize(vec3(-8, 3, 5)), angle: 1.43'f32),
    TransformCase(position: dvec3(261.0, -25.0, 35.0), axis: normalize(vec3(9, 4, -1)), angle: 1.53'f32),
    TransformCase(position: dvec3(-271.0, 26.0, -36.0), axis: normalize(vec3(-5, -5, 6)), angle: 1.63'f32),
    TransformCase(position: dvec3(281.0, 27.0, 37.0), axis: normalize(vec3(4, 9, -2)), angle: 1.73'f32),
    TransformCase(position: dvec3(-291.0, -28.0, 38.0), axis: normalize(vec3(-3, 8, 7)), angle: 1.83'f32),
    TransformCase(position: dvec3(301.0, 29.0, -39.0), axis: normalize(vec3(2, -9, 5)), angle: 1.93'f32),
    TransformCase(position: dvec3(-311.0, 30.0, 40.0), axis: normalize(vec3(-1, 7, -8)), angle: 2.03'f32)
  ]

  DeepViewCases = [
    ViewCase(eye: vec3(10, 2, 5), target: vec3(0, 0, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-12, 4, 7), target: vec3(1, 1, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(14, 6, -9), target: vec3(-1, 2, 1), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-16, 8, 11), target: vec3(2, -1, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(18, 10, -13), target: vec3(-2, 0, 2), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-20, 12, 15), target: vec3(3, 1, -1), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(22, 14, -17), target: vec3(-3, 2, 1), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-24, 16, 19), target: vec3(4, -2, 0), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(26, 18, -21), target: vec3(-4, 3, 2), up: vec3(0, 1, 0)),
    ViewCase(eye: vec3(-28, 20, 23), target: vec3(5, 0, -2), up: vec3(0, 1, 0))
  ]

  DeepLocalPointCases = [
    vec3(2, 1, 0),
    vec3(-2, 1, 0),
    vec3(0, 2, 1),
    vec3(0, -2, 1),
    vec3(1, 0, 2),
    vec3(1, 0, -2),
    vec3(2, 3, 4),
    vec3(-2, 3, 4),
    vec3(2, -3, 4),
    vec3(2, 3, -4),
    vec3(-2, -3, -4),
    vec3(0.5, 1.5, 2.5),
    vec3(-0.5, 1.5, 2.5),
    vec3(0.5, -1.5, 2.5),
    vec3(0.5, 1.5, -2.5),
    vec3(4.5, -0.5, 1.25),
    vec3(-4.5, 0.5, -1.25),
    vec3(3.25, 2.75, -0.75),
    vec3(-3.25, -2.75, 0.75),
    vec3(1.125, -1.375, 1.625)
  ]

  DeepScaleCases = [
    vec3(1.1, 0.9, 1.3),
    vec3(1.2, 1.4, 0.8),
    vec3(0.7, 1.5, 1.6),
    vec3(1.8, 0.6, 1.1),
    vec3(2.2, 1.1, 0.9),
    vec3(0.95, 2.05, 1.25),
    vec3(1.75, 1.35, 0.65),
    vec3(0.85, 0.95, 2.15),
    vec3(1.6, 1.7, 1.8),
    vec3(2.4, 0.75, 1.05)
  ]

  DeepProjectionCases = [
    (0.55'f32, 1.1'f32, 0.05'f32, 50.0'f32),
    (0.65'f32, 1.2'f32, 0.10'f32, 75.0'f32),
    (0.75'f32, 1.3'f32, 0.15'f32, 100.0'f32),
    (0.85'f32, 1.4'f32, 0.20'f32, 125.0'f32),
    (0.95'f32, 1.5'f32, 0.25'f32, 150.0'f32),
    (1.05'f32, 1.6'f32, 0.30'f32, 200.0'f32),
    (1.15'f32, 1.7'f32, 0.35'f32, 250.0'f32),
    (1.25'f32, 1.8'f32, 0.40'f32, 300.0'f32),
    (1.35'f32, 1.9'f32, 0.45'f32, 400.0'f32),
    (1.45'f32, 2.0'f32, 0.50'f32, 500.0'f32)
  ]

  StressAxisAngleCases = [
    AxisAngleCase(axis: normalize(vec3(10, 1, 2)), angle: 0.17'f32),
    AxisAngleCase(axis: normalize(vec3(-9, 2, 3)), angle: 0.27'f32),
    AxisAngleCase(axis: normalize(vec3(8, -3, 4)), angle: 0.37'f32),
    AxisAngleCase(axis: normalize(vec3(-7, 4, -5)), angle: 0.47'f32),
    AxisAngleCase(axis: normalize(vec3(6, 5, 6)), angle: 0.57'f32),
    AxisAngleCase(axis: normalize(vec3(-5, -6, 7)), angle: 0.67'f32),
    AxisAngleCase(axis: normalize(vec3(4, 7, -8)), angle: 0.77'f32),
    AxisAngleCase(axis: normalize(vec3(-3, 8, 9)), angle: 0.87'f32),
    AxisAngleCase(axis: normalize(vec3(2, -9, 10)), angle: 0.97'f32),
    AxisAngleCase(axis: normalize(vec3(-1, 10, -4)), angle: 1.07'f32),
    AxisAngleCase(axis: normalize(vec3(3, 11, 5)), angle: 1.17'f32),
    AxisAngleCase(axis: normalize(vec3(-4, 12, -6)), angle: 1.27'f32),
    AxisAngleCase(axis: normalize(vec3(5, -13, 7)), angle: 1.37'f32),
    AxisAngleCase(axis: normalize(vec3(-6, 14, 8)), angle: 1.47'f32),
    AxisAngleCase(axis: normalize(vec3(7, 15, -9)), angle: 1.57'f32),
    AxisAngleCase(axis: normalize(vec3(-8, 16, 10)), angle: 1.67'f32)
  ]

  StressTransformCases = [
    TransformCase(position: dvec3(321.0, 31.0, -41.0), axis: normalize(vec3(10, 1, 2)), angle: 0.17'f32),
    TransformCase(position: dvec3(-331.0, 32.0, 42.0), axis: normalize(vec3(-9, 2, 3)), angle: 0.27'f32),
    TransformCase(position: dvec3(341.0, -33.0, 43.0), axis: normalize(vec3(8, -3, 4)), angle: 0.37'f32),
    TransformCase(position: dvec3(-351.0, 34.0, -44.0), axis: normalize(vec3(-7, 4, -5)), angle: 0.47'f32),
    TransformCase(position: dvec3(361.0, 35.0, 45.0), axis: normalize(vec3(6, 5, 6)), angle: 0.57'f32),
    TransformCase(position: dvec3(-371.0, -36.0, 46.0), axis: normalize(vec3(-5, -6, 7)), angle: 0.67'f32),
    TransformCase(position: dvec3(381.0, 37.0, -47.0), axis: normalize(vec3(4, 7, -8)), angle: 0.77'f32),
    TransformCase(position: dvec3(-391.0, 38.0, 48.0), axis: normalize(vec3(-3, 8, 9)), angle: 0.87'f32),
    TransformCase(position: dvec3(401.0, -39.0, 49.0), axis: normalize(vec3(2, -9, 10)), angle: 0.97'f32),
    TransformCase(position: dvec3(-411.0, 40.0, -50.0), axis: normalize(vec3(-1, 10, -4)), angle: 1.07'f32),
    TransformCase(position: dvec3(421.0, 41.0, 51.0), axis: normalize(vec3(3, 11, 5)), angle: 1.17'f32),
    TransformCase(position: dvec3(-431.0, -42.0, 52.0), axis: normalize(vec3(-4, 12, -6)), angle: 1.27'f32),
    TransformCase(position: dvec3(441.0, 43.0, -53.0), axis: normalize(vec3(5, -13, 7)), angle: 1.37'f32),
    TransformCase(position: dvec3(-451.0, 44.0, 54.0), axis: normalize(vec3(-6, 14, 8)), angle: 1.47'f32),
    TransformCase(position: dvec3(461.0, -45.0, 55.0), axis: normalize(vec3(7, 15, -9)), angle: 1.57'f32),
    TransformCase(position: dvec3(-471.0, 46.0, -56.0), axis: normalize(vec3(-8, 16, 10)), angle: 1.67'f32)
  ]

  StressPointCases = [
    vec3(5, 1, 2),
    vec3(-5, 1, 2),
    vec3(5, -1, 2),
    vec3(5, 1, -2),
    vec3(-5, -1, -2),
    vec3(2.5, 3.5, 4.5),
    vec3(-2.5, 3.5, 4.5),
    vec3(2.5, -3.5, 4.5),
    vec3(2.5, 3.5, -4.5),
    vec3(-2.5, -3.5, -4.5),
    vec3(6.25, -1.75, 0.5),
    vec3(-6.25, 1.75, -0.5),
    vec3(3.125, 2.875, -1.625),
    vec3(-3.125, -2.875, 1.625),
    vec3(0.875, -4.25, 2.375),
    vec3(-0.875, 4.25, -2.375)
  ]

  StressGravityCases = [
    vec3(0, -12, 0),
    vec3(0, 12, 0),
    vec3(6, -3, 2),
    vec3(-6, 3, -2),
    vec3(4, 5, -6),
    vec3(-4, -5, 6),
    vec3(2.5, -7.5, 1.5),
    vec3(-2.5, 7.5, -1.5)
  ]

  FinalTransformCases = [
    TransformCase(
      position: dvec3(501.0, 51.0, -61.0),
      axis: normalize(vec3(11, 2, 3)),
      angle: 0.19'f32
    ),
    TransformCase(
      position: dvec3(-511.0, 52.0, 62.0),
      axis: normalize(vec3(-10, 3, 4)),
      angle: 0.39'f32
    ),
    TransformCase(
      position: dvec3(521.0, -53.0, 63.0),
      axis: normalize(vec3(9, -4, 5)),
      angle: 0.59'f32
    ),
    TransformCase(
      position: dvec3(-531.0, 54.0, -64.0),
      axis: normalize(vec3(-8, 5, -6)),
      angle: 0.79'f32
    ),
    TransformCase(
      position: dvec3(541.0, 55.0, 65.0),
      axis: normalize(vec3(7, 6, 7)),
      angle: 0.99'f32
    ),
    TransformCase(
      position: dvec3(-551.0, -56.0, 66.0),
      axis: normalize(vec3(-6, -7, 8)),
      angle: 1.19'f32
    ),
    TransformCase(
      position: dvec3(561.0, 57.0, -67.0),
      axis: normalize(vec3(5, 8, -9)),
      angle: 1.39'f32
    ),
    TransformCase(
      position: dvec3(-571.0, 58.0, 68.0),
      axis: normalize(vec3(-4, 9, 10)),
      angle: 1.59'f32
    )
  ]

  FinalPointCases = [
    vec3(7, 1, 3),
    vec3(-7, 1, 3),
    vec3(7, -1, 3),
    vec3(7, 1, -3),
    vec3(-7, -1, -3),
    vec3(3.5, 4.5, 5.5),
    vec3(-3.5, 4.5, 5.5),
    vec3(3.5, -4.5, 5.5),
    vec3(3.5, 4.5, -5.5),
    vec3(-3.5, -4.5, -5.5)
  ]

suite "jolty api":
  test "quat identity helper returns unit quaternion":
    checkClose(joltQuatIdentityQuat(), quat(0, 0, 0, 1))

  test "quat rotation helper rotates vectors":
    let q = joltQuatRotationQuat(vec3(0, 1, 0), PI.float32 / 2)
    checkClose(q, fromAxisAngle(vec3(0, 1, 0), PI.float32 / 2))
    checkClose(
      joltQuatRotateVec3Vec(q, vec3(1, 0, 0)),
      vec3(0, 0, -1)
    )

  test "quat inverse and multiply undo a rotation":
    let q = joltQuatRotationQuat(vec3(1, 0, 0), PI.float32 / 3)
    let inv = joltQuatInverseQuat(q)
    let combined = joltQuatMultiplyQuat(q, inv)
    checkClose(combined, quat(0, 0, 0, 1))

  test "quat slerp interpolates halfway between orientations":
    let a = joltQuatIdentityQuat()
    let b = joltQuatRotationQuat(vec3(0, 0, 1), PI.float32)
    let mid = joltQuatSlerpQuat(a, b, 0.5)
    checkClose(
      joltQuatRotateVec3Vec(mid, vec3(1, 0, 0)),
      vec3(0, -1, 0)
    )

  test "quat from-to rotates the source vector into the target":
    let q = joltQuatFromToQuat(vec3(1, 0, 0), vec3(0, 1, 0))
    checkClose(
      joltQuatRotateVec3Vec(q, vec3(1, 0, 0)),
      vec3(0, 1, 0)
    )

  test "quat axis-angle and euler helpers report expected values":
    let q = joltQuatRotationQuat(vec3(0, 1, 0), PI.float32 / 4)
    let axisAngle = joltQuatGetAxisAngleVec(q)
    let euler = joltQuatGetEulerAnglesVec(q)
    checkClose(axisAngle.x, 0, 2e-4'f32)
    checkClose(axisAngle.y, 1, 2e-4'f32)
    checkClose(axisAngle.z, 0, 2e-4'f32)
    checkClose(axisAngle.w, PI.float32 / 4, 2e-4'f32)
    checkClose(euler, vec3(0, PI.float32 / 4, 0), 2e-4'f32)

  test "vec3 helpers normalize and cross correctly":
    checkClose(joltVec3NormalizeVec(vec3(3, 0, 4)), normalize(vec3(3, 0, 4)))
    checkClose(joltVec3CrossVec(vec3(1, 0, 0), vec3(0, 1, 0)), vec3(0, 0, 1))

  test "mat44 identity and memory layout helpers expose expected entries":
    let ident = joltMat44IdentityMat()
    let raw = joltMat44FromMemoryMat(
      1, 2, 3, 4,
      5, 6, 7, 8,
      9, 10, 11, 12,
      13, 14, 15, 16
    )
    checkClose(joltMat44GetValue(ident, 0, 0), 1)
    checkClose(joltMat44GetValue(ident, 3, 3), 1)
    checkClose(joltMat44GetValue(raw, 0, 0), 1)
    checkClose(joltMat44GetValue(raw, 0, 3), 13)
    checkClose(joltMat44GetValue(raw, 2, 1), 7)
    checkClose(joltMat44GetValue(raw, 3, 2), 12)

  test "mat44 translation and scale helpers transform vectors":
    let translation = joltMat44TranslationMat(10, 20, 30)
    let scale = joltMat44ScaleMat(2, 3, 4)
    checkClose(joltMat44MultiplyVec3Vec(translation, vec3(1, 2, 3)), vec3(11, 22, 33))
    checkClose(joltMat44MultiplyVec4Vec(scale, vec4(1, 2, 3, 1)), vec4(2, 6, 12, 1))

  test "mat44 rotation and inverse helpers roundtrip vectors":
    let rot = joltMat44RotationYMat(PI.float32 / 2)
    let inv = joltMat44InverseMat(rot)
    let rotated = joltMat44MultiplyVec3Vec(rot, vec3(1, 0, 0))
    let restored = joltMat44MultiplyVec3Vec(inv, rotated)
    checkClose(rotated, vec3(0, 0, -1))
    checkClose(restored, vec3(1, 0, 0))

  test "mat44 multiply composes transforms in the expected order":
    let translation = joltMat44TranslationMat(5, 0, 0)
    let scale = joltMat44ScaleMat(2, 2, 2)
    let composed = joltMat44MultiplyMat(translation, scale)
    checkClose(joltMat44MultiplyVec3Vec(composed, vec3(1, 1, 1)), vec3(7, 2, 2))

  test "mat44 quaternion helpers preserve orientation":
    let q = joltQuatRotationQuat(vec3(0, 0, 1), PI.float32 / 2)
    let rot = joltMat44FromQuatMat(q)
    let extracted = joltMat44GetQuaternionQuat(rot)
    let safeRot = joltMat44GetRotationSafeMat(rot)
    checkClose(extracted, quat(0, 0, sin(PI.float32 / 4), cos(PI.float32 / 4)))
    checkClose(joltMat44MultiplyVec3Vec(safeRot, vec3(1, 0, 0)), vec3(0, 1, 0))

  test "mat44 camera helpers produce invertible view projection pieces":
    let look = joltMat44LookAtMat(vec3(0, 0, 5), vec3(0, 0, 0), vec3(0, 1, 0))
    let invLook = joltMat44InverseMat(look)
    let perspective = joltMat44PerspectiveMat(PI.float32 / 3, 16'f32 / 9'f32, 0.1, 100)
    let originInView = joltMat44MultiplyVec3Vec(look, vec3(0, 0, 0))
    let originBack = joltMat44MultiplyVec3Vec(invLook, originInView)
    checkClose(originBack, vec3(0, 0, 0), 2e-4'f32)
    check joltMat44GetValue(perspective, 0, 0) != 0
    check joltMat44GetValue(perspective, 1, 1) != 0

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

  test "vec3 overloads for body creation and setPosition work":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 1, 1))
    let startRot = fromAxisAngle(vec3(0, 0, 1), 0.25)
    let settings = newBodyCreationSettings(shape, vec3(1, 2, 3), startRot, Dynamic, TestLayer)
    settings.mass = 1.25
    let body = bi.createAndAddBody(settings, Activate)

    bi.setPosition(body, vec3(9, 8, 7))
    checkClose(bi.getPosition(body), dvec3(9, 8, 7))
    checkClose(bi.getRotation(body), startRot)

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "explicit mass override changes reported body mass":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    let settings = newBodyCreationSettings(shape, dvec3(0, 0, 0), quat(0, 0, 0, 1), Dynamic, TestLayer)
    settings.overrideMassProperties = MassAndInertiaProvided
    settings.overrideMass = 7.5
    let body = bi.createAndAddBody(settings, Activate)

    checkClose(physics.getBodyMass(body), 7.5'f32)

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "force at position using rvec3 adds angular velocity":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 1, 1))
    let settings = dynamicSettings(shape, dvec3(0, 0, 0), quat(0, 0, 0, 1))
    let body = bi.createAndAddBody(settings, Activate)

    bi.addForceAtPosition(body, vec3(0, 50, 0), dvec3(2, 0, 0))
    physics.update(1.0 / 60.0, 1)

    let angular = bi.getAngularVelocity(body)
    check abs(angular.z) > 0

    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "force at position using vec3 overload adds angular velocity":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 1, 1))
    let settings = dynamicSettings(shape, dvec3(0, 0, 0), quat(0, 0, 0, 1))
    let body = bi.createAndAddBody(settings, Activate)

    bi.addForceAtPosition(body, vec3(0, 50, 0), vec3(-2, 0, 0))
    physics.update(1.0 / 60.0, 1)

    let angular = bi.getAngularVelocity(body)
    check abs(angular.z) > 0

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

  test "optimize broad phase can run after static bodies are added":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let floorShape = newBoxShape(vec3(10, 1, 10))
    let bodyA = bi.createAndAddBody(
      newBodyCreationSettings(floorShape, dvec3(0, -5, 0), quat(0, 0, 0, 1), Static, TestLayer),
      DontActivate
    )
    let bodyB = bi.createAndAddBody(
      newBodyCreationSettings(floorShape, dvec3(20, -5, 0), quat(0, 0, 0, 1), Static, TestLayer),
      DontActivate
    )

    physics.optimizeBroadPhase()
    checkClose(bi.getPosition(bodyA), dvec3(0, -5, 0))
    checkClose(bi.getPosition(bodyB), dvec3(20, -5, 0))

    bi.removeBody(bodyA)
    bi.destroyBody(bodyA)
    bi.removeBody(bodyB)
    bi.destroyBody(bodyB)
    physics.destroy()

  test "quat inverse helper matches vmath across many axis-angle cases":
    for c in AxisAngleCases:
      let q = caseQuat(c)
      let inv = joltQuatInverseQuat(q)
      let source = normalize(vec3(1, 2, 3))
      let rotated = joltQuatRotateVec3Vec(q, source)
      let restored = joltQuatRotateVec3Vec(inv, rotated)
      checkClose(restored, source, 2e-4'f32)

  test "quat multiply helper matches vmath composition across many cases":
    for i in 0 ..< AxisAngleCases.len - 1:
      let a = caseQuat(AxisAngleCases[i])
      let b = caseQuat(AxisAngleCases[i + 1])
      let combined = normalize(joltQuatMultiplyQuat(a, b))
      let source = normalize(vec3(1, 2, 3))
      let sequential = joltQuatRotateVec3Vec(a, joltQuatRotateVec3Vec(b, source))
      let composed = joltQuatRotateVec3Vec(combined, source)
      checkClose(composed, sequential, 2e-4'f32)

  test "quat rotate helper matches vmath rotated vectors across many cases":
    let vectors = [
      vec3(1, 0, 0),
      vec3(0, 1, 0),
      vec3(0, 0, 1),
      normalize(vec3(1, 2, 3)),
      normalize(vec3(-2, 1, 4))
    ]
    for c in AxisAngleCases:
      let q = caseQuat(c)
      for v in vectors:
        checkClose(joltQuatRotateVec3Vec(q, v), q * v, 2e-4'f32)

  test "quat from-to helper handles multiple vector pairs":
    let pairs = [
      (vec3(1, 0, 0), vec3(0, 1, 0)),
      (vec3(0, 1, 0), vec3(0, 0, 1)),
      (vec3(0, 0, 1), vec3(1, 0, 0)),
      (normalize(vec3(1, 2, 3)), normalize(vec3(-3, 1, 2))),
      (normalize(vec3(-2, 4, 1)), normalize(vec3(3, -1, 5)))
    ]
    for (fromDir, toDir) in pairs:
      let q = joltQuatFromToQuat(fromDir, toDir)
      checkClose(joltQuatRotateVec3Vec(q, fromDir), toDir, 2e-4'f32)

  test "quat axis-angle helper roundtrips multiple inputs":
    for c in AxisAngleCases:
      let q = caseQuat(c)
      let axisAngle = joltQuatGetAxisAngleVec(q)
      checkClose(axisAngle.w, c.angle, 2e-4'f32)
      checkClose(vec3(axisAngle.x, axisAngle.y, axisAngle.z), c.axis, 2e-4'f32)

  test "mat44 rotation x helper matches vmath":
    let angles = [0.1'f32, 0.2'f32, 0.3'f32, 0.4'f32, 0.5'f32]
    for angle in angles:
      let m = joltMat44RotationXMat(angle)
      let v = vec3(0, 1, 0)
      checkClose(joltMat44MultiplyVec3Vec(m, v), quatRotateX(angle) * v, 2e-4'f32)

  test "mat44 rotation y helper matches vmath":
    let angles = [0.15'f32, 0.25'f32, 0.35'f32, 0.45'f32, 0.55'f32]
    for angle in angles:
      let m = joltMat44RotationYMat(angle)
      let v = vec3(1, 0, 0)
      checkClose(joltMat44MultiplyVec3Vec(m, v), quatRotateY(angle) * v, 2e-4'f32)

  test "mat44 rotation z helper matches vmath":
    let angles = [0.12'f32, 0.22'f32, 0.32'f32, 0.42'f32, 0.52'f32]
    for angle in angles:
      let m = joltMat44RotationZMat(angle)
      let v = vec3(1, 0, 0)
      checkClose(joltMat44MultiplyVec3Vec(m, v), quatRotateZ(angle) * v, 2e-4'f32)

  test "mat44 quaternion conversion roundtrips multiple rotations":
    for c in AxisAngleCases:
      let q = caseQuat(c)
      let m = joltMat44FromQuatMat(q)
      let roundtrip = normalize(joltMat44GetQuaternionQuat(m))
      checkClose(roundtrip, normalize(q))

  test "mat44 inverse reverses translation and rotation combinations":
    for c in TransformCases:
      let translation = joltMat44TranslationMat(c.position.x.float32, c.position.y.float32, c.position.z.float32)
      let rotation = joltMat44FromQuatMat(caseQuat(c))
      let transform = joltMat44MultiplyMat(translation, rotation)
      let inverse = joltMat44InverseMat(transform)
      let point = vec3(1.25, -2.5, 3.75)
      let world = joltMat44MultiplyVec3Vec(transform, point)
      let restored = joltMat44MultiplyVec3Vec(inverse, world)
      checkClose(restored, point, 5e-4'f32)

  test "body transform roundtrips across many spawn cases":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 2, 3))
    for c in TransformCases:
      let settings = dynamicSettings(shape, c.position, caseQuat(c))
      let body = bi.createAndAddBody(settings, Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "body point in world matches vmath across many transform cases":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    let localPoints = [
      vec3(1, 0, 0),
      vec3(0, 1, 0),
      vec3(0, 0, 1),
      vec3(1, 2, 3),
      vec3(-1, -2, 0.5)
    ]
    for c in TransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for localPoint in localPoints:
        let expected = c.position + joltQuatRotateVec3Vec(q, localPoint).toRVec3
        checkClose(bi.getPointInWorld(body, localPoint), expected, 5e-4)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "compound subshape position and com remain queryable across many rotations":
    let physics = newTestPhysics()
    let base = newCapsuleShape(2, 0.5)
    let tip = newTaperedCapsuleShape(1, 0.25, 0.75)
    let offsets = [
      vec3(0, 3, 0),
      vec3(1, 4, -1),
      vec3(-2, 5, 2),
      vec3(3, 6, 1)
    ]
    for i, c in AxisAngleCases:
      let settings = newMutableCompoundShapeSettings()
      let offset = offsets[i mod offsets.len]
      compoundAddShape(settings, vec3(0, 0, 0), quat(0, 0, 0, 1), base)
      compoundAddShape(settings, offset, caseQuat(c), tip)
      let shape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      checkClose(shape.getCompoundSubShapePosition(0), vec3(0, 0, 0))
      checkClose(shape.getCompoundSubShapePosition(1), offset)
      let tipComA = shape.getCompoundSubShapePositionCOM(1)
      let tipComB = shape.getCompoundSubShapePositionCOM(1)
      checkClose(tipComA, tipComB)
      check abs(tipComA.y - offset.y) > 1e-4'f32
    physics.destroy()

  test "multiple physics systems stay independent":
    let physicsA = newTestPhysics()
    let physicsB = newTestPhysics()
    let biA = physicsA.bodyInterface
    let biB = physicsB.bodyInterface
    let shapeA = newBoxShape(vec3(1, 1, 1))
    let shapeB = newSphereShape(1)
    let bodyA = biA.createAndAddBody(dynamicSettings(shapeA, dvec3(1, 2, 3), quat(0, 0, 0, 1)), Activate)
    let bodyB = biB.createAndAddBody(dynamicSettings(shapeB, dvec3(-4, 5, -6), quat(0, 0, 0, 1)), Activate)
    biA.addForce(bodyA, vec3(0, 50, 0))
    physicsA.update(1.0 / 60.0, 1)
    check biA.getPosition(bodyA).y > 2.0
    checkClose(biB.getPosition(bodyB), dvec3(-4, 5, -6))
    biA.removeBody(bodyA)
    biA.destroyBody(bodyA)
    biB.removeBody(bodyB)
    biB.destroyBody(bodyB)
    physicsA.destroy()
    physicsB.destroy()

  test "repeated create and destroy works for every exported shape family":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shapes = [
      newBoxShape(vec3(1, 2, 3)),
      newSphereShape(1.5),
      newCylinderShape(2, 0.75),
      newCapsuleShape(2, 0.5),
      newTaperedCapsuleShape(2, 0.25, 0.75),
      newTaperedCylinderShape(2, 0.5, 1.0),
      quadMeshShape(),
      smallHeightfieldShape()
    ]
    for i, shape in shapes:
      for j in 0 ..< 3:
        let pos = dvec3(i.float64 * 10.0, j.float64 * 5.0, (i + j).float64)
        let body = bi.createAndAddBody(
          newBodyCreationSettings(shape, pos, quat(0, 0, 0, 1), Static, TestLayer),
          DontActivate
        )
        check not body.isNil
        checkClose(bi.getPosition(body), pos)
        bi.removeBody(body)
        bi.destroyBody(body)
    physics.destroy()

  test "body mass remains positive for default generated dynamic shapes":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shapes = [
      newBoxShape(vec3(1, 2, 3)),
      newSphereShape(1.5),
      newCylinderShape(2, 0.75),
      newCapsuleShape(2, 0.5),
      newTaperedCapsuleShape(2, 0.25, 0.75),
      newTaperedCylinderShape(2, 0.5, 1.0)
    ]
    for i, shape in shapes:
      let body = bi.createAndAddBody(
        dynamicSettings(shape, dvec3(i.float64, 0, 0), quat(0, 0, 0, 1)),
        Activate
      )
      check physics.getBodyMass(body) > 0
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "update with multiple substeps preserves rest state in zero gravity":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 1, 1))
    let body = bi.createAndAddBody(
      dynamicSettings(shape, dvec3(10, 20, 30), quat(0, 0, 0, 1)),
      Activate
    )
    for steps in [1, 2, 4, 8]:
      physics.update(1.0 / 60.0, steps)
    checkClose(bi.getPosition(body), dvec3(10, 20, 30))
    checkClose(bi.getLinearVelocity(body), vec3(0, 0, 0))
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "lookAt helper inverts correctly across many camera cases":
    for c in ViewCases:
      let look = joltMat44LookAtMat(c.eye, c.target, c.up)
      let inv = joltMat44InverseMat(look)
      let sample = vec3(0.25, -0.5, 1.75)
      let view = joltMat44MultiplyVec3Vec(look, sample)
      let world = joltMat44MultiplyVec3Vec(inv, view)
      checkClose(world, sample, 5e-4'f32)

  test "perspective helper produces stable nonzero diagonal values across cases":
    let fovs = [PI.float32 / 6, PI.float32 / 4, PI.float32 / 3, PI.float32 / 2]
    let aspects = [1.0'f32, 4'f32 / 3'f32, 16'f32 / 9'f32, 21'f32 / 9'f32]
    for fov in fovs:
      for aspect in aspects:
        let m = joltMat44PerspectiveMat(fov, aspect, 0.1, 500)
        check joltMat44GetValue(m, 0, 0) > 0
        check joltMat44GetValue(m, 1, 1) > 0
        check joltMat44GetValue(m, 2, 2) != 0
        check joltMat44GetValue(m, 3, 2) != 0

  test "force at position produces angular motion across many force cases":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 1, 1))
    for c in ForceCases:
      let body = bi.createAndAddBody(
        dynamicSettings(shape, dvec3(0, 0, 0), quat(0, 0, 0, 1)),
        Activate
      )
      bi.addForceAtPosition(body, c.force, c.point)
      physics.update(1.0 / 60.0, 1)
      let angular = bi.getAngularVelocity(body)
      check angular.x != 0 or angular.y != 0 or angular.z != 0
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "optimize broad phase remains safe across repeated world rebuilds":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let floorShape = newBoxShape(vec3(5, 1, 5))
    for wave in 0 ..< 4:
      var bodies: seq[BodyID] = @[]
      for i in 0 ..< 6:
        let body = bi.createAndAddBody(
          newBodyCreationSettings(
            floorShape,
            dvec3((wave * 10 + i).float64, -wave.float64, i.float64),
            quat(0, 0, 0, 1),
            Static,
            TestLayer
          ),
          DontActivate
        )
        bodies.add body
      physics.optimizeBroadPhase()
      for i, body in bodies:
        checkClose(bi.getPosition(body), dvec3((wave * 10 + i).float64, -wave.float64, i.float64))
        bi.removeBody(body)
        bi.destroyBody(body)
    physics.destroy()

  test "mesh bodies can be spawned at many exact positions":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let mesh = quadMeshShape()
    for c in TransformCases:
      let body = bi.createAndAddBody(
        newBodyCreationSettings(mesh, c.position, caseQuat(c), Static, TestLayer),
        DontActivate
      )
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "heightfield bodies can be spawned at many exact positions":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let heightfield = smallHeightfieldShape()
    for c in TransformCases:
      let body = bi.createAndAddBody(
        newBodyCreationSettings(heightfield, c.position, caseQuat(c), Static, TestLayer),
        DontActivate
      )
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "setPosition and setRotation can be applied repeatedly on one body":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let body = bi.createAndAddBody(
      dynamicSettings(newSphereShape(1), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
      Activate
    )
    for c in TransformCases:
      bi.setPosition(body, c.position)
      bi.setRotation(body, caseQuat(c))
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "linear and angular velocity setters preserve exact values across many cases":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let body = bi.createAndAddBody(
      dynamicSettings(newBoxShape(vec3(1, 1, 1)), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
      Activate
    )
    let linearCases = [
      vec3(1, 0, 0),
      vec3(0, 1, 0),
      vec3(0, 0, 1),
      vec3(1, 2, 3),
      vec3(-1, -2, -3),
      vec3(4, -5, 6)
    ]
    let angularCases = [
      vec3(0.1, 0.2, 0.3),
      vec3(-0.1, 0.4, -0.3),
      vec3(1.0, 0.0, -1.0),
      vec3(0.5, -0.5, 0.25),
      vec3(-0.75, 0.125, 0.5),
      vec3(0, 0, 0)
    ]
    for i in 0 ..< linearCases.len:
      bi.setLinearAndAngularVelocity(body, linearCases[i], angularCases[i])
      checkClose(bi.getLinearVelocity(body), linearCases[i])
      checkClose(bi.getAngularVelocity(body), angularCases[i])
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "translation helper preserves local deltas across many translations":
    for translation in TranslationCases:
      let m = joltMat44TranslationMat(translation.x, translation.y, translation.z)
      for point in LocalPointCases:
        let world = joltMat44MultiplyVec3Vec(m, point)
        checkClose(world - point, translation, 2e-4'f32)

  test "scale helper scales coordinates component-wise across many cases":
    for scale in ScaleCases:
      let m = joltMat44ScaleMat(scale.x, scale.y, scale.z)
      for point in LocalPointCases:
        let expected = vec3(point.x * scale.x, point.y * scale.y, point.z * scale.z)
        checkClose(joltMat44MultiplyVec3Vec(m, point), expected, 2e-4'f32)

  test "translation and scale composition remains invertible across many cases":
    for translation in TranslationCases:
      for scale in ScaleCases:
        let tm = joltMat44TranslationMat(translation.x, translation.y, translation.z)
        let sm = joltMat44ScaleMat(scale.x, scale.y, scale.z)
        let composed = joltMat44MultiplyMat(tm, sm)
        let inverse = joltMat44InverseMat(composed)
        for point in [vec3(1, 2, 3), vec3(-1, 0.5, 2), vec3(0.25, -0.75, 1.5)]:
          let world = joltMat44MultiplyVec3Vec(composed, point)
          let restored = joltMat44MultiplyVec3Vec(inverse, world)
          checkClose(restored, point, 5e-4'f32)

  test "rotation safe helper strips translation while preserving rotation effect":
    for c in AxisAngleCases:
      let rot = joltMat44FromQuatMat(caseQuat(c))
      for translation in TranslationCases:
        let transform = joltMat44MultiplyMat(
          joltMat44TranslationMat(translation.x, translation.y, translation.z),
          rot
        )
        let safeRot = joltMat44GetRotationSafeMat(transform)
        for point in [vec3(1, 0, 0), vec3(0, 1, 0), vec3(1, 2, 3)]:
          checkClose(
            joltMat44MultiplyVec3Vec(safeRot, point),
            joltMat44MultiplyVec3Vec(rot, point),
            5e-4'f32
          )

  test "lookAt maps its eye position to the origin across many camera cases":
    for c in ViewCases:
      let look = joltMat44LookAtMat(c.eye, c.target, c.up)
      checkClose(joltMat44MultiplyVec3Vec(look, c.eye), vec3(0, 0, 0), 5e-4'f32)

  test "perspective helper remains finite across many projection cases":
    for (fov, aspect, nearPlane, farPlane) in ProjectionCases:
      let m = joltMat44PerspectiveMat(fov, aspect, nearPlane, farPlane)
      for row in 0'i32 .. 3'i32:
        for col in 0'i32 .. 3'i32:
          let value = joltMat44GetValue(m, row, col)
          check value == value

  test "gravity can be set and worlds still initialize and destroy cleanly":
    for gravity in GravityCases:
      let physics = newPhysicsSystem(128, 128, 128)
      physics.setGravity(gravity)
      let bi = physics.bodyInterface
      let body = bi.createAndAddBody(
        dynamicSettings(newSphereShape(1), dvec3(0, 10, 0), quat(0, 0, 0, 1)),
        Activate
      )
      physics.update(1.0 / 60.0, 1)
      check not body.isNil
      bi.removeBody(body)
      bi.destroyBody(body)
      physics.destroy()

  test "gravity direction influences velocity sign across representative cases":
    let representativeCases = [
      vec3(0, -9.8, 0),
      vec3(0, 9.8, 0),
      vec3(3, 0, 0),
      vec3(-3, 0, 0),
      vec3(0, 0, 4),
      vec3(0, 0, -4)
    ]
    for gravity in representativeCases:
      let physics = newPhysicsSystem(128, 128, 128)
      physics.setGravity(gravity)
      let bi = physics.bodyInterface
      let body = bi.createAndAddBody(
        dynamicSettings(newSphereShape(1), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
        Activate
      )
      physics.update(1.0 / 30.0, 1)
      let vel = bi.getLinearVelocity(body)
      if gravity.x > 0: check vel.x > 0
      if gravity.x < 0: check vel.x < 0
      if gravity.y > 0: check vel.y > 0
      if gravity.y < 0: check vel.y < 0
      if gravity.z > 0: check vel.z > 0
      if gravity.z < 0: check vel.z < 0
      bi.removeBody(body)
      bi.destroyBody(body)
      physics.destroy()

  test "repeated add remove cycles keep body positions exact":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 1, 1))
    for cycle in 0 ..< 10:
      var bodies: seq[BodyID] = @[]
      for i, c in TransformCases:
        let body = bi.createAndAddBody(
          newBodyCreationSettings(shape, c.position + dvec3(cycle.float64, 0, 0), caseQuat(c), Static, TestLayer),
          DontActivate
        )
        bodies.add body
      for i, c in TransformCases:
        checkClose(bi.getPosition(bodies[i]), c.position + dvec3(cycle.float64, 0, 0))
        checkClose(bi.getRotation(bodies[i]), caseQuat(c))
        bi.removeBody(bodies[i])
        bi.destroyBody(bodies[i])
    physics.destroy()

  test "compound bodies with three children preserve child origin queries":
    let physics = newTestPhysics()
    let root = newBoxShape(vec3(1, 1, 1))
    let wing = newCylinderShape(1, 0.25)
    let nose = newTaperedCylinderShape(1, 0.1, 0.5)
    let childOffsets = [
      vec3(0, 0, 0),
      vec3(2, 0, 0),
      vec3(0, 3, 0)
    ]
    for c in AxisAngleCases:
      let settings = newMutableCompoundShapeSettings()
      compoundAddShape(settings, childOffsets[0], quat(0, 0, 0, 1), root)
      compoundAddShape(settings, childOffsets[1], caseQuat(c), wing)
      compoundAddShape(settings, childOffsets[2], caseQuat(c), nose)
      let shape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      checkClose(shape.getCompoundSubShapePosition(0), childOffsets[0])
      checkClose(shape.getCompoundSubShapePosition(1), childOffsets[1])
      checkClose(shape.getCompoundSubShapePosition(2), childOffsets[2])
    physics.destroy()

  test "multiple compound bodies can be spawned and queried":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let box = newBoxShape(vec3(1, 1, 1))
    let sphere = newSphereShape(0.5)
    for i, c in TransformCases:
      let settings = newMutableCompoundShapeSettings()
      compoundAddShape(settings, vec3(0, 0, 0), quat(0, 0, 0, 1), box)
      compoundAddShape(settings, vec3(0, 2, 0), caseQuat(c), sphere)
      let shape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      let body = bi.createAndAddBody(
        dynamicSettings(shape, c.position, caseQuat(c)),
        Activate
      )
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "mesh and heightfield creation can be repeated many times":
    for _ in 0 ..< 10:
      let mesh = quadMeshShape()
      let heightfield = smallHeightfieldShape()
      check not mesh.isNil
      check not heightfield.isNil

  test "body interface can service mixed static and dynamic bodies together":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let floor = bi.createAndAddBody(
      newBodyCreationSettings(newBoxShape(vec3(10, 1, 10)), dvec3(0, -5, 0), quat(0, 0, 0, 1), Static, TestLayer),
      DontActivate
    )
    var dynamics: seq[BodyID] = @[]
    for i, c in TransformCases:
      let body = bi.createAndAddBody(
        dynamicSettings(newSphereShape(0.5), c.position + dvec3(0, 20, 0), caseQuat(c)),
        Activate
      )
      dynamics.add body
      if i >= 4:
        break
    physics.update(1.0 / 60.0, 1)
    checkClose(bi.getPosition(floor), dvec3(0, -5, 0))
    bi.removeBody(floor)
    bi.destroyBody(floor)
    for body in dynamics:
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "extended quaternion rotation sweep stays consistent":
    let basisVectors = [
      vec3(1, 0, 0),
      vec3(0, 1, 0),
      vec3(0, 0, 1),
      normalize(vec3(2, 3, 4)),
      normalize(vec3(-4, 1, 2))
    ]
    for c in ExtendedAxisAngleCases:
      let q = caseQuat(c)
      let inv = joltQuatInverseQuat(q)
      for v in basisVectors:
        let rotated = joltQuatRotateVec3Vec(q, v)
        let restored = joltQuatRotateVec3Vec(inv, rotated)
        checkClose(restored, v, 3e-4'f32)

  test "extended quaternion to matrix conversion matches vector rotation":
    let samples = [
      vec3(1, 2, 3),
      vec3(-1, 0.5, 2),
      vec3(0.25, -0.75, 1.5),
      vec3(4, -2, 1)
    ]
    for c in ExtendedAxisAngleCases:
      let q = caseQuat(c)
      let m = joltMat44FromQuatMat(q)
      for v in samples:
        checkClose(joltMat44MultiplyVec3Vec(m, v), joltQuatRotateVec3Vec(q, v), 3e-4'f32)

  test "extended transform sweep preserves exact body positions and rotations":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newCapsuleShape(2, 0.5)
    for c in ExtendedTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "extended transform sweep preserves world point queries":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newCylinderShape(1.5, 0.75)
    for c in ExtendedTransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for point in LocalPointCases:
        let expected = c.position + joltQuatRotateVec3Vec(q, point).toRVec3
        checkClose(bi.getPointInWorld(body, point), expected, 6e-4)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "extended transform sweep works for mesh bodies":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let mesh = quadMeshShape()
    for c in ExtendedTransformCases:
      let body = bi.createAndAddBody(
        newBodyCreationSettings(mesh, c.position, caseQuat(c), Static, TestLayer),
        DontActivate
      )
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "extended transform sweep works for heightfield bodies":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let heightfield = smallHeightfieldShape()
    for c in ExtendedTransformCases:
      let body = bi.createAndAddBody(
        newBodyCreationSettings(heightfield, c.position, caseQuat(c), Static, TestLayer),
        DontActivate
      )
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "mixed shape families survive repeated dynamic spawning on extended transforms":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shapes = [
      newBoxShape(vec3(1, 1, 1)),
      newSphereShape(1),
      newCylinderShape(1.5, 0.5),
      newCapsuleShape(2, 0.5),
      newTaperedCapsuleShape(2, 0.25, 0.75),
      newTaperedCylinderShape(2, 0.5, 1.0)
    ]
    for c in ExtendedTransformCases:
      for shape in shapes:
        let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
        checkClose(bi.getPosition(body), c.position)
        bi.removeBody(body)
        bi.destroyBody(body)
    physics.destroy()

  test "mixed shape families accept repeated position retargeting":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shapes = [
      newBoxShape(vec3(1, 1, 1)),
      newSphereShape(1),
      newCylinderShape(1.5, 0.5),
      newCapsuleShape(2, 0.5)
    ]
    for shape in shapes:
      let body = bi.createAndAddBody(dynamicSettings(shape, dvec3(0, 0, 0), quat(0, 0, 0, 1)), Activate)
      for c in ExtendedTransformCases:
        bi.setPosition(body, c.position)
        bi.setRotation(body, caseQuat(c))
        checkClose(bi.getPosition(body), c.position)
        checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "gravity plus force still yields finite velocities across combinations":
    let forceVectors = [
      vec3(10, 0, 0),
      vec3(0, 20, 0),
      vec3(0, 0, -30),
      vec3(-15, 5, 10)
    ]
    for gravity in GravityCases:
      for force in forceVectors:
        let physics = newPhysicsSystem(128, 128, 128)
        physics.setGravity(gravity)
        let bi = physics.bodyInterface
        let body = bi.createAndAddBody(
          dynamicSettings(newSphereShape(1), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
          Activate
        )
        bi.addForce(body, force)
        physics.update(1.0 / 60.0, 1)
        let vel = bi.getLinearVelocity(body)
        check vel.x == vel.x
        check vel.y == vel.y
        check vel.z == vel.z
        bi.removeBody(body)
        bi.destroyBody(body)
        physics.destroy()

  test "compound shapes with asymmetric tips remain spawnable across extended transforms":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let trunk = newCylinderShape(2, 1)
    let tip = newTaperedCylinderShape(1, 0.25, 1)
    for c in ExtendedTransformCases:
      let settings = newMutableCompoundShapeSettings()
      compoundAddShape(settings, vec3(0, 0, 0), quat(0, 0, 0, 1), trunk)
      compoundAddShape(settings, vec3(0, 3, 0), caseQuat(c), tip)
      let shape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "broad phase rebuilds remain stable with mixed extended transform bodies":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let staticShape = newBoxShape(vec3(2, 2, 2))
    let dynamicShape = newSphereShape(1)
    for wave in 0 ..< 3:
      var bodies: seq[BodyID] = @[]
      for i, c in ExtendedTransformCases:
        let motionType = if (i mod 2) == 0: Static else: Dynamic
        let shape = if (i mod 2) == 0: staticShape else: dynamicShape
        let activation = if motionType == Static: DontActivate else: Activate
        let body = bi.createAndAddBody(
          newBodyCreationSettings(shape, c.position + dvec3(0, wave.float64, 0), caseQuat(c), motionType, TestLayer),
          activation
        )
        bodies.add body
      physics.optimizeBroadPhase()
      physics.update(1.0 / 120.0, 1)
      for body in bodies:
        bi.removeBody(body)
        bi.destroyBody(body)
    physics.destroy()

  test "deep quaternion sweep preserves vector lengths":
    for c in DeepAxisAngleCases:
      let q = caseQuat(c)
      for v in DeepLocalPointCases:
        let rotated = joltQuatRotateVec3Vec(q, v)
        checkClose(length(rotated), length(v), 4e-4'f32)

  test "deep quaternion sweep roundtrips through matrix extraction":
    for c in DeepAxisAngleCases:
      let q = normalize(caseQuat(c))
      let m = joltMat44FromQuatMat(q)
      let q2 = normalize(joltMat44GetQuaternionQuat(m))
      checkClose(q2, q)

  test "deep translation scale combinations stay invertible":
    for translation in TranslationCases:
      for scale in DeepScaleCases:
        let tm = joltMat44TranslationMat(translation.x, translation.y, translation.z)
        let sm = joltMat44ScaleMat(scale.x, scale.y, scale.z)
        let composed = joltMat44MultiplyMat(tm, sm)
        let inverse = joltMat44InverseMat(composed)
        for point in DeepLocalPointCases:
          let world = joltMat44MultiplyVec3Vec(composed, point)
          let restored = joltMat44MultiplyVec3Vec(inverse, world)
          checkClose(restored, point, 6e-4'f32)

  test "deep lookAt cases invert sample points cleanly":
    for c in DeepViewCases:
      let look = joltMat44LookAtMat(c.eye, c.target, c.up)
      let inv = joltMat44InverseMat(look)
      for point in [vec3(0, 0, 0), vec3(1, 2, 3), vec3(-4, 5, -6), vec3(0.25, -0.5, 1.75)]:
        let view = joltMat44MultiplyVec3Vec(look, point)
        let world = joltMat44MultiplyVec3Vec(inv, view)
        checkClose(world, point, 8e-4'f32)

  test "deep projection cases keep key entries finite and nonzero":
    for (fov, aspect, nearPlane, farPlane) in DeepProjectionCases:
      let m = joltMat44PerspectiveMat(fov, aspect, nearPlane, farPlane)
      check joltMat44GetValue(m, 0, 0) > 0
      check joltMat44GetValue(m, 1, 1) > 0
      check joltMat44GetValue(m, 2, 2) == joltMat44GetValue(m, 2, 2)
      check joltMat44GetValue(m, 3, 2) == joltMat44GetValue(m, 3, 2)

  test "deep body transform sweep works for spheres":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    for c in DeepTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "deep body transform sweep works for boxes":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 2, 3))
    for c in DeepTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "deep body point queries stay exact for spheres":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    for c in DeepTransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for point in DeepLocalPointCases:
        let expected = c.position + joltQuatRotateVec3Vec(q, point).toRVec3
        checkClose(bi.getPointInWorld(body, point), expected, 8e-4)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "deep body point queries stay exact for boxes":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 2, 3))
    for c in DeepTransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for point in DeepLocalPointCases:
        let expected = c.position + joltQuatRotateVec3Vec(q, point).toRVec3
        checkClose(bi.getPointInWorld(body, point), expected, 8e-4)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "deep repeated position retargeting remains exact on one sphere":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let body = bi.createAndAddBody(
      dynamicSettings(newSphereShape(1), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
      Activate
    )
    for c in DeepTransformCases:
      bi.setPosition(body, c.position)
      bi.setRotation(body, caseQuat(c))
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "deep repeated velocity retargeting remains exact on one box":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let body = bi.createAndAddBody(
      dynamicSettings(newBoxShape(vec3(1, 1, 1)), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
      Activate
    )
    for i, point in DeepLocalPointCases:
      let linear = point
      let angular = DeepLocalPointCases[(i + 1) mod DeepLocalPointCases.len] * 0.1'f32
      bi.setLinearAndAngularVelocity(body, linear, angular)
      checkClose(bi.getLinearVelocity(body), linear)
      checkClose(bi.getAngularVelocity(body), angular)
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "deep gravity cases remain finite after one update":
    for gravity in [vec3(0, -9.8, 0), vec3(0, 9.8, 0), vec3(3, -4, 5), vec3(-6, 2, -1), vec3(1.5, 0.5, -2.5)]:
      let physics = newPhysicsSystem(128, 128, 128)
      physics.setGravity(gravity)
      let bi = physics.bodyInterface
      let body = bi.createAndAddBody(
        dynamicSettings(newCapsuleShape(2, 0.5), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
        Activate
      )
      physics.update(1.0 / 30.0, 1)
      let velocity = bi.getLinearVelocity(body)
      check velocity.x == velocity.x
      check velocity.y == velocity.y
      check velocity.z == velocity.z
      bi.removeBody(body)
      bi.destroyBody(body)
      physics.destroy()

  test "deep compound shape origins remain stable across many builds":
    let physics = newTestPhysics()
    let base = newBoxShape(vec3(1, 1, 1))
    let arm = newCylinderShape(1, 0.25)
    let head = newSphereShape(0.75)
    let offsets = [vec3(0, 0, 0), vec3(2, 0, 0), vec3(0, 3, 0)]
    for c in DeepAxisAngleCases:
      let settings = newMutableCompoundShapeSettings()
      compoundAddShape(settings, offsets[0], quat(0, 0, 0, 1), base)
      compoundAddShape(settings, offsets[1], caseQuat(c), arm)
      compoundAddShape(settings, offsets[2], caseQuat(c), head)
      let shape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      checkClose(shape.getCompoundSubShapePosition(0), offsets[0])
      checkClose(shape.getCompoundSubShapePosition(1), offsets[1])
      checkClose(shape.getCompoundSubShapePosition(2), offsets[2])
    physics.destroy()

  test "deep mixed world rebuild keeps static body transforms exact":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(2, 2, 2))
    for wave in 0 ..< 4:
      var bodies: seq[(BodyID, RVec3)] = @[]
      for c in DeepTransformCases:
        let pos = c.position + dvec3(wave.float64, 0, 0)
        let body = bi.createAndAddBody(
          newBodyCreationSettings(shape, pos, caseQuat(c), Static, TestLayer),
          DontActivate
        )
        bodies.add (body, pos)
      physics.optimizeBroadPhase()
      for (body, pos) in bodies:
        checkClose(bi.getPosition(body), pos)
        bi.removeBody(body)
        bi.destroyBody(body)
    physics.destroy()

  test "stress quaternion sweep preserves vector roundtrip":
    for c in StressAxisAngleCases:
      let q = caseQuat(c)
      let inv = joltQuatInverseQuat(q)
      for point in StressPointCases:
        let rotated = joltQuatRotateVec3Vec(q, point)
        let restored = joltQuatRotateVec3Vec(inv, rotated)
        checkClose(restored, point, 8e-4'f32)

  test "stress matrix conversion matches quaternion rotation on many points":
    for c in StressAxisAngleCases:
      let q = caseQuat(c)
      let m = joltMat44FromQuatMat(q)
      for point in StressPointCases:
        checkClose(joltMat44MultiplyVec3Vec(m, point), joltQuatRotateVec3Vec(q, point), 8e-4'f32)

  test "stress transform sweep preserves sphere transforms":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    for c in StressTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "stress transform sweep preserves box transforms":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 2, 3))
    for c in StressTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "stress world point queries remain exact for spheres":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newSphereShape(1)
    for c in StressTransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for point in StressPointCases:
        let expected = c.position + joltQuatRotateVec3Vec(q, point).toRVec3
        checkClose(bi.getPointInWorld(body, point), expected, 1e-3)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "stress world point queries remain exact for boxes":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(1, 2, 3))
    for c in StressTransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for point in StressPointCases:
        let expected = c.position + joltQuatRotateVec3Vec(q, point).toRVec3
        checkClose(bi.getPointInWorld(body, point), expected, 1e-3)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "stress gravity cases remain finite for spheres":
    for gravity in StressGravityCases:
      let physics = newPhysicsSystem(128, 128, 128)
      physics.setGravity(gravity)
      let bi = physics.bodyInterface
      let body = bi.createAndAddBody(
        dynamicSettings(newSphereShape(1), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
        Activate
      )
      physics.update(1.0 / 30.0, 1)
      let velocity = bi.getLinearVelocity(body)
      check velocity.x == velocity.x
      check velocity.y == velocity.y
      check velocity.z == velocity.z
      bi.removeBody(body)
      bi.destroyBody(body)
      physics.destroy()

  test "stress gravity plus force cases remain finite for capsules":
    let forceVectors = [
      vec3(15, 0, 0),
      vec3(0, 25, 0),
      vec3(0, 0, -35),
      vec3(-20, 10, 5)
    ]
    for gravity in StressGravityCases:
      for force in forceVectors:
        let physics = newPhysicsSystem(128, 128, 128)
        physics.setGravity(gravity)
        let bi = physics.bodyInterface
        let body = bi.createAndAddBody(
          dynamicSettings(newCapsuleShape(2, 0.5), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
          Activate
        )
        bi.addForce(body, force)
        physics.update(1.0 / 60.0, 1)
        let velocity = bi.getLinearVelocity(body)
        check velocity.x == velocity.x
        check velocity.y == velocity.y
        check velocity.z == velocity.z
        bi.removeBody(body)
        bi.destroyBody(body)
        physics.destroy()

  test "stress repeated retargeting remains exact on one capsule":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let body = bi.createAndAddBody(
      dynamicSettings(newCapsuleShape(2, 0.5), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
      Activate
    )
    for c in StressTransformCases:
      bi.setPosition(body, c.position)
      bi.setRotation(body, caseQuat(c))
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "stress repeated velocity writes remain exact on one sphere":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let body = bi.createAndAddBody(
      dynamicSettings(newSphereShape(1), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
      Activate
    )
    for i, point in StressPointCases:
      let linear = point * 0.5'f32
      let angular = StressPointCases[(i + 1) mod StressPointCases.len] * 0.05'f32
      bi.setLinearAndAngularVelocity(body, linear, angular)
      checkClose(bi.getLinearVelocity(body), linear)
      checkClose(bi.getAngularVelocity(body), angular)
    bi.removeBody(body)
    bi.destroyBody(body)
    physics.destroy()

  test "stress compound builds preserve origin queries":
    let physics = newTestPhysics()
    let core = newBoxShape(vec3(1, 1, 1))
    let fin = newCylinderShape(1, 0.2)
    let cap = newSphereShape(0.5)
    let offsets = [vec3(0, 0, 0), vec3(3, 0, 0), vec3(0, 4, 0)]
    for c in StressAxisAngleCases:
      let settings = newMutableCompoundShapeSettings()
      compoundAddShape(settings, offsets[0], quat(0, 0, 0, 1), core)
      compoundAddShape(settings, offsets[1], caseQuat(c), fin)
      compoundAddShape(settings, offsets[2], caseQuat(c), cap)
      let shape = compoundCreateShape(settings)
      destroyMutableCompoundShapeSettings(settings)
      checkClose(shape.getCompoundSubShapePosition(0), offsets[0])
      checkClose(shape.getCompoundSubShapePosition(1), offsets[1])
      checkClose(shape.getCompoundSubShapePosition(2), offsets[2])
    physics.destroy()

  test "stress broad phase rebuild keeps static stress transforms exact":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(2, 2, 2))
    for wave in 0 ..< 3:
      var bodies: seq[(BodyID, RVec3)] = @[]
      for c in StressTransformCases:
        let pos = c.position + dvec3(0, wave.float64, 0)
        let body = bi.createAndAddBody(
          newBodyCreationSettings(shape, pos, caseQuat(c), Static, TestLayer),
          DontActivate
        )
        bodies.add (body, pos)
      physics.optimizeBroadPhase()
      for (body, pos) in bodies:
        checkClose(bi.getPosition(body), pos)
        bi.removeBody(body)
        bi.destroyBody(body)
    physics.destroy()

  test "final transform sweep preserves capsule transforms":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newCapsuleShape(2, 0.5)
    for c in FinalTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "final world point sweep remains exact for capsules":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newCapsuleShape(2, 0.5)
    for c in FinalTransformCases:
      let q = caseQuat(c)
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, q), Activate)
      for point in FinalPointCases:
        let expected = c.position + joltQuatRotateVec3Vec(q, point).toRVec3
        checkClose(bi.getPointInWorld(body, point), expected, 1e-3)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "final transform sweep preserves tapered cylinder transforms":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newTaperedCylinderShape(2, 0.5, 1.0)
    for c in FinalTransformCases:
      let body = bi.createAndAddBody(dynamicSettings(shape, c.position, caseQuat(c)), Activate)
      checkClose(bi.getPosition(body), c.position)
      checkClose(bi.getRotation(body), caseQuat(c))
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()

  test "final matrix inversion sweep restores sample points":
    for c in FinalTransformCases:
      let transform = joltMat44MultiplyMat(
        joltMat44TranslationMat(c.position.x.float32, c.position.y.float32, c.position.z.float32),
        joltMat44FromQuatMat(caseQuat(c))
      )
      let inverse = joltMat44InverseMat(transform)
      for point in FinalPointCases:
        let world = joltMat44MultiplyVec3Vec(transform, point)
        let restored = joltMat44MultiplyVec3Vec(inverse, world)
        checkClose(restored, point, 1e-3'f32)

  test "final gravity sweep keeps dynamic bodies finite":
    let gravities = [
      vec3(8, -4, 2),
      vec3(-8, 4, -2),
      vec3(5, 6, -7),
      vec3(-5, -6, 7)
    ]
    for gravity in gravities:
      let physics = newPhysicsSystem(128, 128, 128)
      physics.setGravity(gravity)
      let bi = physics.bodyInterface
      let body = bi.createAndAddBody(
        dynamicSettings(newCylinderShape(2, 0.5), dvec3(0, 0, 0), quat(0, 0, 0, 1)),
        Activate
      )
      physics.update(1.0 / 30.0, 1)
      let velocity = bi.getLinearVelocity(body)
      check velocity.x == velocity.x
      check velocity.y == velocity.y
      check velocity.z == velocity.z
      bi.removeBody(body)
      bi.destroyBody(body)
      physics.destroy()

  test "final broad phase sweep keeps mixed static bodies exact":
    let physics = newTestPhysics()
    let bi = physics.bodyInterface
    let shape = newBoxShape(vec3(3, 3, 3))
    var bodies: seq[(BodyID, RVec3)] = @[]
    for c in FinalTransformCases:
      let body = bi.createAndAddBody(
        newBodyCreationSettings(shape, c.position, caseQuat(c), Static, TestLayer),
        DontActivate
      )
      bodies.add (body, c.position)
    physics.optimizeBroadPhase()
    physics.update(1.0 / 240.0, 1)
    for (body, pos) in bodies:
      checkClose(bi.getPosition(body), pos)
      bi.removeBody(body)
      bi.destroyBody(body)
    physics.destroy()
