# Jolt checks every step with assertions unless NDEBUG is set. They cost some
# thirty times the simulation itself.
when defined(release) or defined(danger):
  {.passC: "-DNDEBUG".}

include ./jolty_generated

proc releaseShapeReference*(shape: Shape) =
  ## Release the caller-owned reference returned by newMeshShape,
  ## newHeightFieldShape or compoundCreateShape after assigning it to an owner.
  ## Primitive constructors do not return an owned reference; don't call on those.
  proc raw(shape: Shape) {.importc: "ReleaseShapeReference", nodecl.}
  raw(shape)

proc destroyBodyCreationSettings*(settings: BodyCreationSettings) =
  ## Release the settings and their shape reference after creating the body.
  proc raw(settings: BodyCreationSettings) {.importc: "DestroyBodyCreationSettings", nodecl.}
  raw(settings)

proc setBodyMass*(physics: PhysicsSystem, body: BodyID, mass: float32): bool =
  ## Update a dynamic body's mass and inertia between simulation updates.
  proc raw(physics: PhysicsSystem, body: BodyID, mass: float32): cint {.importc: "SetBodyMass", nodecl.}
  raw(physics, body, mass) != 0

proc bodiesInContact*(physics: PhysicsSystem, a, b: BodyID): bool =
  ## Query actual contact pairs from the most recent physics update.
  proc raw(physics: PhysicsSystem, a, b: BodyID): cint {.importc: "WereBodiesInContact", nodecl.}
  raw(physics, a, b) != 0

proc inverseBodyInertia*(physics: PhysicsSystem, body: BodyID): Mat3 =
  ## World-space inverse inertia of a dynamic body. Invalid/static bodies fail.
  proc raw(physics: PhysicsSystem, body: BodyID, values: ptr float32): cint
    {.importc: "GetInverseBodyInertia", nodecl.}
  var values: array[9, float32]
  if raw(physics, body, addr values[0]) == 0:
    raise newException(ValueError, "Cannot read inertia of an invalid/static body")
  for column in 0..2:
    for row in 0..2: result[column, row] = values[column*3+row]

proc withCenterOfMass*(shape: Shape, center: Vec3): Shape =
  ## Preserve geometry while changing its center of mass. Returns one owned
  ## reference; release it after assigning to a body/settings. Retains the input.
  proc raw(shape: Shape, x, y, z: float32): Shape
    {.importc: "WithShapeCenterOfMass", nodecl.}
  raw(shape, center.x, center.y, center.z)

proc setWorkerThreads*(physics: PhysicsSystem, count: int) =
  ## Zero executes jobs on the calling thread, useful for small deterministic tests.
  proc raw(physics: PhysicsSystem, count: cint) {.importc: "SetWorkerThreads", nodecl.}
  raw(physics, max(0, count).cint)

proc joltQuatIdentityQuat*(): Quat =
  joltQuatIdentity().toVMathQuat

proc joltQuatRotationQuat*(axis: Vec3, angle: float32): Quat =
  joltQuatRotation(axis.x, axis.y, axis.z, angle).toVMathQuat

proc joltQuatMultiplyQuat*(a, b: Quat): Quat =
  joltQuatMultiply(a.x, a.y, a.z, a.w, b.x, b.y, b.z, b.w).toVMathQuat

proc joltQuatSlerpQuat*(a, b: Quat, t: float32): Quat =
  joltQuatSlerp(a.x, a.y, a.z, a.w, b.x, b.y, b.z, b.w, t).toVMathQuat

proc joltQuatFromToQuat*(fromDir, toDir: Vec3): Quat =
  joltQuatFromTo(fromDir.x, fromDir.y, fromDir.z, toDir.x, toDir.y, toDir.z).toVMathQuat

proc joltQuatInverseQuat*(q: Quat): Quat =
  joltQuatInverse(q.x, q.y, q.z, q.w).toVMathQuat

proc joltQuatRotateVec3Vec*(q: Quat, v: Vec3): Vec3 =
  joltQuatRotateVec3(q.x, q.y, q.z, q.w, v.x, v.y, v.z).toVec3

proc joltQuatGetAxisAngleVec*(q: Quat): Vec4 =
  joltQuatGetAxisAngle(q.x, q.y, q.z, q.w).toVec4

proc joltQuatGetEulerAnglesVec*(q: Quat): Vec3 =
  joltQuatGetEulerAngles(q.x, q.y, q.z, q.w).toVec3

proc joltVec3NormalizeVec*(v: Vec3): Vec3 =
  joltVec3Normalize(v.x, v.y, v.z).toVec3

proc joltVec3CrossVec*(a, b: Vec3): Vec3 =
  joltVec3Cross(a.x, a.y, a.z, b.x, b.y, b.z).toVec3

proc joltMat44IdentityMat*(): Mat4 =
  joltMat44Identity().toMat4

proc joltMat44FromMemoryMat*(
  m0, m1, m2, m3, m4, m5, m6, m7,
  m8, m9, m10, m11, m12, m13, m14, m15: float32
): Mat4 =
  joltMat44FromMemory(m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15).toMat4

proc joltMat44ScaleMat*(sx, sy, sz: float32): Mat4 =
  joltMat44Scale(sx, sy, sz).toMat4

proc joltMat44TranslationMat*(tx, ty, tz: float32): Mat4 =
  joltMat44Translation(tx, ty, tz).toMat4

proc joltMat44RotationXMat*(angle: float32): Mat4 =
  joltMat44RotationX(angle).toMat4

proc joltMat44RotationYMat*(angle: float32): Mat4 =
  joltMat44RotationY(angle).toMat4

proc joltMat44RotationZMat*(angle: float32): Mat4 =
  joltMat44RotationZ(angle).toMat4

proc joltMat44MultiplyMat*(a, b: Mat4): Mat4 =
  var ja = a.toJoltMat44
  var jb = b.toJoltMat44
  joltMat44Multiply(addr ja, addr jb).toMat4

proc joltMat44MultiplyVec3Vec*(m: Mat4, v: Vec3): Vec3 =
  var jm = m.toJoltMat44
  joltMat44MultiplyVec3(addr jm, v.x, v.y, v.z).toVec3

proc joltMat44MultiplyVec4Vec*(m: Mat4, v: Vec4): Vec4 =
  var jm = m.toJoltMat44
  joltMat44MultiplyVec4(addr jm, v.x, v.y, v.z, v.w).toVec4

proc joltMat44GetRotationSafeMat*(m: Mat4): Mat4 =
  var jm = m.toJoltMat44
  joltMat44GetRotationSafe(addr jm).toMat4

proc joltMat44GetQuaternionQuat*(m: Mat4): Quat =
  var jm = m.toJoltMat44
  joltMat44GetQuaternion(addr jm).toVMathQuat

proc joltMat44FromQuatMat*(q: Quat): Mat4 =
  let jq = q.toJoltQuat
  joltMat44FromQuat(jq.x, jq.y, jq.z, jq.w).toMat4

proc joltMat44GetValue*(m: Mat4, row, col: int32): float32 =
  var jm = m.toJoltMat44
  joltMat44Get(addr jm, row, col)

proc joltMat44PerspectiveMat*(fovy, aspect, nearPlane, farPlane: float32): Mat4 =
  joltMat44Perspective(fovy, aspect, nearPlane, farPlane).toMat4

proc joltMat44LookAtMat*(pos, target, up: Vec3): Mat4 =
  joltMat44LookAt(pos.x, pos.y, pos.z, target.x, target.y, target.z, up.x, up.y, up.z).toMat4

proc joltMat44InverseMat*(m: Mat4): Mat4 =
  var jm = m.toJoltMat44
  joltMat44Inverse(addr jm).toMat4
