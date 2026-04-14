import
  std/[math],
  opengl, windy, chroma, vmath,
  gltf/[common, models],
  shared/[mesh_primitives, shaders],
  ../src/jolty

const
  GridSize = 16
  CellSize = 6.0f
  FarClip = 1500.0f
  CharacterRadius = 1.0f
  CharacterHalfHeight = 1.5f
  CharacterMass = 80.0f
  MoveSpeed = 14.0f
  JumpSpeed = 13.0f
  GravityStrength = 30.0f
  GroundSnap = 0.2f

var window = newWindow(
  "Jolt Character Controller",
  ivec2(1280, 900),
  msaa = msaa8x
)
makeContextCurrent(window)
loadExtensions()

var
  shader: GLuint
  rootNode: Node
  terrainNode: Node
  characterNode: Node
  physics: PhysicsSystem
  bi: BodyInterface
  terrainBody: BodyID
  characterBody: BodyID
  loaded = false
  heightMap: array[GridSize * GridSize, float32]
  camYaw = 0.03428589f
  camPitch = 0.4857143f
  camDistance = 38.0f
  proj = perspective(45f, window.size.x.float32 / window.size.y.float32, 0.1f, FarClip)

proc cellCenter(ix, iz: int): Vec3 =
  let halfGrid = GridSize.float32 * CellSize * 0.5f
  vec3(
    ix.float32 * CellSize - halfGrid + CellSize * 0.5f,
    0,
    iz.float32 * CellSize - halfGrid + CellSize * 0.5f
  )

proc pillarHeight(ix, iz: int): float32 =
  let x = ix.float32
  let z = iz.float32
  let base = 4.0f + 3.8f * sin(x * 0.45f) + 3.2f * cos(z * 0.37f) + 2.5f * sin((x + z) * 0.19f)
  let terraced = round(base / 2.5f) * 2.5f
  max(1.5f, terraced)

proc createBoxNode(halfExtents: Vec3, tint: ColorRGBX): Node =
  let node = newMeshNode("Box")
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
  for i in 0 ..< node.points.len:
    node.colors[i] = tint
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

proc createCapsuleNode(radius, halfHeight: float32, segments: int = 24, capRings: int = 12): Node =
  let node = newMeshNode("Capsule")
  node.name = "Capsule"

  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    let x = radius * cos(theta)
    let z = radius * sin(theta)
    node.points.add(vec3(x, -halfHeight, z))
    node.points.add(vec3(x,  halfHeight, z))
    let nrm = vec3(x, 0, z).normalize()
    node.normals.add(nrm)
    node.normals.add(nrm)
    node.uvs.add(vec2(i.float32 / segments.float32, 0))
    node.uvs.add(vec2(i.float32 / segments.float32, 1))

  for i in 0 ..< segments:
    let base = (i * 2).uint16
    let next = ((i + 1) * 2).uint16
    node.indices16.add([base, base + 1, next])
    node.indices16.add([next, base + 1, next + 1])

  let topStart = node.points.len
  for r in 0 .. capRings:
    let phi = (PI / 2) * r.float32 / capRings.float32
    let y = halfHeight + radius * sin(phi)
    let ringR = radius * cos(phi)
    for i in 0 .. segments:
      let theta = 2.0f * PI * i.float32 / segments.float32
      let x = ringR * cos(theta)
      let z = ringR * sin(theta)
      let p = vec3(x, y, z)
      node.points.add(p)
      node.normals.add((p - vec3(0, halfHeight, 0)).normalize())
      node.uvs.add(vec2(i.float32 / segments.float32, 0.5f + (r.float32 / (2 * capRings.float32))))

  let topCols = segments + 1
  for r in 0 ..< capRings:
    for i in 0 ..< segments:
      let idx = topStart + r * topCols + i
      let a = idx.uint16
      let b = (idx + topCols).uint16
      let c = (idx + 1).uint16
      let d = (idx + topCols + 1).uint16
      node.indices16.add([a, b, c])
      node.indices16.add([c, b, d])

  let bottomStart = node.points.len
  for r in 0 .. capRings:
    let phi = (PI / 2) * r.float32 / capRings.float32
    let y = -halfHeight - radius * sin(phi)
    let ringR = radius * cos(phi)
    for i in 0 .. segments:
      let theta = 2.0f * PI * i.float32 / segments.float32
      let x = ringR * cos(theta)
      let z = ringR * sin(theta)
      let p = vec3(x, y, z)
      node.points.add(p)
      node.normals.add((p - vec3(0, -halfHeight, 0)).normalize())
      node.uvs.add(vec2(i.float32 / segments.float32, 0.5f - (r.float32 / (2 * capRings.float32))))

  let bottomCols = segments + 1
  for r in 0 ..< capRings:
    for i in 0 ..< segments:
      let idx = bottomStart + r * bottomCols + i
      let a = idx.uint16
      let b = (idx + bottomCols).uint16
      let c = (idx + 1).uint16
      let d = (idx + bottomCols + 1).uint16
      node.indices16.add([a, c, b])
      node.indices16.add([c, d, b])

  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len:
    node.colors[i] = rgbx(110, 210, 255, 255)

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  node

proc terrainHeightAt(x, z: float32): float32 =
  let halfGrid = GridSize.float32 * CellSize * 0.5f
  let fx = floor((x + halfGrid) / CellSize).int
  let fz = floor((z + halfGrid) / CellSize).int
  if fx < 0 or fx >= GridSize or fz < 0 or fz >= GridSize:
    return -1000.0f
  heightMap[fz * GridSize + fx]

proc initScene() =
  shader = compileShaderFiles(
    readFile("data/shaders/normal_quad.vert"),
    readFile("data/shaders/normal_quad.frag")
  )

  rootNode = Node(name: "Root", visible: true, pos: vec3(0, 0, 0), rot: quat(0, 0, 0, 1), scale: vec3(1, 1, 1))
  terrainNode = Node(name: "TerrainRoot", visible: true, pos: vec3(0, 0, 0), rot: quat(0, 0, 0, 1), scale: vec3(1, 1, 1))
  rootNode.nodes.add(terrainNode)

  physics = newPhysicsSystem(
    maxBodies = 1024,
    maxPairs = 4096,
    maxConstraints = 1024
  )
  physics.setGravity(vec3(0, -GravityStrength, 0))
  bi = physics.bodyInterface

  let terrainSettings = newMutableCompoundShapeSettings()
  for z in 0 ..< GridSize:
    for x in 0 ..< GridSize:
      let idx = z * GridSize + x
      let h = pillarHeight(x, z)
      heightMap[idx] = h
      let center = cellCenter(x, z)
      let halfExtents = vec3(CellSize * 0.5f, h * 0.5f, CellSize * 0.5f)
      let pillarNode = createBoxNode(
        halfExtents,
        rgbx(uint8(70 + x * 8), uint8(120 + z * 6), 90, 255)
      )
      pillarNode.pos = vec3(center.x, h * 0.5f, center.z)
      terrainNode.nodes.add(pillarNode)

      let pillarShape = newBoxShape(halfExtents)
      compoundAddShape(terrainSettings, vec3(center.x, h * 0.5f, center.z), quat(0, 0, 0, 1), pillarShape)

  let terrainShape = compoundCreateShape(terrainSettings)
  destroyMutableCompoundShapeSettings(terrainSettings)
  let terrainBodySettings = newBodyCreationSettings(
    terrainShape,
    dvec3(0.0, 0.0, 0.0),
    quat(0, 0, 0, 1),
    Static,
    AllLayers
  )
  terrainBody = bi.createAndAddBody(terrainBodySettings, DontActivate)

  let centerHeight = heightMap[(GridSize div 2) * GridSize + (GridSize div 2)]
  characterNode = createCapsuleNode(CharacterRadius, CharacterHalfHeight)
  characterNode.name = "Character"
  characterNode.pos = vec3(0, centerHeight + CharacterHalfHeight + CharacterRadius + 0.2f, 0)
  rootNode.nodes.add(characterNode)

  let capsuleShape = newCapsuleShape(CharacterHalfHeight, CharacterRadius)
  let charSettings = newBodyCreationSettings(
    capsuleShape,
    characterNode.pos.toRVec3,
    quat(0, 0, 0, 1),
    Dynamic,
    AllLayers
  )
  charSettings.mass = CharacterMass
  charSettings.linearDamping = 0.0
  charSettings.angularDamping = 5.0f
  characterBody = bi.createAndAddBody(charSettings, Activate)
  bi.setLinearAndAngularVelocity(characterBody, vec3(0, 0, 0), vec3(0, 0, 0))

  loaded = true

proc isGrounded(pos: RVec3, vel: Vec3): bool =
  let groundHeight = terrainHeightAt(pos.x.float32, pos.z.float32)
  if groundHeight < -999.0f:
    return false
  let bottom = pos.y.float32 - (CharacterHalfHeight + CharacterRadius)
  bottom <= groundHeight + GroundSnap and vel.y <= 0.5f

proc updateCharacterControl(dt: float32) =
  if characterBody.isNil:
    return

  let pos = bi.getPosition(characterBody)
  let vel = bi.getLinearVelocity(characterBody)
  let grounded = isGrounded(pos, vel)

  var moveInput = vec3(0, 0, 0)
  if window.buttonDown[KeyW]: moveInput.z += 1
  if window.buttonDown[KeyS]: moveInput.z -= 1
  if window.buttonDown[KeyA]: moveInput.x -= 1
  if window.buttonDown[KeyD]: moveInput.x += 1

  let forward = vec3(sin(camYaw), 0, -cos(camYaw))
  let right = vec3(cos(camYaw), 0, sin(camYaw))
  var desiredHorizontal = vec3(0, 0, 0)
  if moveInput.length > 0.001f:
    let moveDir = (forward * moveInput.z + right * moveInput.x).normalize()
    desiredHorizontal = moveDir * MoveSpeed

  var nextVel = vec3(desiredHorizontal.x, vel.y, desiredHorizontal.z)
  if grounded and window.buttonPressed[KeySpace]:
    nextVel.y = JumpSpeed

  bi.setRotation(characterBody, quat(0, 0, 0, 1), DontActivate)
  bi.setLinearAndAngularVelocity(characterBody, nextVel, vec3(0, 0, 0))

proc updateCamera(target: Vec3): Mat4 =
  if window.buttonDown[MouseLeft]:
    let rotSpeed = 350.0f
    camYaw += window.mouseDelta.x.float32 / rotSpeed
    camPitch = clamp(camPitch + window.mouseDelta.y.float32 / rotSpeed, -1.2f, 1.2f)
  if window.scrollDelta.y > 0: camDistance *= 0.9f
  if window.scrollDelta.y < 0: camDistance *= 1.1f

  translate(vec3(0, 0, -camDistance)) * rotateX(camPitch) * rotateY(camYaw) * translate(-target)

window.onFrame = proc() =
  if not loaded:
    initScene()

  let dt = 1.0f / 60.0f
  updateCharacterControl(dt)
  physics.update(dt, 1)

  let bodyPos = bi.getPosition(characterBody)
  let pos = vec3(bodyPos.x.float32, bodyPos.y.float32, bodyPos.z.float32)
  characterNode.pos = pos
  characterNode.rot = quat(0, 0, 0, 1)

  let target = pos + vec3(0, 6.0f, 0)
  let view = updateCamera(target)
  let width = max(window.size.x, 1)
  let height = max(window.size.y, 1)
  glViewport(0, 0, width.GLsizei, height.GLsizei)
  proj = perspective(45f, width.float32 / height.float32, 0.1f, FarClip)

  glClearColor(0.08, 0.10, 0.14, 1.0)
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

  window.swapBuffers()

while not window.closeRequested:
  pollEvents()
