import
  std/[os, tables, strutils, strformat, math, random],
  opengl, windy, chroma, silky, vmath,
  gltf/[common, models],
  shared/[mesh_primitives, shaders, perf],
  ../src/jolty

proc rotateVec(q: Quat, v: Vec3): Vec3 =
  ## Rotate vector v by quaternion q.
  let qv = vec3(q.x, q.y, q.z)
  let t = 2.0f * qv.cross(v)
  result = v + q.w * t + qv.cross(t)

randomize()

template shapeIsNil(s: Shape): bool = cast[pointer](s) == nil

const
  ThemeDir = "examples/data"
  ThemeFontPath = ThemeDir / "IBMPlexSans-Regular.ttf"
  UiAtlasPath = "tmp/atlas.png"
  ThemePrefix = ThemeDir.replace("\\", "/") & "/"

var window = newWindow(
  "Jolt Boxes Example",
  ivec2(1000, 1000),
  msaa=msaa8x
)
makeContextCurrent(window)
loadExtensions()

var
  sk: Silky
  showSilkyWindow = true
  loaded = false

  shader: GLuint

  camCenter = vec3(0, 0, 0)
  camRotation = mat4()
  camDolly = 10f

  floorNode: Node
  rootNode: Node
  visualNodes: seq[Node]
  bodyIds: seq[BodyID]
  forceNode: Node

  aspectRatio = window.size.x.float32 / window.size.y.float32
  proj = perspective(45f, aspectRatio, 0.1, 2000)

  physics: PhysicsSystem
  bi: BodyInterface
  floorId: BodyID
  initialRotation: Quat
  spawnMass = 5.0f
  spawnObject = "Box"
  terrainNode: Node
  terrainSamples: seq[float32]
  terrainSampleCount = 128
  terrainSize = 100.0f
  terrainHeight = 6.0f

proc initUi() =
  discard existsOrCreateDir("tmp")
  let builder = newAtlasBuilder(1024, 4)
  builder.addDir(ThemeDir, ThemePrefix)
  builder.addFont(ThemeFontPath, "H1", 32.0)
  builder.addFont(ThemeFontPath, "Default", 18.0)
  builder.write(UiAtlasPath)

  sk = newSilky(window, UiAtlasPath)

proc newChairShape*(): Shape =
  let settings = newMutableCompoundShapeSettings()
  if settings == nil: return nil

  let seat = newBoxShape(vec3(0.6, 0.08, 0.6))
  let back = newBoxShape(vec3(0.6, 0.6, 0.08))
  let leg = newBoxShape(vec3(0.08, 0.5, 0.08))

  compoundAddShape(settings, vec3(0.0, 0.6, 0.0), quat(0, 0, 0, 1), seat)
  compoundAddShape(settings, vec3(0.0, 1.28, -0.52), quat(0, 0, 0, 1), back)

  let yLeg = 0.02
  let legOffset = 0.52
  compoundAddShape(settings, vec3( legOffset, yLeg,  legOffset), quat(0, 0, 0, 1), leg)
  compoundAddShape(settings, vec3(-legOffset, yLeg,  legOffset), quat(0, 0, 0, 1), leg)
  compoundAddShape(settings, vec3( legOffset, yLeg, -legOffset), quat(0, 0, 0, 1), leg)
  compoundAddShape(settings, vec3(-legOffset, yLeg, -legOffset), quat(0, 0, 0, 1), leg)

  let shape = compoundCreateShape(settings)
  destroyMutableCompoundShapeSettings(settings)
  result = shape

proc hash2(x, y: int): float32 =
  let n = (x * 73856093) xor (y * 19349663)
  result = ((n shl 13) xor n).float32 * 0.0000001192092896f # ~1/2^23

proc fade(t: float32): float32 =
  t * t * t * (t * (t * 6 - 15) + 10)

proc lerp(a, b, t: float32): float32 = a + (b - a) * t

proc grad(hash: float32, dx, dz: float32): float32 =
  let h = int(hash * 255) and 3
  let u = if h < 2: dx else: dz
  let v = if h < 2: dz else: dx
  (if (h and 1) == 0: u else: -u) + (if (h and 2) == 0: 2 * v else: -2 * v)

proc noise2(x, z: float32): float32 =
  let xi = int(floor(x))
  let zi = int(floor(z))
  let xf = x - xi.float32
  let zf = z - zi.float32
  let u = fade(xf)
  let v = fade(zf)

  let aa = hash2(xi, zi)
  let ab = hash2(xi, zi + 1)
  let ba = hash2(xi + 1, zi)
  let bb = hash2(xi + 1, zi + 1)

  let x1 = lerp(grad(aa, xf, zf), grad(ba, xf - 1, zf), u)
  let x2 = lerp(grad(ab, xf, zf - 1), grad(bb, xf - 1, zf - 1), u)
  lerp(x1, x2, v)

proc fbm(x, z: float32, octaves: int = 5, lacunarity: float32 = 2.0, gain: float32 = 0.5): float32 =
  var amp = 1.0f
  var freq = 0.02f
  var sum = 0.0f
  var totalAmp = 0.0f
  for _ in 0 ..< octaves:
    sum += amp * noise2(x * freq, z * freq)
    totalAmp += amp
    amp *= gain
    freq *= lacunarity
  result =
    if totalAmp == 0:
      0.0f
    else:
      sum / totalAmp

proc buildTerrainSamples(sampleCount: int, size, heightScale: float32): seq[float32] =
  result = newSeq[float32](sampleCount * sampleCount)
  let half = size * 0.5f
  for z in 0 ..< sampleCount:
    let wz = lerp(-half, half, z.float32 / (sampleCount.float32 - 1))
    for x in 0 ..< sampleCount:
      let wx = lerp(-half, half, x.float32 / (sampleCount.float32 - 1))
      let h = fbm(wx, wz, 5, 2.0f, 0.5f)
      result[z * sampleCount + x] = h * heightScale


proc createTerrainNode(samples: seq[float32], sampleCount: int, size: float32): Node =
  let node = newMeshNode("Terrain")
  node.name = "Terrain"
  let spacing = size / (sampleCount.float32 - 1)
  node.points = newSeq[Vec3](sampleCount * sampleCount)
  node.normals = newSeq[Vec3](sampleCount * sampleCount)
  node.colors = newSeq[ColorRGBX](sampleCount * sampleCount)

  for z in 0 ..< sampleCount:
    for x in 0 ..< sampleCount:
      let idx = z * sampleCount + x
      let h = samples[idx]
      let px = -size * 0.5f + x.float32 * spacing
      let pz = -size * 0.5f + z.float32 * spacing
      node.points[idx] = vec3(px, h, pz)

  # Normals via finite differences
  for z in 0 ..< sampleCount:
    for x in 0 ..< sampleCount:
      let idx = z * sampleCount + x
      let hL = samples[z * sampleCount + max(x - 1, 0)]
      let hR = samples[z * sampleCount + min(x + 1, sampleCount - 1)]
      let hD = samples[max(z - 1, 0) * sampleCount + x]
      let hU = samples[min(z + 1, sampleCount - 1) * sampleCount + x]
      let n = vec3(hL - hR, 2.0f, hD - hU).normalize()
      node.normals[idx] = n
      let shade = clamp(0.5f + n.y * 0.5f, 0.0f, 1.0f)
      node.colors[idx] = rgbx(uint8(80 + 100 * shade), uint8(140 + 80 * shade), uint8(80), 255)

  # Indices
  for z in 0 ..< sampleCount - 1:
    for x in 0 ..< sampleCount - 1:
      let i0 = (z * sampleCount + x).uint16
      let i1 = (z * sampleCount + (x + 1)).uint16
      let i2 = ((z + 1) * sampleCount + x).uint16
      let i3 = ((z + 1) * sampleCount + (x + 1)).uint16
      # Use consistent winding (counter-clockwise) matching normals
      node.indices16.add([i0, i2, i1])
      node.indices16.add([i1, i2, i3])

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  return node

proc createBoxNode(halfExtents: Vec3): Node =
  let node = newMeshNode("Box")
  node.name = "Box"
  let hx = halfExtents.x
  let hy = halfExtents.y
  let hz = halfExtents.z
  node.points = @[
    # Front
    vec3(-hx, -hy,  hz), vec3( hx, -hy,  hz), vec3( hx,  hy,  hz), vec3(-hx,  hy,  hz),
    # Back
    vec3(-hx, -hy, -hz), vec3( hx, -hy, -hz), vec3( hx,  hy, -hz), vec3(-hx,  hy, -hz),
    # Top
    vec3(-hx,  hy,  hz), vec3( hx,  hy,  hz), vec3( hx,  hy, -hz), vec3(-hx,  hy, -hz),
    # Bottom
    vec3(-hx, -hy,  hz), vec3( hx, -hy,  hz), vec3( hx, -hy, -hz), vec3(-hx, -hy, -hz),
    # Left
    vec3(-hx, -hy, -hz), vec3(-hx, -hy,  hz), vec3(-hx,  hy,  hz), vec3(-hx,  hy, -hz),
    # Right
    vec3( hx, -hy, -hz), vec3( hx, -hy,  hz), vec3( hx,  hy,  hz), vec3( hx,  hy, -hz),
  ]
  node.normals = @[
    # Front
    vec3(0, 0, 1), vec3(0, 0, 1), vec3(0, 0, 1), vec3(0, 0, 1),
    # Back
    vec3(0, 0, -1), vec3(0, 0, -1), vec3(0, 0, -1), vec3(0, 0, -1),
    # Top
    vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 1, 0),
    # Bottom
    vec3(0, -1, 0), vec3(0, -1, 0), vec3(0, -1, 0), vec3(0, -1, 0),
    # Left
    vec3(-1, 0, 0), vec3(-1, 0, 0), vec3(-1, 0, 0), vec3(-1, 0, 0),
    # Right
    vec3(1, 0, 0), vec3(1, 0, 0), vec3(1, 0, 0), vec3(1, 0, 0),
  ]
  node.indices16 = @[]
  for i in 0 ..< 6:
    let offset = i.uint16 * 4
    if i in [0, 2, 4]:
      node.indices16.add([offset + 0, offset + 1, offset + 2, offset + 0, offset + 2, offset + 3])
    else:
      node.indices16.add([offset + 0, offset + 2, offset + 1, offset + 0, offset + 3, offset + 2])

  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len: node.colors[i] = rgbx(255, 100, 100, 255)

  node.visible = true
  node.pos = vec3(0, 2, 0) # Hang it in the air
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  return node

proc createChairNode(): Node =
  let chair = Node()
  chair.name = "Chair"
  chair.visible = true
  chair.pos = vec3(0, 0, 0)
  chair.rot = quat(0, 0, 0, 1)
  chair.scale = vec3(1, 1, 1)

  let seat = createBoxNode(vec3(0.6, 0.08, 0.6))
  seat.name = "Seat"
  seat.pos = vec3(0, 0.6, 0)
  for i in 0 ..< seat.colors.len: seat.colors[i] = rgbx(180, 140, 100, 255)

  let back = createBoxNode(vec3(0.6, 0.6, 0.08))
  back.name = "Back"
  back.pos = vec3(0, 1.28, -0.52)
  for i in 0 ..< back.colors.len: back.colors[i] = rgbx(160, 120, 90, 255)

  let legOffsets = [
    vec3(0.52, 0.02, 0.52),
    vec3(-0.52, 0.02, 0.52),
    vec3(0.52, 0.02, -0.52),
    vec3(-0.52, 0.02, -0.52)
  ]
  for offset in legOffsets:
    let leg = createBoxNode(vec3(0.08, 0.5, 0.08))
    leg.name = "Leg"
    leg.pos = offset
    for i in 0 ..< leg.colors.len: leg.colors[i] = rgbx(120, 90, 60, 255)
    chair.nodes.add(leg)

  chair.nodes.add(seat)
  chair.nodes.add(back)
  return chair

proc createSphereNode(radius: float32): Node =
  let node = newMeshNode("Sphere")
  node.name = "Sphere"
  let segments = 16
  let rings = 16
  for i in 0 .. rings:
    let phi = PI * i.float32 / rings.float32
    for j in 0 .. segments:
      let theta = 2.0f * PI * j.float32 / segments.float32
      let x = radius * sin(phi) * cos(theta)
      let y = radius * cos(phi)
      let z = radius * sin(phi) * sin(theta)
      node.points.add(vec3(x, y, z))
      node.normals.add(vec3(x, y, z).normalize())
      node.uvs.add(vec2(j.float32 / segments.float32, i.float32 / rings.float32))

  for i in 0 ..< rings:
    for j in 0 ..< segments:
      let first = (i * (segments + 1) + j).uint16
      let second = (first + segments.uint16 + 1).uint16
      node.indices16.add([first, second, first + 1, second, second + 1, first + 1])

  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len: node.colors[i] = rgbx(100, 255, 100, 255)

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  return node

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
    node.points.add(vec3(rb * ct, -halfHeight, rb * st))
    node.points.add(vec3(rt * ct,  halfHeight, rt * st))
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
  let bottomCenterIdx = node.points.len.uint16
  node.points.add(vec3(0, -halfHeight, 0))
  node.normals.add(vec3(0, -1, 0))
  node.uvs.add(vec2(0.5, 0.5))

  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    let x = bottomRadius * cos(theta)
    let z = bottomRadius * sin(theta)
    node.points.add(vec3(x, -halfHeight, z))
    node.normals.add(vec3(0, -1, 0))
    node.uvs.add(vec2(0.5 + x / (2 * bottomRadius), 0.5 + z / (2 * bottomRadius)))

  for i in 0 ..< segments:
    let a = bottomCenterIdx
    let b = (bottomCenterIdx + 1 + ((i + 1).uint16 mod segments.uint16)).uint16
    let c = (bottomCenterIdx + 1 + i.uint16).uint16
    node.indices16.add([a, c, b])

  # top cap
  let topCenterIdx = node.points.len.uint16
  node.points.add(vec3(0, halfHeight, 0))
  node.normals.add(vec3(0, 1, 0))
  node.uvs.add(vec2(0.5, 0.5))

  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    let x = topRadius * cos(theta)
    let z = topRadius * sin(theta)
    node.points.add(vec3(x, halfHeight, z))
    node.normals.add(vec3(0, 1, 0))
    node.uvs.add(vec2(0.5 + x / (2 * topRadius), 0.5 + z / (2 * topRadius)))

  for i in 0 ..< segments:
    let a = topCenterIdx
    let b = (topCenterIdx + 1 + i.uint16).uint16
    let c = (topCenterIdx + 1 + ((i + 1).uint16 mod segments.uint16)).uint16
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

proc createCapsuleNode(radius, halfHeight: float32, segments: int = 24, capRings: int = 12): Node =
  ## Generates a capsule aligned on Y with cylindrical middle and hemispherical caps.
  let node = newMeshNode("Capsule")
  node.name = "Capsule"

  # Side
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

  # Top cap: from 0..capRings (hemisphere)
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
      node.uvs.add(vec2(i.float32 / segments.float32, 0.5 + (r.float32 / (2 * capRings.float32))))

  # top indices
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

  # Bottom cap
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
      node.uvs.add(vec2(i.float32 / segments.float32, 0.5 - (r.float32 / (2 * capRings.float32))))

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
  for i in 0 ..< node.points.len: node.colors[i] = rgbx(200, 255, 200, 255)

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  return node

proc createTaperedCapsuleNode(topRadius, bottomRadius, halfHeight: float32, segments: int = 24, capRings: int = 12): Node =
  ## Generates a tapered capsule aligned on Y.
  ## Note: Jolt's tapered capsule uses topRadius at negative Y and bottomRadius at positive Y.
  let node = newMeshNode("TaperedCapsule")
  node.name = "TaperedCapsule"

  # Side (linearly lerped radius along Y)
  for i in 0 .. segments:
    let theta = 2.0f * PI * i.float32 / segments.float32
    let ct = cos(theta)
    let st = sin(theta)
    let xTop = topRadius * ct
    let zTop = topRadius * st
    let xBot = bottomRadius * ct
    let zBot = bottomRadius * st
    node.points.add(vec3(xTop, -halfHeight, zTop))
    node.points.add(vec3(xBot,  halfHeight, zBot))
    let nrmTop = vec3(xTop, 0, zTop).normalize()
    let nrmBot = vec3(xBot, 0, zBot).normalize()
    node.normals.add(nrmTop)
    node.normals.add(nrmBot)
    node.uvs.add(vec2(i.float32 / segments.float32, 0))
    node.uvs.add(vec2(i.float32 / segments.float32, 1))

  for i in 0 ..< segments:
    let base = (i * 2).uint16
    let next = ((i + 1) * 2).uint16
    node.indices16.add([base, base + 1, next])
    node.indices16.add([next, base + 1, next + 1])

  # Top cap (negative Y, topRadius)
  let topStart = node.points.len
  for r in 0 .. capRings:
    let phi = (PI / 2) * r.float32 / capRings.float32
    let y = -halfHeight - topRadius * sin(phi)
    let ringR = topRadius * cos(phi)
    for i in 0 .. segments:
      let theta = 2.0f * PI * i.float32 / segments.float32
      let x = ringR * cos(theta)
      let z = ringR * sin(theta)
      let p = vec3(x, y, z)
      node.points.add(p)
      node.normals.add((p - vec3(0, -halfHeight, 0)).normalize())
      node.uvs.add(vec2(i.float32 / segments.float32, 0.5 + (r.float32 / (2 * capRings.float32))))

  let topCols = segments + 1
  for r in 0 ..< capRings:
    for i in 0 ..< segments:
      let idx = topStart + r * topCols + i
      let a = idx.uint16
      let b = (idx + topCols).uint16
      let c = (idx + 1).uint16
      let d = (idx + topCols + 1).uint16
      node.indices16.add([a, c, b])
      node.indices16.add([c, d, b])

  # Bottom cap (positive Y, bottomRadius)
  let bottomStart = node.points.len
  for r in 0 .. capRings:
    let phi = (PI / 2) * r.float32 / capRings.float32
    let y = halfHeight + bottomRadius * sin(phi)
    let ringR = bottomRadius * cos(phi)
    for i in 0 .. segments:
      let theta = 2.0f * PI * i.float32 / segments.float32
      let x = ringR * cos(theta)
      let z = ringR * sin(theta)
      let p = vec3(x, y, z)
      node.points.add(p)
      node.normals.add((p - vec3(0, halfHeight, 0)).normalize())
      node.uvs.add(vec2(i.float32 / segments.float32, 0.5 - (r.float32 / (2 * capRings.float32))))

  let bottomCols = segments + 1
  for r in 0 ..< capRings:
    for i in 0 ..< segments:
      let idx = bottomStart + r * bottomCols + i
      let a = idx.uint16
      let b = (idx + bottomCols).uint16
      let c = (idx + 1).uint16
      let d = (idx + bottomCols + 1).uint16
      node.indices16.add([a, b, c])
      node.indices16.add([c, b, d])

  node.colors = newSeq[ColorRGBX](node.points.len)
  for i in 0 ..< node.points.len: node.colors[i] = rgbx(200, 220, 255, 255)

  node.visible = true
  node.pos = vec3(0, 0, 0)
  node.rot = quat(0, 0, 0, 1)
  node.scale = vec3(1, 1, 1)
  return node
proc loadAssets() =
  initUi()
  shader = compileShaderFiles(
    readFile("data/shaders/normal_quad.vert"),
    readFile("data/shaders/normal_quad.frag")
  )

  rootNode = Node()
  rootNode.name = "Root"
  rootNode.visible = true
  rootNode.baseVisible = true
  rootNode.pos = vec3(0, 0, 0)
  rootNode.rot = quat(0, 0, 0, 1)
  rootNode.scale = vec3(1, 1, 1)

  let floorHalfExtents = vec3(50.0, 1.0, 50.0)
  floorNode = createBoxNode(floorHalfExtents)
  rootNode.nodes.add(floorNode)

  forceNode = createTaperedCylinderNode(0.02f, 0.12f, 0.25f, 16)
  forceNode.name = "ForceIndicator"
  forceNode.visible = false
  rootNode.nodes.add(forceNode)

proc addBox(pos: Vec3, rot: Quat) =
  let boxNode = createBoxNode(vec3(0.5, 0.5, 0.5))
  boxNode.pos = pos
  boxNode.rot = rot
  visualNodes.add(boxNode)
  rootNode.nodes.add(boxNode)

  let shape = newBoxShape(vec3(0.5, 0.5, 0.5))
  let boxSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  boxSettings.friction = 0.6
  boxSettings.restitution = 0.1
  boxSettings.mass = spawnMass
  let boxId = bi.createAndAddBody(
    boxSettings,
    Activate
  )
  bodyIds.add(boxId)

proc addSphere(pos: Vec3, rot: Quat) =
  let sphereNode = createSphereNode(0.5)
  sphereNode.pos = pos
  sphereNode.rot = rot
  visualNodes.add(sphereNode)
  rootNode.nodes.add(sphereNode)

  let shape = newSphereShape(0.5)
  let sphereSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  sphereSettings.friction = 0.6
  sphereSettings.restitution = 0.8
  sphereSettings.mass = spawnMass
  let sphereId = bi.createAndAddBody(
    sphereSettings,
    Activate
  )
  bodyIds.add(sphereId)

proc addCylinder(pos: Vec3, rot: Quat, radius = 0.5f, halfHeight = 0.5f) =
  let cylNode = createCylinderNode(radius, halfHeight)
  cylNode.pos = pos
  cylNode.rot = rot
  visualNodes.add(cylNode)
  rootNode.nodes.add(cylNode)

  let shape = newCylinderShape(halfHeight, radius)
  let cylSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  cylSettings.friction = 0.6
  cylSettings.restitution = 0.6
  cylSettings.mass = spawnMass
  let cylId = bi.createAndAddBody(
    cylSettings,
    Activate
  )
  bodyIds.add(cylId)

proc addCapsule(pos: Vec3, rot: Quat, radius = 0.5f, halfHeight = 0.5f) =
  let capNode = createCapsuleNode(radius, halfHeight)
  capNode.name = "Capsule"
  capNode.pos = pos
  capNode.rot = rot
  visualNodes.add(capNode)
  rootNode.nodes.add(capNode)

  let shape = newCapsuleShape(halfHeight, radius)
  if shapeIsNil(shape): return
  let capSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  capSettings.friction = 0.6
  capSettings.restitution = 0.6
  capSettings.mass = spawnMass
  let capId = bi.createAndAddBody(
    capSettings,
    Activate
  )
  bodyIds.add(capId)

proc addTaperedCapsule(pos: Vec3, rot: Quat, topRadius = 0.5f, bottomRadius = 0.35f, halfHeight = 0.5f) =
  let tapNode = createTaperedCapsuleNode(topRadius, bottomRadius, halfHeight)
  tapNode.name = "TaperedCapsule"
  tapNode.pos = pos
  tapNode.rot = rot
  visualNodes.add(tapNode)
  rootNode.nodes.add(tapNode)

  let shape = newTaperedCapsuleShape(halfHeight, topRadius, bottomRadius)
  if shapeIsNil(shape): return
  let tapSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  tapSettings.friction = 0.6
  tapSettings.restitution = 0.6
  tapSettings.mass = spawnMass
  let tapId = bi.createAndAddBody(
    tapSettings,
    Activate
  )
  bodyIds.add(tapId)

proc addTaperedCylinder(pos: Vec3, rot: Quat, topRadius = 0.5f, bottomRadius = 0.05f, halfHeight = 0.5f) =
  let tapcNode = createTaperedCylinderNode(topRadius, bottomRadius, halfHeight)
  tapcNode.name = "TaperedCylinder"
  tapcNode.pos = pos
  tapcNode.rot = rot
  visualNodes.add(tapcNode)
  rootNode.nodes.add(tapcNode)

  let shape = newTaperedCylinderShape(halfHeight, topRadius, bottomRadius)
  if shapeIsNil(shape): return
  let tapcSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  tapcSettings.friction = 0.6
  tapcSettings.restitution = 0.6
  tapcSettings.mass = spawnMass
  let tapcId = bi.createAndAddBody(
    tapcSettings,
    Activate
  )
  bodyIds.add(tapcId)

proc addChair(pos: Vec3, rot: Quat) =
  let chairNode = createChairNode()
  chairNode.pos = pos
  chairNode.rot = rot
  visualNodes.add(chairNode)
  rootNode.nodes.add(chairNode)

  let shape = newChairShape()
  if shapeIsNil(shape): return
  let chairSettings = newBodyCreationSettings(
    shape,
    pos,
    rot,
    Dynamic,
    AllLayers
  )
  chairSettings.friction = 0.8
  chairSettings.restitution = 0.15
  chairSettings.mass = spawnMass
  let chairId = bi.createAndAddBody(
    chairSettings,
    Activate
  )
  bodyIds.add(chairId)

proc randomSpawnPose(): (Vec3, Quat) =
  let pos = vec3(rand(-2.0..2.0), 5.0 + rand(5.0), rand(-2.0..2.0))
  let rot = fromAxisAngle(vec3(rand(1.0), rand(1.0), rand(1.0)).normalize(), rand(360.0).degToRad)
  (pos, rot)

proc spawnSelection(kind: string) =
  let (pos, rot) = randomSpawnPose()
  case kind
  of "Box": addBox(pos, rot)
  of "Sphere": addSphere(pos, rot)
  of "Cylinder": addCylinder(pos, rot)
  of "Capsule": addCapsule(pos, rot)
  of "TaperedCapsule": addTaperedCapsule(pos, rot)
  of "TaperedCylinder": addTaperedCylinder(pos, rot)
  of "Chair": addChair(pos, rot)
  else: addBox(pos, rot)

proc initPhysics() =
  physics = newPhysicsSystem(
    maxBodies=1024,
    maxPairs=1024,
    maxConstraints=1024,
  )

  bi = physics.bodyInterface

  # Create terrain heightfield
  terrainSamples = buildTerrainSamples(terrainSampleCount, terrainSize, terrainHeight)
  let spacing = terrainSize / (terrainSampleCount.float32 - 1)
  let hfOffset = vec3(-terrainSize * 0.5f, 0.0f, -terrainSize * 0.5f)
  let hfScale = vec3(spacing, 1.0f, spacing)
  let floorShape = newHeightFieldShape(unsafeAddr terrainSamples[0], terrainSampleCount, hfOffset, hfScale)
  let floorSettings = newBodyCreationSettings(
    floorShape,
    vec3(0.0, 0.0, 0.0),
    quat(0, 0, 0, 1),
    Static,
    AllLayers
  )

  floorId = bi.createAndAddBody(
    floorSettings,
    DontActivate
  )

  # Visual terrain
  terrainNode = createTerrainNode(terrainSamples, terrainSampleCount, terrainSize)
  rootNode.nodes.add(terrainNode)

  # Add initial box
  initialRotation = fromAxisAngle(vec3(1.0, 0.0, 0.0), 30.0.degToRad)
  addBox(vec3(0.0, 5.0, 0.0), initialRotation)


window.onFrame = proc() =
  measureStart("onFrame")
  if not loaded:
    loaded = true
    loadAssets()
    initPhysics()

  let dt = 1.0 / 60.0
  # Apply flying input as forces on the first object.
  if bodyIds.len > 0:
    let controlledId = bodyIds[0]
    let pos64 = bi.getPosition(controlledId)

    var input = vec3(0, 0, 0)
    if window.buttonDown[KeyW]: input.z -= 1
    if window.buttonDown[KeyS]: input.z += 1
    if window.buttonDown[KeyA]: input.x -= 1
    if window.buttonDown[KeyD]: input.x += 1
    if window.buttonDown[KeyF]: input.y += 100
    if window.buttonDown[KeyR]: input.y -= 100

    if input.length > 0.0001:
      let totalForce = input * 200.0f
      let rot = bi.getRotation(controlledId)
      let worldForce = rotateVec(rot, totalForce)
      let contact = pos64 + rotateVec(rot, vec3(0, -0.6, 0)).toRVec3
      bi.addForceAtPosition(controlledId, worldForce, contact)

      let dir = worldForce.normalize()
      let base = vec3(0, 1, 0)
      let dotv = clamp(base.dot(dir), -1.0f, 1.0f)
      let angle = arccos(dotv)
      let axis = base.cross(dir)
      let indicatorRot =
        if axis.length < 1e-5:
          if dotv > 0: quat(0, 0, 0, 1)
          else: fromAxisAngle(vec3(1, 0, 0), PI)
        else:
          fromAxisAngle(axis.normalize(), angle)

      let lenScale = 0.5f + min(totalForce.length * 0.001f, 2.0f)
      forceNode.visible = true
      forceNode.pos = vec3(contact.x.float32, contact.y.float32, contact.z.float32)
      forceNode.rot = indicatorRot
      forceNode.scale = vec3(1, lenScale, 1)
    else:
      forceNode.visible = false
  else:
    forceNode.visible = false

  physics.update(dt, 1)


  # Camera controls
  measureStart("controls")
  if window.buttonDown[MouseMiddle] or (window.buttonDown[MouseLeft] and window.buttonDown[KeyLeftSuper]):
    let rot = 300.0f
    camRotation = rotateY(window.mouseDelta.x.float32 / rot) * camRotation
    camRotation = rotateX(window.mouseDelta.y.float32 / rot) * camRotation

  let a = 0.20
  if window.scrollDelta.y > 0: camDolly *= 1 - a
  if window.scrollDelta.y < 0: camDolly *= 1 + a

  var cameraMat = translate(vec3(0, 0, -camDolly)) * camRotation * translate(-camCenter)

  aspectRatio = window.size.x.float32 / window.size.y.float32
  proj = perspective(45f, aspectRatio, 0.1, 2000)
  measureEnd("controls")

  measureStart("prepareFrame")
  glClearColor(0.1, 0.1, 0.1, 1)
  glClear(GL_DEPTH_BUFFER_BIT or GL_COLOR_BUFFER_BIT)

  glEnable(GL_MULTISAMPLE)
  glCullFace(GL_BACK)
  glFrontFace(GL_CCW)
  glEnable(GL_CULL_FACE)
  glEnable(GL_DEPTH_TEST)
  glDepthMask(GL_TRUE)
  measureEnd("prepareFrame")

  measureStart("drawNodes")
  glUseProgram(shader)
  glUniform4f(glGetUniformLocation(shader, "tint"), 1, 1, 1, 1)
  glUniform1i(glGetUniformLocation(shader, "flatNormal"), 1)
  glUniform1i(glGetUniformLocation(shader, "normalColoring"), 1)

  # Update boxes from physics
  let floorPos = bi.getPosition(floorId)
  let floorRot = bi.getRotation(floorId)
  terrainNode.pos = vec3(floorPos.x.float32, floorPos.y.float32, floorPos.z.float32)
  terrainNode.rot = floorRot
  floorNode.visible = false

  for i in 0 ..< bodyIds.len:
    let pos = bi.getPosition(bodyIds[i])
    let rot = bi.getRotation(bodyIds[i])
    visualNodes[i].pos = vec3(pos.x.float32, pos.y.float32, pos.z.float32)
    visualNodes[i].rot = rot

  # Draw root node (draws all children)
  rootNode.draw(
    shader,
    mat4(),
    cameraMat,
    proj,
    color(1, 1, 1, 1)
  )
  measureEnd("drawNodes")

  measureStart("drawUi")
  sk.beginUI(window, window.size)
  subWindow("Physics Example", showSilkyWindow):
    text("Falling Objects")
    text(&"Dolly: {camDolly:0.2f}")
    text(&"Objects: {bodyIds.len}")
    text(&"Spawn mass: {spawnMass:0.2f}")
    scrubber("spawnMass", spawnMass, 0.05f, 50.0f)
    text("Object to spawn:")
    dropDown(spawnObject, ["Box", "Sphere", "Cylinder", "Capsule", "TaperedCapsule", "TaperedCylinder", "Chair"])
    button("Spawn"):
      spawnSelection(spawnObject)
    button("Reset Objects"):
      for i in 0 ..< bodyIds.len:
        let pos = vec3(rand(-2.0..2.0), 5.0 + rand(5.0), rand(-2.0..2.0))
        let rot = fromAxisAngle(vec3(rand(1.0), rand(1.0), rand(1.0)).normalize(), rand(360.0).degToRad)
        bi.setPosition(bodyIds[i], pos)
        bi.setRotation(bodyIds[i], rot)
        bi.setLinearAndAngularVelocity(bodyIds[i], vec3(0, 0, 0), vec3(0, 0, 0))
    button("Clear All"):
      for i in 0 ..< bodyIds.len:
        bi.removeBody(bodyIds[i])
        bi.destroyBody(bodyIds[i])
      bodyIds.setLen(0)
      visualNodes.setLen(0)
      # Keep the floor node.
      rootNode.nodes.setLen(1)

  glDisable(GL_DEPTH_TEST)
  glDisable(GL_CULL_FACE)
  sk.endUi()
  measureEnd("drawUi")

  measureStart("window.swapBuffers")
  window.swapBuffers()
  measureEnd("window.swapBuffers")
  measureEnd("onFrame")

while not window.closeRequested:
  pollEvents()
