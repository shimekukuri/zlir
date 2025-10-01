const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const dep_opt = .{ .target = target, .optimize = optimize };
    const vii_module = b.dependency("vii", dep_opt).module("vii");
    const clap_module = b.dependency("clap", dep_opt).module("clap");
    const zlir_cf_module = b.dependency("coldfusion_zlir", dep_opt).module("coldfusion_zlir");

    const zlir_module = b.addModule("zlir", .{ .root_source_file = b.path("src/zlir.zig"), .target = target, .imports = &.{ .{ .name = "vii", .module = vii_module }, .{ .name = "cf", .module = zlir_cf_module } } });

    const exe = b.addExecutable(.{
        .name = "zlir",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{ .{ .name = "zlir", .module = zlir_module }, .{ .name = "clap", .module = clap_module } },
        }),
    });

    b.installArtifact(exe);

    const run_step = b.step("run", "Run the app");
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const mod_tests = b.addTest(.{
        .root_module = zlir_module,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_exe_tests = b.addRunArtifact(exe_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
    test_step.dependOn(&run_exe_tests.step);
}
