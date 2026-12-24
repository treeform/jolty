## Cars and trucks: suspension, tyres, engine, gearbox and differentials.
##
## The wheels hang from an ordinary dynamic body. List them in left and right
## pairs, front axle first.
import vmath
import ../jolty

const vehiclesCpp = currentSourcePath()[0 ..^ 5] & ".cpp"
{.compile: vehiclesCpp.}

const MaxGears* = 8

type
  WheelSettings* {.bycopy.} = object
    ## Field order matches JoltyWheel in vehicles.cpp.
    position*: array[3, float32]  ## Top of the suspension, relative to the body.
    radius*, width*: float32
    suspensionMin*, suspensionMax*: float32 ## Metres below `position`.
    frequency*, damping*: float32 ## Spring rate in Hz and damping ratio.
    maxSteer*: float32            ## Radians. Zero for a fixed wheel.
    brakeTorque*, handBrakeTorque*: float32 ## Newton metres.
    forwardGrip*, sideGrip*: float32 ## Multiply Jolt's tyre curves.
    inertia*: float32
  VehicleSettings* {.bycopy.} = object
    ## Field order matches JoltyVehicle in vehicles.cpp.
    forward*, up*: array[3, float32]
    maxTorque*, minRpm*, maxRpm*, engineInertia*: float32
    shiftUpRpm*, shiftDownRpm*, switchTime*, clutchStrength*: float32
    finalDrive*, reverseRatio*, limitedSlip*: float32
    frontTorque*: float32         ## Share of the engine sent to the front axle.
    antiRoll*: float32            ## Stiffness in N/m. Zero leaves the bars out.
    maxPitchRoll*: float32        ## Radians from upright. Pi never holds it back.
    slideGrip*: float32           ## Side grip kept by a locked or spinning tyre, 0 to 1.
    gearCount*: int32
    gears*: array[MaxGears, float32]
  Vehicle* = distinct pointer
  EngineState* = object
    rpm*: float32
    gear*: int ## -1 reverse, 0 neutral
    clutch*: float32
    shifting*: bool
  WheelState* = object
    suspension*, steer*, angle*, spin*: float32
    contact*: bool
    forwardSlip*, sideSlip*: float32
    impulse*: float32

proc initWheel*(position: Vec3, radius = 0.32'f32, width = 0.2'f32): WheelSettings =
  WheelSettings(position: [position.x, position.y, position.z], radius: radius, width: width,
    suspensionMin: 0.15, suspensionMax: 0.4, frequency: 1.6, damping: 0.6,
    brakeTorque: 1500, forwardGrip: 1, sideGrip: 1, inertia: 0.9)

proc initVehicle*(gears: openArray[float32] = [2.66'f32, 1.78, 1.3, 1.0, 0.74]): VehicleSettings =
  if gears.len notin 1 .. MaxGears: raise newException(ValueError, "A gearbox has 1 to 8 gears")
  result = VehicleSettings(forward: [0'f32, 0, 1], up: [0'f32, 1, 0],
    maxTorque: 400, minRpm: 1000, maxRpm: 6500, engineInertia: 0.5,
    shiftUpRpm: 5500, shiftDownRpm: 2500, switchTime: 0.25, clutchStrength: 10,
    finalDrive: 3.42, reverseRatio: 2.9, limitedSlip: 1.4, maxPitchRoll: PI.float32, slideGrip: 0.4,
    gearCount: gears.len.int32)
  for i, ratio in gears: result.gears[i] = ratio

proc newVehicle*(physics: PhysicsSystem, body: BodyID, wheels: openArray[WheelSettings],
    settings: VehicleSettings): Vehicle =
  proc raw(world, body: pointer, wheels: ptr WheelSettings, count: cint,
    settings: ptr VehicleSettings): pointer {.importc: "joltyNewVehicle", cdecl.}
  var list = @wheels
  var copy = settings
  if list.len < 2: raise newException(ValueError, "A vehicle needs at least one axle")
  let handle = raw(physics, body, list[0].addr, list.len.cint, copy.addr)
  if handle == nil: raise newException(ValueError, "A vehicle needs a dynamic body, paired wheels and 1 to 8 gears")
  Vehicle(handle)

proc destroy*(vehicle: Vehicle) =
  ## Call before destroying the body or the world.
  proc raw(vehicle: pointer) {.importc: "joltyDestroyVehicle", cdecl.}
  raw(vehicle.pointer)

proc drive*(vehicle: Vehicle, forward, right, brake, handBrake: float32) =
  ## Forward and right run from -1 to 1, the brakes from 0 to 1.
  proc raw(vehicle: pointer, forward, right, brake, handBrake: float32) {.importc: "joltyVehicleInput", cdecl.}
  raw(vehicle.pointer, forward, right, brake, handBrake)

proc reset*(vehicle: Vehicle) =
  ## Stop the engine and wheels after moving the body.
  proc raw(vehicle: pointer) {.importc: "joltyVehicleReset", cdecl.}
  raw(vehicle.pointer)

proc engine*(vehicle: Vehicle): EngineState =
  proc raw(vehicle: pointer, values: ptr float32) {.importc: "joltyVehicleEngine", cdecl.}
  var v: array[4, float32]
  raw(vehicle.pointer, v[0].addr)
  EngineState(rpm: v[0], gear: v[1].int, clutch: v[2], shifting: v[3] > 0)

proc wheel*(vehicle: Vehicle, index: int): WheelState =
  proc raw(vehicle: pointer, index: cint, values: ptr float32): cint {.importc: "joltyVehicleWheel", cdecl.}
  var v: array[8, float32]
  if raw(vehicle.pointer, index.cint, v[0].addr) == 0: raise newException(IndexDefect, "No wheel " & $index)
  WheelState(suspension: v[0], steer: v[1], angle: v[2], spin: v[3], contact: v[4] > 0,
    forwardSlip: v[5], sideSlip: v[6], impulse: v[7])
