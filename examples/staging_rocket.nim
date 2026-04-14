import
  std/[os, math, random, strformat, strutils],
  opengl, windy, chroma, silky, vmath,
  gltf/[common, models],
  shared/[mesh_primitives, shaders],
  ../src/jolty

randomize()

template shapeIsNil(s: Shape): bool = cast[pointer](s) == nil
template bodyIsNil(b: BodyID): bool = cast[pointer](b) == nil

type
  OrbitalObject = object
    name: string
    node: Node
    body: BodyID
    mass: float32
    resetOffset: Vec3
    resetVelocity: Vec3

proc rotateVec(q: Quat, v: Vec3): Vec3 =
  let qv = vec3(q.x, q.y, q.z)
  let t = 2.0f * qv.cross(v)
  result = v + q.w * t + qv.cross(t)

const
  PlanetRadius = 10000.0f
  RocketHalfHeight = 20.0f
  RocketRadius = 5.0f
  RocketNoseHalfHeight = 8.0f
  RocketNoseTipRadius = 0.5f
  RocketBodyMass = 150.0f
  RocketNoseMass = 50.0f
  RocketMass = RocketBodyMass + RocketNoseMass
  GravityPull = 200.0f
  GravitySurfaceAccel = GravityPull / RocketMass
  MainThrust = 2000.0f
  SideThrust = 600.0f
  OrbitalTargetRadius = 8.0f
  OrbitalTargetMass = 80.0f
  OrbitalTargetAltitude = 600.0f
  StandHalfExtents = vec3(6.0f, 4.0f, 6.0f)
  StandCenterOffset = 10.0f
  FarClip = 60000.0f
  ThemeDir = "examples/data"
  ThemeFontPath = ThemeDir / "IBMPlexSans-Regular.ttf"
  UiAtlasPath = "tmp/atlas.png"
  ThemePrefix = ThemeDir.replace("\\", "/") & "/"

var window = newWindow(
  "Jolt Staging Rocket",
  ivec2(1200, 900),
  msaa=msaa8x
)
makeContextCurrent(window)
loadExtensions()

var
  sk: Silky
  showControlWindow = true
  shader: GLuint
  orbitShader: GLuint
  orbitVao: GLuint
  orbitVbo: GLuint
  orbitPoints: seq[Vec3]
  showOrbitPreview = true
  orbitPreviewSteps = 720
  orbitPreviewStepScale = 20.0f
  rootNode: Node
  combinedRocketNode: Node
  planetNode: Node
  rocketNode: Node
  upperStageNode: Node
  lowerStageNode: Node
  standNode: Node
  physics: PhysicsSystem
  bi: BodyInterface
  planetBody: BodyID
  rocketBody: BodyID
  lowerStageBody: BodyID
  standBody: BodyID
  orbitalObjects: seq[OrbitalObject]
  staged = false
  loaded = false
  originOffset = dvec3(0.0, 0.0, 0.0)
  lowerStageVisualOffset = vec3(0, 0, 0)
  upperStageVisualOffset = vec3(0, 0, 0)
  combinedRocketComLocal = vec3(0, 0, 0)
  lowerStageOriginOffset = vec3(0, 0, 0)
  upperStageOriginOffset = vec3(0, 0, 0)
  lowerStageComOffset = vec3(0, 0, 0)
  upperStageComOffset = vec3(0, 0, 0)
  camRot = mat4()
  camCenter = vec3(0, 0, 0)
  camDistance = 250.0f
  mainThrottle = 0.0f
  steeringForce = SideThrust
  proj = perspective(45f, window.size.x.float32 / window.size.y.float32, 0.1f, FarClip)

const OrbitVertShader = """
#version 410
layout(location = 0) in vec3 vertexPosition;

uniform mat4 model;
uniform mat4 view;
uniform mat4 proj;

void main() {
  vec4 viewPos = view * model * vec4(vertexPosition, 1.0);
  gl_Position = proj * viewPos;
}
"""

const OrbitFragShader = """
#version 410
uniform vec4 tint;

layout(location = 0) out vec4 fragColor;

void main() {
  fragColor = tint;
}
"""

proc initUi() =
  discard existsOrCreateDir("tmp")
  let builder = newAtlasBuilder(1024, 4)
  builder.addDir(ThemeDir, ThemePrefix)
  builder.addFont(ThemeFontPath, "H1", 32.0)
  builder.addFont(ThemeFontPath, "Default", 18.0)
  builder.write(UiAtlasPath)

  sk = newSilky(window, UiAtlasPath)

proc compileShaderSources(vertShaderSrc, fragShaderSrc: string): GLuint =
  var vertShader, fragShader: GLuint

  block shaders:
    var vertShaderArray = allocCStringArray([vertShaderSrc])
    var fragShaderArray = allocCStringArray([fragShaderSrc])

    defer:
      dealloc(vertShaderArray)
      dealloc(fragShaderArray)

    var isCompiled: GLint

    vertShader = glCreateShader(GL_VERTEX_SHADER)
    glShaderSource(vertShader, 1, vertShaderArray, nil)
    glCompileShader(vertShader)
    glGetShaderiv(vertShader, GL_COMPILE_STATUS, isCompiled.addr)
    if isCompiled == 0:
      raise newException(ValueError, "Orbit vertex shader compilation failed")

    fragShader = glCreateShader(GL_FRAGMENT_SHADER)
    glShaderSource(fragShader, 1, fragShaderArray, nil)
    glCompileShader(fragShader)
    glGetShaderiv(fragShader, GL_COMPILE_STATUS, isCompiled.addr)
    if isCompiled == 0:
      raise newException(ValueError, "Orbit fragment shader compilation failed")

  result = glCreateProgram()
  glAttachShader(result, vertShader)
  glAttachShader(result, fragShader)
  glLinkProgram(result)

  var isLinked: GLint
  glGetProgramiv(result, GL_LINK_STATUS, isLinked.addr)
  if isLinked == 0:
    raise newException(ValueError, "Orbit shader linking failed")

proc initOrbitPreview() =
  orbitShader = compileShaderSources(OrbitVertShader, OrbitFragShader)
  glGenVertexArrays(1, orbitVao.addr)
  glGenBuffers(1, orbitVbo.addr)

proc syncVisuals()

proc planetCenter(): RVec3 =
  if bodyIsNil(planetBody):
    dvec3(0.0, 0.0, 0.0)
  else:
    bi.getPosition(planetBody)

proc gravityForceAt(pos: RVec3, mass: float32): Vec3 =
  let rel = pos - planetCenter()
  let radiusSq = rel.x * rel.x + rel.y * rel.y + rel.z * rel.z
  if radiusSq < 1e-9:
    return vec3(0, 0, 0)

  let surfaceForce = GravitySurfaceAccel.float64 * mass.float64
  let radius = sqrt(radiusSq)
  let forceScale = -surfaceForce * (PlanetRadius.float64 * PlanetRadius.float64) / (radiusSq * radius)
  let scaled = rel * forceScale
  result = vec3(scaled.x.float32, scaled.y.float32, scaled.z.float32)

proc gravityAccelerationAt(pos: RVec3): RVec3 =
  let rel = pos - planetCenter()
  let radiusSq = rel.x * rel.x + rel.y * rel.y + rel.z * rel.z
  if radiusSq < 1e-9:
    return dvec3(0.0, 0.0, 0.0)

  let surfaceAccel = GravitySurfaceAccel.float64
  let radius = sqrt(radiusSq)
  let accelScale = -surfaceAccel * (PlanetRadius.float64 * PlanetRadius.float64) / (radiusSq * radius)
  result = rel * accelScale

proc circularOrbitSpeed(radius: float64): float32 =
  let mu = GravitySurfaceAccel.float64 * PlanetRadius.float64 * PlanetRadius.float64
  sqrt(mu / radius).float32

proc updateOrbitPreview() =
  orbitPoints.setLen(0)
  if not showOrbitPreview or bodyIsNil(rocketBody):
    return

  let dt = (1.0 / 60.0).float64 * orbitPreviewStepScale.float64
  var pos = bi.getPosition(rocketBody)
  var vel = bi.getLinearVelocity(rocketBody).toRVec3

  orbitPoints.add(vec3(pos.x.float32, pos.y.float32, pos.z.float32))
  for _ in 0 ..< orbitPreviewSteps:
    let rel = pos - planetCenter()
    let radiusSq = rel.x * rel.x + rel.y * rel.y + rel.z * rel.z
    if radiusSq < 1e-9:
      break

    let radius = sqrt(radiusSq)
    if radius <= PlanetRadius.float64:
      let surfacePos = planetCenter() + rel * (PlanetRadius.float64 / radius)
      orbitPoints.add(vec3(surfacePos.x.float32, surfacePos.y.float32, surfacePos.z.float32))
      break

    let accel = gravityAccelerationAt(pos)
    vel += accel * dt
    let nextPos = pos + vel * dt
    let nextRel = nextPos - planetCenter()
    let nextRadiusSq = nextRel.x * nextRel.x + nextRel.y * nextRel.y + nextRel.z * nextRel.z

    if nextRadiusSq <= PlanetRadius.float64 * PlanetRadius.float64:
      let nextRadius = sqrt(max(nextRadiusSq, 1e-9))
      let surfacePos = planetCenter() + nextRel * (PlanetRadius.float64 / nextRadius)
      orbitPoints.add(vec3(surfacePos.x.float32, surfacePos.y.float32, surfacePos.z.float32))
      break

    pos = nextPos
    orbitPoints.add(vec3(pos.x.float32, pos.y.float32, pos.z.float32))

  glBindVertexArray(orbitVao)
  glBindBuffer(GL_ARRAY_BUFFER, orbitVbo)
  if orbitPoints.len > 0:
    glBufferData(
      GL_ARRAY_BUFFER,
      (orbitPoints.len * sizeof(Vec3)).GLsizeiptr,
      cast[pointer](unsafeAddr orbitPoints[0]),
      GL_DYNAMIC_DRAW
    )
  glEnableVertexAttribArray(0)
  glVertexAttribPointer(0, 3, cGL_FLOAT, false, sizeof(Vec3).GLsizei, nil)
  glBindVertexArray(0)

proc drawOrbitPreview(view, proj: Mat4) =
  if orbitPoints.len < 2:
    return

  glUseProgram(orbitShader)
  let model = mat4()
  glUniformMatrix4fv(glGetUniformLocation(orbitShader, "model"), 1, false, cast[ptr float32](model.addr))
  glUniformMatrix4fv(glGetUniformLocation(orbitShader, "view"), 1, false, cast[ptr float32](view.addr))
  glUniformMatrix4fv(glGetUniformLocation(orbitShader, "proj"), 1, false, cast[ptr float32](proj.addr))
  glUniform4f(glGetUniformLocation(orbitShader, "tint"), 1.0, 0.8, 0.2, 1.0)

  glBindVertexArray(orbitVao)
  glDisable(GL_CULL_FACE)
  glDrawArrays(GL_LINE_STRIP, 0, orbitPoints.len.GLsizei)
  glBindVertexArray(0)

proc createCubeSphereNode(radius: float32, segments: int = 48): Node =
  ## Builds a cube-sphere (project cube faces to sphere) with given segments per face edge.
  var node = newMeshNode("CubeSphere")
  node.name = "CubeSphere"
  let step = 1.0f / segments.float32
  let noiseAmp = radius * 0.01f # about 1% of radius

  proc noiseHash(p: Vec3): float32 =
    let h = sin(p.x * 12.9898f + p.y * 78.233f + p.z * 37.719f) * 43758.5453f
    let frac = h - floor(h)
    frac * 2.0f - 1.0f

  proc addFace(face: int) =
    ## face: 0=+X,1=-X,2=+Y,3=-Y,4=+Z,5=-Z
    let start = node.points.len.uint32
    for j in 0 .. segments:
      for i in 0 .. segments:
        let u = (i.float32 * step) * 2.0f - 1.0f
        let v = (j.float32 * step) * 2.0f - 1.0f
        var p =
          case face:
          of 0: vec3(1, v, -u)
          of 1: vec3(-1, v, u)
          of 2: vec3(u, 1, -v)
          of 3: vec3(u, -1, v)
          of 4: vec3(u, v, 1)
          else: vec3(-u, v, -1)
        var n = p.normalize()
        let nval = noiseHash(n) * noiseAmp
        p = n * (radius + nval)
        n = p.normalize()
        node.points.add(p)
        node.normals.add(n)
        let shade = clamp(0.4f + n.y * 0.6f, 0.0f, 1.0f)
        node.colors.add(rgbx(uint8(40 + 120 * shade), uint8(120 + 100 * shade), uint8(80 + 40 * shade), 255))

    for j in 0 ..< segments:
      for i in 0 ..< segments:
        let idx = start + j.uint32 * (segments.uint32 + 1) + i.uint32
        let a = idx
        let b = idx + 1
        let c = idx + segments.uint32 + 1
        let d = c + 1
        node.indices32.add([a, b, c])
        node.indices32.add([b, d, c])

  for face in 0 .. 5:
    addFace(face)

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  node

proc createBoxNode(halfExtents: Vec3, tint: ColorRGBX): Node =
  var node = newMeshNode("Box")
  node.name = "Box"
  let hx = halfExtents.x
  let hy = halfExtents.y
  let hz = halfExtents.z
  node.points = @[
    vec3(-hx, -hy,  hz), vec3( hx, -hy,  hz), vec3( hx,  hy,  hz), vec3(-hx,  hy,  hz),
    vec3(-hx, -hy, -hz), vec3( hx, -hy, -hz), vec3( hx,  hy, -hz), vec3(-hx,  hy, -hz)
  ]
  node.normals = @[
    vec3(0, 0, 1), vec3(0, 0, 1), vec3(0, 0, 1), vec3(0, 0, 1),
    vec3(0, 0, -1), vec3(0, 0, -1), vec3(0, 0, -1), vec3(0, 0, -1)
  ]
  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len: node.colors[i] = tint
  node.indices16 = @[
    0'u16, 1, 2, 0, 2, 3,
    4, 6, 5, 4, 7, 6,
    4, 5, 1, 4, 1, 0,
    3, 2, 6, 3, 6, 7,
    4, 0, 3, 4, 3, 7,
    1, 5, 6, 1, 6, 2
  ]
  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  node


proc createTaperedCylinderNode(topRadius, bottomRadius, halfHeight: float32, segments: int = 24): Node =
  let node = newMeshNode("TaperedCylinder")
  node.name = "Cylinder"

  # Generate side (bottom to top)
  for i in 0 .. segments:
    let t = i.float32 / segments.float32
    let theta = 2.0f * PI * t
    let ct = cos(theta)
    let st = sin(theta)
    let rb = bottomRadius
    let rt = topRadius
    let slope = (rt - rb) / (2 * halfHeight)
    let nx = ct
    let nz = st
    let ny = slope
    let nrm = vec3(nx, ny, nz).normalize()
    node.points.add(vec3(rt * ct, -halfHeight, rt * st))
    node.points.add(vec3(rb * ct,  halfHeight, rb * st))
    node.normals.add(nrm)
    node.normals.add(nrm)
    node.uvs.add(vec2(t, 0))
    node.uvs.add(vec2(t, 1))

  # side indices
  for i in 0 ..< segments:
    let base = (i * 2).uint16
    let next = ((i + 1) * 2).uint16
    node.indices16.add([base, base + 1, next])
    node.indices16.add([next, base + 1, next + 1])

  # bottom cap
  let topCenterIdx = node.points.len.uint16
  node.points.add(vec3(0, halfHeight, 0))
  node.normals.add(vec3(0, 1, 0))
  node.uvs.add(vec2(0.5, 0.5))

  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    let x = bottomRadius * cos(theta)
    let z = bottomRadius * sin(theta)
    node.points.add(vec3(x, halfHeight, z))
    node.normals.add(vec3(0, 1, 0))
    node.uvs.add(vec2(0.5 + x / (2 * bottomRadius), 0.5 + z / (2 * bottomRadius)))

  for i in 0 ..< segments:
    let a = topCenterIdx
    let b = (topCenterIdx + 1 + i.uint16).uint16
    let c = (topCenterIdx + 1 + ((i + 1).uint16 mod segments.uint16)).uint16
    node.indices16.add([a, c, b])

  # top cap
  let bottomCenterIdx = node.points.len.uint16
  node.points.add(vec3(0, -halfHeight, 0))
  node.normals.add(vec3(0, -1, 0))
  node.uvs.add(vec2(0.5, 0.5))

  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    let x = topRadius * cos(theta)
    let z = topRadius * sin(theta)
    node.points.add(vec3(x, -halfHeight, z))
    node.normals.add(vec3(0, -1, 0))
    node.uvs.add(vec2(0.5 + x / (2 * topRadius), 0.5 + z / (2 * topRadius)))

  for i in 0 ..< segments:
    let a = bottomCenterIdx
    let b = (bottomCenterIdx + 1 + ((i + 1).uint16 mod segments.uint16)).uint16
    let c = (bottomCenterIdx + 1 + i.uint16).uint16
    node.indices16.add([a, c, b])

  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len: node.colors[i] = rgbx(100, 200, 255, 255)

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  return node

proc createCylinderNode(radius, halfHeight: float32, segments: int = 24): Node =
  createTaperedCylinderNode(radius, radius, halfHeight, segments)

proc createOrbitalTargetNode(radius: float32): Node =
  let node = createCubeSphereNode(radius, 10)
  node.name = "OrbitalTarget"
  for i in 0 ..< node.colors.len:
    node.colors[i] = rgbx(255, 210, 90, 255)
  node

proc createRocketNode(): Node =
  let rocket = Node()
  rocket.name = "Rocket"
  rocket.visible = true
  rocket.pos = vec3(0, 0, 0)
  rocket.rot = quat(0, 0, 0, 1)
  rocket.scale = vec3(1, 1, 1)

  let body = createCylinderNode(RocketRadius, RocketHalfHeight)
  body.name = "RocketBody"
  for i in 0 ..< body.colors.len:
    body.colors[i] = rgbx(210, 210, 220, 255)

  # The visual tapered cylinder helper treats `bottomRadius` as the +Y end,
  # so swap the radii here to put the narrow tip at the top of the rocket.
  let nose = createTaperedCylinderNode(RocketRadius, RocketNoseTipRadius, RocketNoseHalfHeight)
  nose.name = "RocketNose"
  nose.pos = vec3(0, RocketHalfHeight + RocketNoseHalfHeight, 0)
  for i in 0 ..< nose.colors.len:
    nose.colors[i] = rgbx(230, 120, 90, 255)

  rocket.nodes.add(body)
  rocket.nodes.add(nose)
  rocket

proc createUpperStageNode(): Node =
  let wrapper = Node()
  wrapper.name = "UpperStage"
  wrapper.visible = true
  wrapper.pos = vec3(0, 0, 0)
  wrapper.rot = quat(0, 0, 0, 1)
  wrapper.scale = vec3(1, 1, 1)

  let mesh = createTaperedCylinderNode(RocketRadius, RocketNoseTipRadius, RocketNoseHalfHeight)
  mesh.name = "UpperStageMesh"
  wrapper.nodes.add(mesh)
  wrapper

proc createLowerStageNode(): Node =
  let wrapper = Node()
  wrapper.name = "LowerStage"
  wrapper.visible = true
  wrapper.pos = vec3(0, 0, 0)
  wrapper.rot = quat(0, 0, 0, 1)
  wrapper.scale = vec3(1, 1, 1)

  let mesh = createCylinderNode(RocketRadius, RocketHalfHeight)
  mesh.name = "LowerStageMesh"
  for i in 0 ..< mesh.colors.len:
    mesh.colors[i] = rgbx(210, 210, 220, 255)
  wrapper.nodes.add(mesh)
  wrapper

proc bodyPositionWithLocalOffset(basePos: RVec3, rot: Quat, localOffset: Vec3): RVec3 =
  basePos + rotateVec(rot, localOffset).toRVec3

proc bodyVelocityWithLocalOffset(baseVelocity, angularVelocity: Vec3, rot: Quat, localOffset: Vec3): Vec3 =
  let offsetWorld = rotateVec(rot, localOffset)
  baseVelocity + angularVelocity.cross(offsetWorld)

proc createPlanet() =
  planetNode = createCubeSphereNode(PlanetRadius, 48)
  rootNode.nodes.add(planetNode)

  let shape = newMeshShape(
    cast[ptr float32](addr planetNode.points[0].x),
    planetNode.points.len,
    addr planetNode.indices32[0],
    planetNode.indices32.len
  )
  if shapeIsNil(shape): return

  let settings = newBodyCreationSettings(
    shape,
    vec3(0, 0, 0),
    quat(0, 0, 0, 1),
    Static,
    AllLayers
  )
  planetBody = bi.createAndAddBody(settings, DontActivate)

  # Stand (static box) slightly above the surface.
  let standHalf = StandHalfExtents
  standNode = createBoxNode(standHalf, rgbx(140, 140, 160, 255))
  standNode.pos = vec3(0, PlanetRadius + StandCenterOffset, 0)
  rootNode.nodes.add(standNode)

  let standShape = newBoxShape(standHalf)
  let standSettings = newBodyCreationSettings(
    standShape,
    standNode.pos,
    quat(0, 0, 0, 1),
    Static,
    AllLayers
  )
  standSettings.friction = 0.0
  standSettings.restitution = 0.0
  standBody = bi.createAndAddBody(standSettings, DontActivate)

proc addOrbitalObject(name: string, radius, mass, altitude: float32, tint: ColorRGBX) =
  let node = createOrbitalTargetNode(radius)
  node.name = name
  for i in 0 ..< node.colors.len:
    node.colors[i] = tint
  rootNode.nodes.add(node)

  let shape = newSphereShape(radius)
  if shapeIsNil(shape):
    return

  let orbitRadius = PlanetRadius + altitude
  let resetOffset = vec3(0, orbitRadius, 0)
  let center = planetCenter()
  let startPos = vec3(center.x.float32, center.y.float32, center.z.float32) + resetOffset
  let startVelocity = vec3(circularOrbitSpeed(orbitRadius.float64), 0, 0)

  let settings = newBodyCreationSettings(
    shape,
    startPos,
    quat(0, 0, 0, 1),
    Dynamic,
    AllLayers
  )
  settings.mass = mass
  settings.friction = 0.2
  settings.restitution = 0.0
  settings.linearDamping = 0.0
  settings.angularDamping = 0.0

  let body = bi.createAndAddBody(settings, Activate)
  if bodyIsNil(body):
    return
  bi.setLinearAndAngularVelocity(body, startVelocity, vec3(0, 0, 0))
  orbitalObjects.add(OrbitalObject(
    name: name,
    node: node,
    body: body,
    mass: mass,
    resetOffset: resetOffset,
    resetVelocity: startVelocity
  ))

proc createOrbitalObjects() =
  orbitalObjects.setLen(0)
  addOrbitalObject(
    "OrbitalTarget",
    OrbitalTargetRadius,
    OrbitalTargetMass,
    OrbitalTargetAltitude,
    rgbx(255, 210, 90, 255)
  )

proc resetOrbitalObjects() =
  let planetPos = planetCenter()
  for orbitalObject in orbitalObjects:
    if bodyIsNil(orbitalObject.body):
      continue
    bi.setPosition(orbitalObject.body, planetPos + orbitalObject.resetOffset.toRVec3, Activate)
    bi.setRotation(orbitalObject.body, quat(0, 0, 0, 1), Activate)
    bi.setLinearAndAngularVelocity(orbitalObject.body, orbitalObject.resetVelocity, vec3(0, 0, 0))

proc createRocket() =
  if combinedRocketNode == nil:
    combinedRocketNode = createRocketNode()
    rootNode.nodes.add(combinedRocketNode)
  rocketNode = combinedRocketNode
  # Place on stand top.
  let standTop = PlanetRadius + StandCenterOffset + StandHalfExtents.y
  rocketNode.pos = vec3(0, standTop + RocketHalfHeight, 0)
  rocketNode.visible = true

  let compoundSettings = newMutableCompoundShapeSettings()
  if compoundSettings == nil: return

  let bodyShape = newCylinderShape(RocketHalfHeight, RocketRadius)
  let noseShape = newTaperedCylinderShape(RocketNoseHalfHeight, RocketNoseTipRadius, RocketRadius)
  if shapeIsNil(bodyShape) or shapeIsNil(noseShape):
    destroyMutableCompoundShapeSettings(compoundSettings)
    return

  let noseLocalPos = vec3(0, RocketHalfHeight + RocketNoseHalfHeight, 0)

  compoundAddShape(compoundSettings, vec3(0, 0, 0), quat(0, 0, 0, 1), bodyShape)
  compoundAddShape(
    compoundSettings,
    noseLocalPos,
    quat(0, 0, 0, 1),
    noseShape
  )

  let shape = compoundCreateShape(compoundSettings)
  destroyMutableCompoundShapeSettings(compoundSettings)
  if shapeIsNil(shape): return

  combinedRocketComLocal = shape.getShapeCenterOfMass()
  let lowerSubShapeOrigin = shape.getCompoundSubShapePosition(0)
  let upperSubShapeOrigin = shape.getCompoundSubShapePosition(1)
  lowerStageOriginOffset = lowerSubShapeOrigin
  upperStageOriginOffset = upperSubShapeOrigin
  lowerStageComOffset = shape.getCompoundSubShapePositionCOM(0)
  upperStageComOffset = shape.getCompoundSubShapePositionCOM(1)
  lowerStageVisualOffset = vec3(0, 0, 0)
  upperStageVisualOffset = vec3(0, 0, 0)
  if combinedRocketNode != nil and combinedRocketNode.nodes.len >= 2:
    combinedRocketNode.nodes[0].pos = lowerSubShapeOrigin
    combinedRocketNode.nodes[1].pos = upperSubShapeOrigin

  let settings = newBodyCreationSettings(
    shape,
    rocketNode.pos,
    quat(0, 0, 0, 1),
    Dynamic,
    AllLayers
  )
  settings.friction = 0.6
  settings.restitution = 0.0
  settings.mass = RocketMass
  settings.linearDamping = 0.0
  settings.angularDamping = 0.0
  settings.friction = 1.0
  settings.restitution = 0.0
  rocketBody = bi.createAndAddBody(settings, Activate)

proc resetRocket() =
  if staged:
    if not bodyIsNil(rocketBody):
      bi.removeBody(rocketBody)
      bi.destroyBody(rocketBody)
    if not bodyIsNil(lowerStageBody):
      bi.removeBody(lowerStageBody)
      bi.destroyBody(lowerStageBody)
    lowerStageBody = nil
    staged = false
    if upperStageNode != nil:
      upperStageNode.visible = false
    if lowerStageNode != nil:
      lowerStageNode.visible = false
    if combinedRocketNode != nil:
      combinedRocketNode.visible = true
      rocketNode = combinedRocketNode
    createRocket()
    resetOrbitalObjects()
    physics.optimizeBroadPhase()
    syncVisuals()
    updateOrbitPreview()
    return

  if bodyIsNil(rocketBody):
    resetOrbitalObjects()
    return

  let standPos =
    if bodyIsNil(standBody):
      dvec3(0.0, (PlanetRadius + StandCenterOffset).float64, 0.0)
    else:
      bi.getPosition(standBody)
  let resetPos = standPos + dvec3(0.0, (StandHalfExtents.y + RocketHalfHeight).float64, 0.0)
  bi.setPosition(rocketBody, resetPos, Activate)
  bi.setRotation(rocketBody, quat(0, 0, 0, 1), Activate)
  bi.setLinearAndAngularVelocity(rocketBody, vec3(0, 0, 0), vec3(0, 0, 0))
  resetOrbitalObjects()

proc stageRocket() =
  if bodyIsNil(rocketBody) or staged:
    return

  let combinedPos = bi.getPosition(rocketBody)
  let combinedRot = bi.getRotation(rocketBody)
  let combinedLinearVelocity = bi.getLinearVelocity(rocketBody)
  let combinedAngularVelocity = bi.getAngularVelocity(rocketBody)

  bi.removeBody(rocketBody)
  bi.destroyBody(rocketBody)
  combinedRocketNode.visible = false

  let lowerShape = newCylinderShape(RocketHalfHeight, RocketRadius)
  let upperShape = newTaperedCylinderShape(RocketNoseHalfHeight, RocketNoseTipRadius, RocketRadius)
  if shapeIsNil(lowerShape) or shapeIsNil(upperShape):
    return

  # Jolt reports two different offsets for child shapes:
  # use the subshape origin for spawned body positions, but use the subshape COM
  # offset for the w x r velocity term. Using COM for both looks plausible, but is wrong.
  let lowerPos = bodyPositionWithLocalOffset(combinedPos, combinedRot, lowerStageOriginOffset)
  let upperPos = bodyPositionWithLocalOffset(combinedPos, combinedRot, upperStageOriginOffset)
  let lowerVel = bodyVelocityWithLocalOffset(combinedLinearVelocity, combinedAngularVelocity, combinedRot, lowerStageComOffset)
  let upperVel = bodyVelocityWithLocalOffset(combinedLinearVelocity, combinedAngularVelocity, combinedRot, upperStageComOffset)

  let lowerSettings = newBodyCreationSettings(lowerShape, lowerPos, combinedRot, Dynamic, AllLayers)
  lowerSettings.mass = RocketBodyMass
  lowerSettings.friction = 1.0
  lowerSettings.restitution = 0.0
  lowerSettings.linearDamping = 0.0
  lowerSettings.angularDamping = 0.0
  lowerStageBody = bi.createAndAddBody(lowerSettings, Activate)
  bi.setLinearAndAngularVelocity(lowerStageBody, lowerVel, combinedAngularVelocity)

  let upperSettings = newBodyCreationSettings(upperShape, upperPos, combinedRot, Dynamic, AllLayers)
  upperSettings.mass = RocketNoseMass
  upperSettings.friction = 1.0
  upperSettings.restitution = 0.0
  upperSettings.linearDamping = 0.0
  upperSettings.angularDamping = 0.0
  rocketBody = bi.createAndAddBody(upperSettings, Activate)
  bi.setLinearAndAngularVelocity(rocketBody, upperVel, combinedAngularVelocity)

  if upperStageNode == nil:
    upperStageNode = createUpperStageNode()
    rootNode.nodes.add(upperStageNode)
  if lowerStageNode == nil:
    lowerStageNode = createLowerStageNode()
    rootNode.nodes.add(lowerStageNode)

  upperStageNode.visible = true
  lowerStageNode.visible = true
  rocketNode = upperStageNode
  staged = true
  physics.optimizeBroadPhase()
  syncVisuals()
  updateOrbitPreview()

proc shiftBody(bodyId: BodyID, delta: RVec3, activation = DontActivate) =
  if bodyIsNil(bodyId):
    return
  bi.setPosition(bodyId, bi.getPosition(bodyId) - delta, activation)

proc applyForcePair(bodyId: BodyID, pos: RVec3, rot: Quat, localForce: Vec3, armLength: float32) =
  if localForce.length < 1e-6:
    return

  let worldForce = rotateVec(rot, localForce)
  let armOffset = rotateVec(rot, vec3(0, armLength, 0)).toRVec3
  let topPoint = pos + armOffset
  let bottomPoint = pos - armOffset

  # Apply equal and opposite forces so translation cancels while torque doubles.
  bi.addForceAtPosition(bodyId, worldForce, bottomPoint)
  bi.addForceAtPosition(bodyId, -worldForce, topPoint)

proc applyBodyGravity(bodyId: BodyID, mass: float32) =
  if bodyIsNil(bodyId):
    return
  bi.addForce(bodyId, gravityForceAt(bi.getPosition(bodyId), mass))

proc resetOriginToRocket() =
  if bodyIsNil(rocketBody):
    return

  let delta = bi.getPosition(rocketBody)
  if delta.length < 1e-9:
    return

  originOffset += delta
  shiftBody(planetBody, delta, DontActivate)
  shiftBody(standBody, delta, DontActivate)
  shiftBody(rocketBody, delta, Activate)
  shiftBody(lowerStageBody, delta, DontActivate)
  for orbitalObject in orbitalObjects:
    shiftBody(orbitalObject.body, delta, DontActivate)
  physics.optimizeBroadPhase()
  syncVisuals()
  updateOrbitPreview()

proc initOnce() =
  initUi()
  initOrbitPreview()
  shader = compileShaderFiles(
    readFile("data/shaders/normal_quad.vert"),
    readFile("data/shaders/normal_quad.frag")
  )
  rootNode = Node()
  rootNode.name = "Root"
  rootNode.visible = true
  rootNode.pos = vec3(0, 0, 0)
  rootNode.rot = quat(0, 0, 0, 1)
  rootNode.scale = vec3(1, 1, 1)

  physics = newPhysicsSystem(
    maxBodies=128,
    maxPairs=512,
    maxConstraints=512
  )
  bi = physics.bodyInterface
  physics.setGravity(vec3(0, 0, 0))

  createPlanet()
  createRocket()
  createOrbitalObjects()
  loaded = true

proc cameraMatrix(): Mat4 =
  translate(vec3(0, 0, -camDistance)) * camRot * translate(-camCenter)

proc updateCamera(target: Vec3): Mat4 =
  camCenter = target
  if window.buttonDown[MouseLeft]:
    let rotSpeed = 300.0f
    camRot = rotateY(window.mouseDelta.x.float32 / rotSpeed) * camRot
    camRot = rotateX(window.mouseDelta.y.float32 / rotSpeed) * camRot
  if window.scrollDelta.y > 0: camDistance *= 0.9f
  if window.scrollDelta.y < 0: camDistance *= 1.1f
  cameraMatrix()

proc applyRocketInput(dt: float32) =
  if bodyIsNil(rocketBody): return

  let controlledMass =
    if staged:
      RocketNoseMass
    else:
      RocketMass
  applyBodyGravity(rocketBody, controlledMass)
  applyBodyGravity(lowerStageBody, RocketBodyMass)
  for orbitalObject in orbitalObjects:
    applyBodyGravity(orbitalObject.body, orbitalObject.mass)

  let pos64 = bi.getPosition(rocketBody)
  let rot = bi.getRotation(rocketBody)

  let thrustForce = rotateVec(rot, vec3(0, mainThrottle * MainThrust, 0))
  if thrustForce.length > 1e-6:
    bi.addForce(rocketBody, thrustForce)

  var steeringLocal = vec3(0, 0, 0)
  if window.buttonDown[KeyW]: steeringLocal.z -= steeringForce
  if window.buttonDown[KeyS]: steeringLocal.z += steeringForce
  if window.buttonDown[KeyA]: steeringLocal.x -= steeringForce
  if window.buttonDown[KeyD]: steeringLocal.x += steeringForce
  applyForcePair(rocketBody, pos64, rot, steeringLocal, RocketHalfHeight + RocketNoseHalfHeight)

proc syncVisuals() =
  if not bodyIsNil(planetBody):
    let planetPos = bi.getPosition(planetBody)
    planetNode.pos = vec3(planetPos.x.float32, planetPos.y.float32, planetPos.z.float32)
    planetNode.rot = bi.getRotation(planetBody)
  if not bodyIsNil(rocketBody):
    let rocketPos = bi.getPosition(rocketBody)
    rocketNode.pos = vec3(rocketPos.x.float32, rocketPos.y.float32, rocketPos.z.float32)
    rocketNode.rot = bi.getRotation(rocketBody)
  if not bodyIsNil(standBody):
    let standPos = bi.getPosition(standBody)
    standNode.pos = vec3(standPos.x.float32, standPos.y.float32, standPos.z.float32)
    standNode.rot = bi.getRotation(standBody)
  if staged and not bodyIsNil(lowerStageBody) and lowerStageNode != nil:
    let lowerStagePos = bi.getPosition(lowerStageBody)
    lowerStageNode.pos = vec3(lowerStagePos.x.float32, lowerStagePos.y.float32, lowerStagePos.z.float32)
    lowerStageNode.rot = bi.getRotation(lowerStageBody)
  for orbitalObject in orbitalObjects:
    if not bodyIsNil(orbitalObject.body) and orbitalObject.node != nil:
      let orbitalPos = bi.getPosition(orbitalObject.body)
      orbitalObject.node.pos = vec3(orbitalPos.x.float32, orbitalPos.y.float32, orbitalPos.z.float32)
      orbitalObject.node.rot = bi.getRotation(orbitalObject.body)

window.onFrame = proc() =
  if not loaded:
    initOnce()

  let dt = 1.0f / 60.0f
  applyRocketInput(dt)
  physics.update(dt, 1)
  syncVisuals()
  updateOrbitPreview()

  let target =
    if not bodyIsNil(rocketBody):
      let rocketPos = bi.getPosition(rocketBody)
      vec3(rocketPos.x.float32, rocketPos.y.float32, rocketPos.z.float32)
    else:
      vec3(0, 0, 0)
  let view = updateCamera(target)
  let width = max(window.size.x, 1)
  let height = max(window.size.y, 1)
  glViewport(0, 0, width.GLsizei, height.GLsizei)
  proj = perspective(45f, width.float32 / height.float32, 0.1f, FarClip)

  glClearColor(0.02, 0.02, 0.05, 1)
  glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT)
  glEnable(GL_DEPTH_TEST)
  glEnable(GL_CULL_FACE)
  glCullFace(GL_BACK)

  glUseProgram(shader)
  glUniform4f(glGetUniformLocation(shader, "tint"), 1, 1, 1, 1)
  glUniform1i(glGetUniformLocation(shader, "flatNormal"), 1)
  glUniform1i(glGetUniformLocation(shader, "normalColoring"), 1)

  rootNode.draw(
    shader,
    mat4(),
    view,
    proj,
    color(1, 1, 1, 1)
  )
  drawOrbitPreview(view, proj)

  sk.beginUI(window, window.size)
  subWindow("Staging Rocket Controls", showControlWindow):
    text("Rocket")
    text(&"Camera distance: {camDistance:0.2f}")
    text(&"Origin offset: ({originOffset.x:0.1f}, {originOffset.y:0.1f}, {originOffset.z:0.1f})")
    text(&"Main throttle: {mainThrottle:0.2f}x")
    text(&"Target orbit altitude: {OrbitalTargetAltitude:0.1f}")
    text(&"Target orbit speed: {circularOrbitSpeed((PlanetRadius + OrbitalTargetAltitude).float64):0.2f}")
    scrubber("mainThrottle", mainThrottle, 0.0f, 2.0f)
    text(&"Steering force: {steeringForce:0.1f}")
    scrubber("steeringForce", steeringForce, 0.0f, SideThrust * 4.0f)
    checkBox("Show Orbit Preview", showOrbitPreview)
    text(&"Preview steps: {orbitPreviewSteps}")
    scrubber("orbitPreviewSteps", orbitPreviewSteps, 32, 2048)
    text(&"Preview step scale: {orbitPreviewStepScale:0.1f}x")
    button("Reset Simulation"):
      resetRocket()
    button("Stage"):
      stageRocket()
    button("Reset Origin To Rocket"):
      resetOriginToRocket()

  glDisable(GL_DEPTH_TEST)
  glDisable(GL_CULL_FACE)
  sk.endUi()

  window.swapBuffers()

while not window.closeRequested:
  pollEvents()
