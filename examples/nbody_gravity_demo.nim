import
  std/[math, random, strformat],
  opengl, windy, silky, chroma, vmath,
  gltf/common,
  shared/[demo_utils],
  ../src/jolty

randomize()

type
  Planet = object
    node: Node
    body: BodyID
    mass: float32

const
  Dt = 1.0f / 60.0f
  DefaultBodyCount = 7
  G = 150.0f

var window = newWindow("N-Body Gravity Demo", ivec2(1280, 900), msaa = msaa8x)
makeContextCurrent(window)
loadExtensions()

var
  sk: Silky
  shader: GLuint
  rootNode: Node
  physics: PhysicsSystem
  bi: BodyInterface
  planets: seq[Planet]
  loaded = false
  showControls = true
  camCenter = vec3(0, 0, 0)
  camRot = mat4()
  camDistance = 140.0f
  proj = perspective(45f, window.size.x.float32 / max(window.size.y.float32, 1.0f), 0.1f, 1000.0f)
  paused = false
  bodyCount = DefaultBodyCount

proc randomPlanetTint(): ColorRGBX =
  rgbx(rand(100..255).uint8, rand(100..255).uint8, rand(100..255).uint8, 255)

proc clearPlanets() =
  for planet in planets:
    if not bodyIsNil(planet.body):
      bi.removeBody(planet.body)
      bi.destroyBody(planet.body)
  planets.setLen(0)
  if rootNode != nil:
    rootNode.nodes.setLen(0)

proc spawnSystem() =
  clearPlanets()
  let centerMass = 120.0f
  let centerNode = createSphereNode(3.5f, rgbx(255, 220, 120, 255))
  let centerShape = newSphereShape(3.5f)
  var settings = newBodyCreationSettings(centerShape, dvec3(0, 0, 0), quat(0, 0, 0, 1), Dynamic, AllLayers)
  settings.mass = centerMass
  settings.linearDamping = 0
  settings.angularDamping = 0
  let centerBody = bi.createAndAddBody(settings, Activate)
  planets.add Planet(node: centerNode, body: centerBody, mass: centerMass)
  rootNode.nodes.add(centerNode)

  for i in 0 ..< bodyCount - 1:
    let radius = rand(1.0..2.4).float32
    let mass = rand(8.0..30.0).float32
    let orbitRadius = 20.0f + i.float32 * 8.0f + rand(-2.0..2.0).float32
    let angle = (2.0f * PI * i.float32 / max(bodyCount - 1, 1).float32) + rand(-0.2..0.2).float32
    let pos = dvec3(cos(angle) * orbitRadius, rand(-6.0..6.0), sin(angle) * orbitRadius)
    let tangent = normalize(vec3(-sin(angle), rand(-0.15..0.15).float32, cos(angle)))
    let speed = sqrt((G * centerMass) / max(orbitRadius, 2.0f))
    let node = createSphereNode(radius, randomPlanetTint())
    let shape = newSphereShape(radius)
    settings = newBodyCreationSettings(shape, pos, quat(0, 0, 0, 1), Dynamic, AllLayers)
    settings.mass = mass
    settings.linearDamping = 0
    settings.angularDamping = 0
    let body = bi.createAndAddBody(settings, Activate)
    bi.setLinearAndAngularVelocity(body, tangent * speed, vec3(0, 0, 0))
    planets.add Planet(node: node, body: body, mass: mass)
    rootNode.nodes.add(node)
  paused = false

proc applyNBodyGravity() =
  for i in 0 ..< planets.len:
    for j in i + 1 ..< planets.len:
      let posI = bi.getPosition(planets[i].body)
      let posJ = bi.getPosition(planets[j].body)
      let delta = posJ - posI
      let distSq = delta.x * delta.x + delta.y * delta.y + delta.z * delta.z
      if distSq < 1.0:
        continue
      let dist = sqrt(distSq)
      let dir = vec3((delta.x / dist).float32, (delta.y / dist).float32, (delta.z / dist).float32)
      let forceMag = (G.float64 * planets[i].mass.float64 * planets[j].mass.float64) / distSq
      let force = dir * forceMag.float32
      bi.addForce(planets[i].body, force)
      bi.addForce(planets[j].body, -force)

proc initOnce() =
  sk = initUi(window)
  shader = compileShaderFiles(
    readFile("data/shaders/normal_quad.vert"),
    readFile("data/shaders/normal_quad.frag")
  )
  physics = newPhysicsSystem(256, 1024, 1024)
  physics.setGravity(vec3(0, 0, 0))
  bi = physics.bodyInterface
  rootNode = Node(name: "Root", visible: true, pos: vec3(0, 0, 0), rot: quat(0, 0, 0, 1), scale: vec3(1, 1, 1))
  spawnSystem()
  loaded = true

proc syncVisuals() =
  var center = vec3(0, 0, 0)
  for i, planet in planets.mpairs:
    let pos = bi.getPosition(planet.body)
    planet.node.pos = vec3(pos.x.float32, pos.y.float32, pos.z.float32)
    center += planet.node.pos
  if planets.len > 0:
    camCenter = center / planets.len.float32

window.onFrame = proc() =
  if not loaded:
    initOnce()
  if not paused:
    applyNBodyGravity()
    physics.update(Dt, 1)
  syncVisuals()

  let view = updateOrbitCamera(window, camCenter, camRot, camDistance, camCenter)
  proj = perspective(45f, window.size.x.float32 / max(window.size.y.float32, 1.0f), 0.1f, 1500.0f)
  glViewport(0, 0, window.size.x.GLsizei, window.size.y.GLsizei)
  glClearColor(0.01, 0.01, 0.03, 1)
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
  subWindow("N-Body Gravity", showControls):
    text("Pairwise gravity using normal Jolt forces.")
    text(&"Bodies: {planets.len}")
    text(&"Paused: {paused}")
    text(&"G: {G:0.1f}")
    button("Pause / Resume"):
      paused = not paused
    button("Reset System"):
      spawnSystem()
  glDisable(GL_DEPTH_TEST)
  glDisable(GL_CULL_FACE)
  sk.endUi()
  window.swapBuffers()

while not window.closeRequested:
  pollEvents()
