import std/[os, osproc, strutils, unittest]

suite "api generator":
  test "generate_api emits cpp and nim bindings from Jolt headers":
    let projectRoot = currentSourcePath.parentDir().parentDir()
    let generatedNim = projectRoot / "src" / "jolty_generated.nim"
    let generatedCpp = projectRoot / "src" / "jolty_generated.cpp"

    let (genOutput, genExit) = execCmdEx("nim r tools\\generate_api.nim", workingDir = projectRoot)
    check genExit == 0
    check fileExists(generatedNim)
    check fileExists(generatedCpp)

    let nimText = readFile(generatedNim)
    let cppText = readFile(generatedCpp)

    check "generatedCppPath" in nimText
    check "{.emit: \"\"\"" in nimText
    check "BodyCreationSettingsData* = object" in nimText
    check "proc newPhysicsSystem*" in nimText
    check "proc newBoxShape*" in nimText
    check "nodecl" in nimText
    check "header: \"jolt.h\"" notin nimText

    check "Auto-generated from JoltPhysics headers" in cppText
    check "struct JoltMat44" in cppText
    check "static_assert(sizeof(JPH::Quat) == sizeof(JoltQuat)" in cppText
    check "#include \"jolt.h\"" notin cppText

    let beforeNim = nimText
    let beforeCpp = cppText
    let (_, genExit2) = execCmdEx("nim r tools\\generate_api.nim", workingDir = projectRoot)
    check genExit2 == 0
    check readFile(generatedNim) == beforeNim
    check readFile(generatedCpp) == beforeCpp

    let (checkOutput, checkExit) = execCmdEx("nim check src\\jolty_generated.nim", workingDir = projectRoot)
    check checkExit == 0

    if genExit != 0:
      checkpoint("generator output:\n" & genOutput)
    if checkExit != 0:
      checkpoint("nim check output:\n" & checkOutput)
