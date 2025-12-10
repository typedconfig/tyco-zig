const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const test_module = b.createModule(.{
        .root_source_file = b.path("src/test.zig"),
        .target = target,
        .optimize = optimize,
    });

    const test_step = b.addTest(.{
        .root_module = test_module,
    });
    test_step.addIncludePath(b.path("../tyco-c/include"));
    test_step.addLibraryPath(b.path("../tyco-c/build"));
    test_step.linkSystemLibrary("tyco_c");
    test_step.linkLibC();

    const run_tests = b.addRunArtifact(test_step);
    b.step("test", "Run Zig tyco tests").dependOn(&run_tests.step);
}
