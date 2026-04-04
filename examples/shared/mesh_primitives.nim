import
  opengl,
  vmath,
  gltf/common

proc ensurePrimaryPrimitive*(node: Node): var Primitive =
  ## Lazily creates a primary primitive for procedural mesh builders.
  if node.mesh == nil:
    node.mesh = Mesh(name: node.name)
  if node.mesh.primitives.len == 0:
    node.mesh.primitives.add Primitive(mode: GL_TRIANGLES)
  result = node.mesh.primitives[0]

proc newMeshNode*(name = "", mode = GL_TRIANGLES): Node =
  Node(
    name: name,
    visible: true,
    pos: vec3(0, 0, 0),
    rot: quat(0, 0, 0, 1),
    scale: vec3(1, 1, 1),
    baseVisible: true,
    basePos: vec3(0, 0, 0),
    baseRot: quat(0, 0, 0, 1),
    baseScale: vec3(1, 1, 1),
    mesh: Mesh(name: name, primitives: @[Primitive(mode: mode)])
  )

template points*(node: Node): untyped = node.ensurePrimaryPrimitive.points
template `points=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.points = value

template uvs*(node: Node): untyped = node.ensurePrimaryPrimitive.uvs
template `uvs=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.uvs = value

template normals*(node: Node): untyped = node.ensurePrimaryPrimitive.normals
template `normals=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.normals = value

template tangents*(node: Node): untyped = node.ensurePrimaryPrimitive.tangents
template `tangents=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.tangents = value

template colors*(node: Node): untyped = node.ensurePrimaryPrimitive.colors
template `colors=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.colors = value

template indices16*(node: Node): untyped = node.ensurePrimaryPrimitive.indices16
template `indices16=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.indices16 = value

template indices32*(node: Node): untyped = node.ensurePrimaryPrimitive.indices32
template `indices32=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.indices32 = value

template material*(node: Node): untyped = node.ensurePrimaryPrimitive.material
template `material=`*(node: Node, value: untyped) =
  node.ensurePrimaryPrimitive.material = value
