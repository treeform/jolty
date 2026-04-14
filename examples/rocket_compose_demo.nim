import
  std/[strformat],
  opengl, windy, silky, chroma, vmath,
  gltf/common,
  shared/[demo_utils],
  ../src/jolty

type
  RocketPartDef = object
    name: string
    shape: Shape
    localPos: Vec3
    mass: float32
    splitNode: Node
    body: BodyID

const
  Dt = 1.0f / 60.0f

var window = newWindow("Rocket Compose Demo", ivec2(1280, 900), msaa = msaa8x)
makeContextCurrent(window)
loadExtensions()

var
  sk: Silky
  shader: GLuint
  rootNode: Node
  physics: PhysicsSystem
  refPhysics: PhysicsSystem
  bi: BodyInterface
  refBi: BodyInterface
  combinedBody: BodyID
  referenceBody: BodyID
  combinedNode: Node
  parts: seq[RocketPartDef]
  splitMode = false
  loaded = false
  showControls = true
  camCenter = vec3(0, 10, 0)
  camRot = mat4()
  camDistance = 80.0f
  proj = perspective(45f, window.size.x.float32 / max(window.size.y.float32, 1.0f), 0.1f, 500.0f)
  combineError = 0.0

proc totalMass(): float32 =
  for part in parts:
    result += part.mass

proc buildRocketParts() =
  parts.setLen(0)

  var body = RocketPartDef(
    name: "Core",
    shape: newCylinderShape(10.0f, 2.5f),
    localPos: vec3(0, 0, 0),
    mass: 40.0f,
    splitNode: createCylinderNode(2.5f, 10.0f, rgbx(220, 220, 235, 255))
  )
  parts.add body

  for i, x in [-5.0f, 5.0f]:
    let booster = RocketPartDef(
      name: &"Booster{i}",
      shape: newCylinderShape(8.0f, 1.2f),
      localPos: vec3(x, -1.0f, 0),
      mass: 15.0f,
      splitNode: createCylinderNode(1.2f, 8.0f, rgbx(120, 180, 255, 255))
    )
    parts.add booster

  let ring = RocketPartDef(
    name: "UpperBody",
    shape: newCylinderShape(4.0f, 1.8f),
    localPos: vec3(0, 14.0f, 0),
    mass: 16.0f,
    splitNode: createCylinderNode(1.8f, 4.0f, rgbx(255, 190, 120, 255))
  )
  parts.add ring

  let cone = RocketPartDef(
    name: "Nose",
    shape: newTaperedCylinderShape(5.0f, 0.2f, 1.8f),
    localPos: vec3(0, 23.0f, 0),
    mass: 10.0f,
    splitNode: createTaperedCylinderNode(0.2f, 1.8f, 5.0f, rgbx(255, 120, 100, 255))
  )
  parts.add cone

proc makeCombinedPartNode(part: RocketPartDef): Node =
  case part.name
  of "Core":
    result = createCylinderNode(2.5f, 10.0f, rgbx(220, 220, 235, 255))
  of "UpperBody":
    result = createCylinderNode(1.8f, 4.0f, rgbx(255, 190, 120, 255))
  of "Nose":
    result = createTaperedCylinderNode(0.2f, 1.8f, 5.0f, rgbx(255, 120, 100, 255))
  else:
    result = createCylinderNode(1.2f, 8.0f, rgbx(120, 180, 255, 255))
  result.pos = part.localPos

proc createCombinedNode() =
  combinedNode = Node(name: "CombinedRocket", visible: true, pos: vec3(0, 0, 0), rot: quat(0, 0, 0, 1), scale: vec3(1, 1, 1))
  for part in parts:
    combinedNode.nodes.add(makeCombinedPartNode(part))
  rootNode.nodes.add(combinedNode)

proc createCompoundBody(bodyPos: RVec3, velocity: Vec3): BodyID =
  let settings = newMutableCompoundShapeSettings()
  for part in parts:
    compoundAddShape(settings, part.localPos, quat(0, 0, 0, 1), part.shape)
  let compound = compoundCreateShape(settings)
  destroyMutableCompoundShapeSettings(settings)
  let bodySettings = newBodyCreationSettings(compound, bodyPos, quat(0, 0, 0, 1), Dynamic, AllLayers)
  bodySettings.mass = totalMass()
  bodySettings.linearDamping = 0
  bodySettings.angularDamping = 0
  result = bi.createAndAddBody(bodySettings, Activate)
  bi.setLinearAndAngularVelocity(result, velocity, vec3(0, 0, 0))

proc createReferenceBody(bodyPos: RVec3, velocity: Vec3): BodyID =
  let settings = newMutableCompoundShapeSettings()
  for part in parts:
    compoundAddShape(settings, part.localPos, quat(0, 0, 0, 1), part.shape)
  let compound = compoundCreateShape(settings)
  destroyMutableCompoundShapeSettings(settings)
  let bodySettings = newBodyCreationSettings(compound, bodyPos, quat(0, 0, 0, 1), Dynamic, AllLayers)
  bodySettings.mass = totalMass()
  bodySettings.linearDamping = 0
  bodySettings.angularDamping = 0
  result = refBi.createAndAddBody(bodySettings, Activate)
  refBi.setLinearAndAngularVelocity(result, velocity, vec3(0, 0, 0))

proc resetScenario() =
  if not bodyIsNil(combinedBody):
    bi.removeBody(combinedBody)
    bi.destroyBody(combinedBody)
  if not bodyIsNil(referenceBody):
    refBi.removeBody(referenceBody)
    refBi.destroyBody(referenceBody)
  for i in 0 ..< parts.len:
    if not bodyIsNil(parts[i].body):
      bi.removeBody(parts[i].body)
      bi.destroyBody(parts[i].body)
      parts[i].body = nil
    parts[i].splitNode.visible = false
  splitMode = false
  combinedBody = createCompoundBody(dvec3(0, 0, 0), vec3(2, 0, 0))
  referenceBody = createReferenceBody(dvec3(0, 0, 0), vec3(2, 0, 0))
  combinedNode.visible = true
  combineError = 0

proc splitRocket() =
  if splitMode or bodyIsNil(combinedBody):
    return
  let basePos = bi.getPosition(combinedBody)
  let baseVel = bi.getLinearVelocity(combinedBody)
  bi.removeBody(combinedBody)
  bi.destroyBody(combinedBody)
  combinedBody = nil
  combinedNode.visible = false
  for i in 0 ..< parts.len:
    let partPos = basePos + parts[i].localPos.toRVec3
    let settings = newBodyCreationSettings(parts[i].shape, partPos, quat(0, 0, 0, 1), Dynamic, AllLayers)
    settings.mass = parts[i].mass
    settings.linearDamping = 0
    settings.angularDamping = 0
    parts[i].body = bi.createAndAddBody(settings, Activate)
    bi.setLinearAndAngularVelocity(parts[i].body, baseVel, vec3(0, 0, 0))
    parts[i].splitNode.visible = true
  splitMode = true

proc combineRocket() =
  if not splitMode:
    return
  let anchorPos = bi.getPosition(parts[0].body) - parts[0].localPos.toRVec3
  let anchorVel = bi.getLinearVelocity(parts[0].body)
  for i in 0 ..< parts.len:
    bi.removeBody(parts[i].body)
    bi.destroyBody(parts[i].body)
    parts[i].body = nil
    parts[i].splitNode.visible = false
  combinedBody = createCompoundBody(anchorPos, anchorVel)
  combinedNode.visible = true
  splitMode = false
  combineError = length(bi.getPosition(combinedBody) - refBi.getPosition(referenceBody))

proc initOnce() =
  sk = initUi(window)
  shader = compileShaderFiles(
    readFile("data/shaders/normal_quad.vert"),
    readFile("data/shaders/normal_quad.frag")
  )
  physics = newPhysicsSystem(256, 512, 512)
  refPhysics = newPhysicsSystem(256, 512, 512)
  physics.setGravity(vec3(0, 0, 0))
  refPhysics.setGravity(vec3(0, 0, 0))
  bi = physics.bodyInterface
  refBi = refPhysics.bodyInterface
  rootNode = Node(name: "Root", visible: true, pos: vec3(0, 0, 0), rot: quat(0, 0, 0, 1), scale: vec3(1, 1, 1))
  buildRocketParts()
  createCombinedNode()
  for i in 0 ..< parts.len:
    parts[i].splitNode.visible = false
    rootNode.nodes.add(parts[i].splitNode)
  resetScenario()
  loaded = true

proc syncVisuals() =
  if not bodyIsNil(combinedBody):
    let pos = bi.getPosition(combinedBody)
    combinedNode.pos = vec3(pos.x.float32, pos.y.float32, pos.z.float32)
    combinedNode.rot = bi.getRotation(combinedBody)
    camCenter = combinedNode.pos + vec3(0, 10, 0)
  if splitMode:
    var center = vec3(0, 0, 0)
    var count = 0
    for i in 0 ..< parts.len:
      if not bodyIsNil(parts[i].body):
        let pos = bi.getPosition(parts[i].body)
        parts[i].splitNode.pos = vec3(pos.x.float32, pos.y.float32, pos.z.float32)
        parts[i].splitNode.rot = bi.getRotation(parts[i].body)
        center += parts[i].splitNode.pos
        inc count
    if count > 0:
      camCenter = center / count.float32

window.onFrame = proc() =
  if not loaded:
    initOnce()
  physics.update(Dt, 1)
  refPhysics.update(Dt, 1)
  syncVisuals()

  let view = updateOrbitCamera(window, camCenter, camRot, camDistance, camCenter)
  proj = perspective(45f, window.size.x.float32 / max(window.size.y.float32, 1.0f), 0.1f, 500.0f)
  glViewport(0, 0, window.size.x.GLsizei, window.size.y.GLsizei)
  glClearColor(0.03, 0.03, 0.05, 1)
  glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT)
  glEnable(GL_DEPTH_TEST)
  glEnable(GL_CULL_FACE)
  glCullFace(GL_BACK)
  glUseProgram(shader)
  glUniform4f(glGetUniformLocation(shader, "tint"), 1, 1, 1, 1)
  glUniform1i(glGetUniformLocation(shader, "flatNormal"), 1)
  glUniform1i(glGetUniformLocation(shader, "normalColoring"), 1)
  rootNode.draw(shader, mat4(), view, proj, color(1, 1, 1, 1))

  sk.beginUI(window, window.size)
  subWindow("Rocket Compose", showControls):
    text("Split the compound rocket into independent bodies, then combine it again.")
    text(&"Split mode: {splitMode}")
    text(&"Reference error after combine: {combineError:0.6f}")
    button("Split"):
      splitRocket()
    button("Combine"):
      combineRocket()
    button("Reset"):
      resetScenario()
  glDisable(GL_DEPTH_TEST)
  glDisable(GL_CULL_FACE)
  sk.endUi()
  window.swapBuffers()

while not window.closeRequested:
  pollEvents()
