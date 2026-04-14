import
  std/[os, strutils],
  opengl, windy, silky, chroma, vmath,
  gltf/[common, models],
  mesh_primitives,
  shaders,
  ../../src/jolty

export mesh_primitives, shaders, common, models

template shapeIsNil*(s: Shape): bool =
  cast[pointer](s) == nil

template bodyIsNil*(b: BodyID): bool =
  cast[pointer](b) == nil

const
  ThemeDir* = "examples/data"
  ThemeFontPath* = ThemeDir / "IBMPlexSans-Regular.ttf"
  UiAtlasPath* = "tmp/atlas.png"
  ThemePrefix* = ThemeDir.replace("\\", "/") & "/"

proc initUi*(window: Window): Silky =
  discard existsOrCreateDir("tmp")
  let builder = newAtlasBuilder(1024, 4)
  builder.addDir(ThemeDir, ThemePrefix)
  builder.addFont(ThemeFontPath, "H1", 32.0)
  builder.addFont(ThemeFontPath, "Default", 18.0)
  builder.write(UiAtlasPath)
  result = newSilky(window, UiAtlasPath)

proc rotateVec*(q: Quat, v: Vec3): Vec3 =
  let qv = vec3(q.x, q.y, q.z)
  let t = 2.0f * qv.cross(v)
  result = v + q.w * t + qv.cross(t)

proc createBoxNode*(halfExtents: Vec3, tint: ColorRGBX): Node =
  let node = newMeshNode("Box")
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

proc createSphereNode*(radius: float32, tint: ColorRGBX, segments = 18, rings = 18): Node =
  let node = newMeshNode("Sphere")
  for i in 0 .. rings:
    let phi = PI * i.float32 / rings.float32
    for j in 0 .. segments:
      let theta = 2.0f * PI * j.float32 / segments.float32
      let x = radius * sin(phi) * cos(theta)
      let y = radius * cos(phi)
      let z = radius * sin(phi) * sin(theta)
      node.points.add(vec3(x, y, z))
      node.normals.add(vec3(x, y, z).normalize())
  for i in 0 ..< rings:
    for j in 0 ..< segments:
      let first = (i * (segments + 1) + j).uint16
      let second = (first + segments.uint16 + 1).uint16
      node.indices16.add([first, second, first + 1, second, second + 1, first + 1])
  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len:
    node.colors[i] = tint
  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  node

proc createTaperedCylinderNode*(topRadius, bottomRadius, halfHeight: float32, tint: ColorRGBX, segments: int = 24): Node =
  let node = newMeshNode("TaperedCylinder")
  for i in 0 .. segments:
    let t = i.float32 / segments.float32
    let theta = 2.0f * PI * t
    let ct = cos(theta)
    let st = sin(theta)
    let slope = (topRadius - bottomRadius) / (2 * halfHeight)
    let nrm = vec3(ct, slope, st).normalize()
    node.points.add(vec3(bottomRadius * ct, -halfHeight, bottomRadius * st))
    node.points.add(vec3(topRadius * ct, halfHeight, topRadius * st))
    node.normals.add(nrm)
    node.normals.add(nrm)
  for i in 0 ..< segments:
    let base = (i * 2).uint16
    let next = ((i + 1) * 2).uint16
    node.indices16.add([base, base + 1, next])
    node.indices16.add([next, base + 1, next + 1])

  let bottomCenter = node.points.len.uint16
  node.points.add(vec3(0, -halfHeight, 0))
  node.normals.add(vec3(0, -1, 0))
  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    node.points.add(vec3(bottomRadius * cos(theta), -halfHeight, bottomRadius * sin(theta)))
    node.normals.add(vec3(0, -1, 0))
  for i in 0 ..< segments:
    let a = bottomCenter
    let b = (bottomCenter + 1 + i.uint16).uint16
    let c = (bottomCenter + 1 + ((i + 1).uint16 mod segments.uint16)).uint16
    node.indices16.add([a, c, b])

  let topCenter = node.points.len.uint16
  node.points.add(vec3(0, halfHeight, 0))
  node.normals.add(vec3(0, 1, 0))
  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    node.points.add(vec3(topRadius * cos(theta), halfHeight, topRadius * sin(theta)))
    node.normals.add(vec3(0, 1, 0))
  for i in 0 ..< segments:
    let a = topCenter
    let b = (topCenter + 1 + i.uint16).uint16
    let c = (topCenter + 1 + ((i + 1).uint16 mod segments.uint16)).uint16
    node.indices16.add([a, b, c])

  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len:
    node.colors[i] = tint
  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  node

proc createCylinderNode*(radius, halfHeight: float32, tint: ColorRGBX, segments: int = 24): Node =
  createTaperedCylinderNode(radius, radius, halfHeight, tint, segments)

proc updateOrbitCamera*(window: Window, camCenter: var Vec3, camRot: var Mat4, camDistance: var float32, target: Vec3): Mat4 =
  camCenter = target
  if window.buttonDown[MouseLeft]:
    let rotSpeed = 300.0f
    camRot = rotateY(window.mouseDelta.x.float32 / rotSpeed) * camRot
    camRot = rotateX(window.mouseDelta.y.float32 / rotSpeed) * camRot
  if window.scrollDelta.y > 0:
    camDistance *= 0.9f
  if window.scrollDelta.y < 0:
    camDistance *= 1.1f
  translate(vec3(0, 0, -camDistance)) * camRot * translate(-camCenter)
