import
  std/[math, random, strformat],
  opengl, windy, silky, chroma, vmath,
  gltf/common,
  shared/[demo_utils],
  ../src/jolty

randomize()

type
  SimBody = object
    node: Node
    ghost: Node
    body: BodyID
    referenceBody: BodyID

const
  BodyCount = 10
  Dt = 1.0f / 60.0f
  StepsPerPhase = 100

var window = newWindow("Reference Frame Shift", ivec2(1280, 900), msaa = msaa8x)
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
  bodies: seq[SimBody]
  loaded = false
  showControls = true
  camCenter = vec3(0, 0, 0)
  camRot = mat4()
  camDistance = 90.0f
  proj = perspective(45f, window.size.x.float32 / max(window.size.y.float32, 1.0f), 0.1f, 500.0f)
  phaseStep = 0
  autoRun = false
  shiftDelta = dvec3(0.0, 0.0, 0.0)
  maxPosError = 0.0
  maxVelError = 0.0'f32

proc randomTint(): ColorRGBX =
  rgbx(rand(80..255).uint8, rand(80..255).uint8, rand(80..255).uint8, 255)

proc randomVelocity(): Vec3 =
  vec3(rand(-2.0..2.0).float32, rand(-1.0..1.0).float32, rand(-2.0..2.0).float32)

proc randomShift(): RVec3 =
  dvec3(rand(-250.0..250.0), rand(-250.0..250.0), rand(-250.0..250.0))

proc clearBodies() =
  for entry in bodies:
    if not bodyIsNil(entry.body):
      bi.removeBody(entry.body)
      bi.destroyBody(entry.body)
    if not bodyIsNil(entry.referenceBody):
      refBi.removeBody(entry.referenceBody)
      refBi.destroyBody(entry.referenceBody)
  bodies.setLen(0)
  if rootNode != nil:
    rootNode.nodes.setLen(0)

proc shiftAllBodies(delta: RVec3) =
  for entry in bodies:
    bi.setPosition(entry.body, bi.getPosition(entry.body) + delta, DontActivate)

proc updateErrors() =
  maxPosError = 0.0
  maxVelError = 0.0
  for entry in bodies:
    let pos = bi.getPosition(entry.body)
    let refPos = refBi.getPosition(entry.referenceBody)
    let vel = bi.getLinearVelocity(entry.body)
    let refVel = refBi.getLinearVelocity(entry.referenceBody)
    let posErr = length(pos - refPos)
    let velErr = (vel - refVel).length
    if posErr > maxPosError: maxPosError = posErr
    if velErr > maxVelError: maxVelError = velErr

proc spawnScenario() =
  clearBodies()
  phaseStep = 0
  autoRun = false
  maxPosError = 0
  maxVelError = 0
  shiftDelta = randomShift()

  for i in 0 ..< BodyCount:
    let isSphere = (i mod 2) == 0
    let tint = randomTint()
    let visual =
      if isSphere:
        createSphereNode(1.5f, tint)
      else:
        createBoxNode(vec3(1.5f, 1.0f, 1.2f), tint)
    let ghost =
      if isSphere:
        createSphereNode(1.52f, rgbx(120, 180, 255, 120))
      else:
        createBoxNode(vec3(1.55f, 1.05f, 1.25f), rgbx(120, 180, 255, 120))

    let pos = dvec3(
      (i mod 5).float64 * 12.0 - 24.0,
      (i div 5).float64 * 10.0 - 5.0,
      (i mod 3).float64 * 10.0 - 10.0
    )
    let rot = fromAxisAngle(normalize(vec3(1 + i.float32, 2, 3)), (0.15f * i.float32))
    let vel = randomVelocity()
    let shape =
      if isSphere:
        newSphereShape(1.5f)
      else:
        newBoxShape(vec3(1.5f, 1.0f, 1.2f))

    let settings = newBodyCreationSettings(shape, pos, rot, Dynamic, AllLayers)
    settings.mass = 1.0
    settings.linearDamping = 0.0
    settings.angularDamping = 0.0
    let body = bi.createAndAddBody(settings, Activate)

    let refSettings = newBodyCreationSettings(shape, pos, rot, Dynamic, AllLayers)
    refSettings.mass = 1.0
    refSettings.linearDamping = 0.0
    refSettings.angularDamping = 0.0
    let refBody = refBi.createAndAddBody(refSettings, Activate)

    bi.setLinearAndAngularVelocity(body, vel, vec3(0, 0, 0))
    refBi.setLinearAndAngularVelocity(refBody, vel, vec3(0, 0, 0))

    rootNode.nodes.add(visual)
    rootNode.nodes.add(ghost)
    bodies.add SimBody(node: visual, ghost: ghost, body: body, referenceBody: refBody)

  updateErrors()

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
  spawnScenario()
  loaded = true

proc syncVisuals() =
  var center = dvec3(0.0, 0.0, 0.0)
  for i, entry in bodies.mpairs:
    let pos = bi.getPosition(entry.body)
    let rot = bi.getRotation(entry.body)
    entry.node.pos = vec3(pos.x.float32, pos.y.float32, pos.z.float32)
    entry.node.rot = rot
    let refPos = refBi.getPosition(entry.referenceBody)
    entry.ghost.pos = vec3(refPos.x.float32, refPos.y.float32, refPos.z.float32)
    entry.ghost.rot = refBi.getRotation(entry.referenceBody)
    center += pos
  if bodies.len > 0:
    center /= bodies.len.float64
    camCenter = vec3(center.x.float32, center.y.float32, center.z.float32)

proc tickScenario() =
  if not autoRun:
    return
  if phaseStep == StepsPerPhase:
    shiftAllBodies(shiftDelta)
  if phaseStep == StepsPerPhase * 2:
    shiftAllBodies(-shiftDelta)
  physics.update(Dt, 1)
  refPhysics.update(Dt, 1)
  inc phaseStep
  updateErrors()
  if phaseStep >= StepsPerPhase * 3:
    autoRun = false

window.onFrame = proc() =
  if not loaded:
    initOnce()

  tickScenario()
  syncVisuals()

  let view = updateOrbitCamera(window, camCenter, camRot, camDistance, camCenter)
  proj = perspective(45f, window.size.x.float32 / max(window.size.y.float32, 1.0f), 0.1f, 1000.0f)
  glViewport(0, 0, window.size.x.GLsizei, window.size.y.GLsizei)
  glClearColor(0.04, 0.04, 0.06, 1)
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
  subWindow("Reference Frame Shift", showControls):
    text("Run 100 steps, shift, run 100, shift back, run 100.")
    text(&"Step: {phaseStep} / {StepsPerPhase * 3}")
    text(&"Shift delta: ({shiftDelta.x:0.1f}, {shiftDelta.y:0.1f}, {shiftDelta.z:0.1f})")
    text(&"Max position error vs reference: {maxPosError:0.6f}")
    text(&"Max velocity error vs reference: {maxVelError:0.6f}")
    button("Run"):
      phaseStep = 0
      autoRun = true
      updateErrors()
    button("Randomize Shift"):
      shiftDelta = randomShift()
    button("Reset"):
      spawnScenario()
  glDisable(GL_DEPTH_TEST)
  glDisable(GL_CULL_FACE)
  sk.endUi()
  window.swapBuffers()

while not window.closeRequested:
  pollEvents()
