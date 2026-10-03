import std/math
import vmath
import ../src/jolty

let physics = newPhysicsSystem(16, 32, 32)
physics.setWorkerThreads(0)
physics.setGravity(vec3(0, -1.625, 0))
let bi = physics.bodyInterface
var vertices = @[-10f, 0, -10, 10, 0, -10, -10, 0, 10, 10, 0, 10]
var indices = @[0'u32, 2, 1, 1, 2, 3]
let mesh = newMeshShape(vertices[0].addr, 4, indices[0].addr, 6)
let floorSettings = newBodyCreationSettings(mesh,
  vec3(0, 0, 0), quat(0, 0, 0, 1), Static, AllLayers)
mesh.releaseShapeReference()
let ground = bi.createAndAddBody(floorSettings, DontActivate)
floorSettings.destroyBodyCreationSettings()
let settings = newBodyCreationSettings(newBoxShape(vec3(1, 1, 1)),
  vec3(0, 3, 0), quat(0, 0, 0, 1), Dynamic, AllLayers)
settings.mass = 100
let body = bi.createAndAddBody(settings, Activate)
settings.destroyBodyCreationSettings()
doAssert physics.setBodyMass(body, 50)
doAssert abs(physics.getBodyMass(body) - 50) < 0.001
doAssert not physics.setBodyMass(body, 0)
doAssert not physics.setBodyMass(body, NaN.float32)
doAssert not physics.setBodyMass(ground, 100)
doAssert not physics.bodiesInContact(body, ground)
var contacted = false
for i in 0 ..< 1200:
  physics.update(1.0/120, 1)
  contacted = contacted or physics.bodiesInContact(body, ground)
doAssert contacted
doAssert abs(bi.getPosition(body).y - 1) < 0.02
doAssert bi.getLinearVelocity(body).length < 0.01
for id in [body, ground]:
  bi.removeBody(id)
  bi.destroyBody(id)
physics.destroy()
echo "PASS mass mutation/rejection, single-thread update, contact and settings lifetime"
