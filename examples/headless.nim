import
  vmath,
  ../src/jolty

let physics = newPhysicsSystem(
  maxBodies = 1024,
  maxPairs = 1024,
  maxConstraints = 1024,
)

let bi = physics.bodyInterface

let floorShape = newBoxShape(vec3(50.0, 1.0, 50.0))
let floorSettings = newBodyCreationSettings(
  floorShape,
  vec3(0.0, -1.0, 0.0),
  quat(0, 0, 0, 1),
  Static,
  AllLayers
)
let floorId = bi.createAndAddBody(floorSettings, DontActivate)

let boxShape = newBoxShape(vec3(0.5, 0.5, 0.5))
let initialRotation = fromAxisAngle(vec3(1.0, 0.0, 0.0), 30.0.degToRad)
let boxSettings = newBodyCreationSettings(
  boxShape,
  vec3(0.0, 5.0, 0.0),
  initialRotation,
  Dynamic,
  AllLayers
)
boxSettings.friction = 0.6
boxSettings.restitution = 0.1
let boxId = bi.createAndAddBody(boxSettings, Activate)

let dt = 1.0 / 60.0
for i in 0 ..< 240:
  physics.update(dt, 1)
  let pos = bi.getPosition(boxId)
  let rot = bi.getRotation(boxId)
  echo "t=", i.float * dt, " y=", pos.y, " rot=", rot

bi.removeBody(boxId)
bi.destroyBody(boxId)
bi.removeBody(floorId)
bi.destroyBody(floorId)
physics.destroy()
