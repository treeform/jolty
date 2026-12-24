## A car on a flat floor: it settles, pulls away, steers, brakes and reverses.
import std/math
import vmath
import ../src/jolty, ../src/jolty/vehicles

const Step = 1.0 / 120.0

proc run() =
  let physics = newPhysicsSystem(64, 256, 64)
  physics.setWorkerThreads(0)
  physics.setGravity(vec3(0, -9.81, 0))
  let bodies = physics.bodyInterface
  let floorSettings = newBodyCreationSettings(newBoxShape(vec3(2000, 1, 2000)), vec3(0, -1, 0), quat(0, 0, 0, 1), Static, AllLayers)
  floorSettings.friction = 1
  let floor = bodies.createAndAddBody(floorSettings, DontActivate)
  # Keep the mass low in the shell so the car resists rolling over.
  let shape = newBoxShape(vec3(0.9, 0.3, 2.1)).withCenterOfMass(vec3(0, -0.3, 0))
  let shell = newBodyCreationSettings(shape, vec3(0, 1, 0), quat(0, 0, 0, 1), Dynamic, AllLayers)
  shell.mass = 1200
  let car = bodies.createAndAddBody(shell, Activate)
  var wheels: seq[WheelSettings]
  for i in 0 .. 3:
    let side = if i mod 2 == 0: -0.8'f32 else: 0.8'f32
    var wheel = initWheel(vec3(side, 0, if i < 2: -1.3 else: 1.3))
    if i < 2: wheel.maxSteer = 0.55 else: wheel.handBrakeTorque = 4000
    wheels.add wheel
  var settings = initVehicle()
  settings.forward = [0'f32, 0, -1]
  let vehicle = physics.newVehicle(car, wheels, settings)

  proc ahead(): float32 = -bodies.getLinearVelocity(car).z
  proc drive(seconds: float, forward, right, brake, hand: float32) =
    for i in 0 ..< int(seconds / Step):
      vehicle.drive(forward, right, brake, hand)
      physics.update(Step, 1)

  drive(2, 0, 0, 0, 0)
  for i in 0 .. 3: doAssert vehicle.wheel(i).contact, "wheel " & $i & " rests on the floor"
  doAssert abs(ahead()) < 0.05
  drive(5, 1, 0, 0, 0)
  let fast = ahead()
  doAssert fast in 12'f32 .. 45'f32, "speed after five seconds: " & $fast
  doAssert vehicle.engine.gear >= 2
  let before = bodies.getPosition(car).x
  drive(0.8, 0.3, 0.5, 0, 0)
  doAssert vehicle.wheel(0).steer != 0
  doAssert bodies.getPosition(car).x > before + 0.3, "right input turns right"
  drive(6, 0, 0, 1, 0)
  let halted = length(bodies.getLinearVelocity(car))
  doAssert halted < 0.3, "brakes stop the car: " & $halted
  let turned = bodies.getRotation(car)
  doAssert abs(turned.x) + abs(turned.z) < 0.05, "still on its wheels"
  vehicle.reset()
  drive(3, -1, 0, 0, 0)
  doAssert vehicle.engine.gear == -1
  echo "0-5 s: ", round(fast * 3.6, 1), " km/h"

  vehicle.destroy()
  bodies.removeBody(car); bodies.destroyBody(car)
  bodies.removeBody(floor); bodies.destroyBody(floor)
  physics.destroy()

run()
run() # A second world must start cleanly.
echo "vehicles ok"
