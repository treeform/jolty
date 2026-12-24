# jolty

Standalone Nim bindings for a vendored `JoltPhysics` checkout.

> **AI disclaimer: Much of this library was AI generated.**

## Layout

- `JoltPhysics/`: upstream Jolt source copied into the repo
- `cpp/`: the current C++ bridge copied from the working Polyspace experiment
- `src/jolty.nim`: Nim bindings that compile the bridge and Jolt sources with `nim cpp`
- `examples/`: migrated smoke and rendering demos

## Vehicles

`import jolty/vehicles` for cars and trucks with suspension, tyres, an engine,
gears and limited-slip differentials. See `tests/test_vehicles.nim`.

## Build

Use Nim's C++ backend:

```powershell
nim cpp -r examples/headless.nim
```

Run the regression test entrypoint with:

```powershell
nim cpp -r tests/tests.nim
```

Current examples:

- `examples/headless.nim`
- `examples/boxes.nim`
- `examples/staging_rocket.nim`
- `examples/character_controller.nim`

The heavier rendering examples currently compile against the same direct C++ integration model and expect the shader files under `data/shaders/`.

The examples use the copied `examples/data/` assets as the source of truth and write the generated shared Silky atlas to `tmp/atlas.png`.
