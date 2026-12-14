load("@bazel_skylib//rules:build_test.bzl", "build_test")
load("@rules_apple//apple:ios.bzl", "ios_application", "ios_ui_test", "ios_unit_test")
load("@rules_apple//apple:macos.bzl", "macos_unit_test")

# BUILD
load(
    "@rules_apple//apple/testing/default_runner:ios_xctestrun_runner.bzl",
    "ios_xctestrun_runner",
)
load("@rules_swift//swift:swift.bzl", "swift_library")

ios_xctestrun_runner(
    name = "leased_simulator_runner",
    clean_up_simulator_action = "@simulator_manager//:release_simulator",
    create_simulator_action = "@simulator_manager//:lease_simulator",
    device_type = "iPhone 17",
    reuse_simulator = False,
)

swift_library(
    name = "HelloAppLibrary",
    srcs = ["HelloApp.swift"],
)

ios_application(
    name = "HelloApp",
    bundle_id = "com.engflow.helloapp",
    families = [
        "iphone",
        "ipad",
    ],
    minimum_os_version = "26.0",
    deps = [":HelloAppLibrary"],
)

build_test(
    name = "HelloApp_build_test",
    targets = [
        ":HelloApp",
    ],
)

swift_library(
    name = "HelloTestLib",
    testonly = True,
    srcs = ["HelloTest.swift"],
)

ios_unit_test(
    name = "HelloTest",
    minimum_os_version = "26.0",
    runner = ":leased_simulator_runner",
    deps = [":HelloTestLib"],
)

swift_library(
    name = "HelloAppUITestLib",
    testonly = True,
    srcs = [
        "HelloAppUITest.swift",
    ],
    module_name = "HelloAppUITest",
)

ios_ui_test(
    name = "HelloAppUITest",
    minimum_os_version = "26.0",
    runner = ":leased_simulator_runner",
    test_host = ":HelloApp",
    deps = [":HelloAppUITestLib"],
)

macos_unit_test(
    name = "HelloMacTest",
    minimum_os_version = "14.0",
    tags = [
        "no-local-macos-ci",  # Mac local will fail (no console user)
    ],
    deps = [":HelloTestLib"],
)
