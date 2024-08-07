const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    var dir = std.fs.openDirAbsolute(b.path("src/").getPath(b), .{ .iterate = true }) catch @panic("fs error");
    defer dir.close();

    var it = dir.iterate();
    while (it.next() catch @panic("fs error")) |entry| {
        const ZIG_EXT = ".zig";
        if (entry.kind == .file and std.mem.endsWith(u8, entry.name, ZIG_EXT)) {
            const path = std.fmt.allocPrint(b.allocator, "src/{s}", .{entry.name}) catch @panic("OOM");
            defer b.allocator.free(path);
            const name = entry.name[0..(entry.name.len - ZIG_EXT.len)];
            const exe = b.addExecutable(.{
                .name = name,
                .root_source_file = b.path(path),
                .target = target,
                .optimize = optimize,
            });

            const install_exe = b.addInstallArtifact(exe, .{});
            b.getInstallStep().dependOn(&install_exe.step);

            const run_cmd = b.addRunArtifact(exe);

            // run from the installation directory
            run_cmd.step.dependOn(&install_exe.step);

            // pass args through
            if (b.args) |args| {
                run_cmd.addArgs(args);
            }

            const step_name = std.fmt.allocPrint(b.allocator, "run {s}", .{name}) catch @panic("OOM");
            defer b.allocator.free(step_name);
            const step_desc = std.fmt.allocPrint(b.allocator, "Run {s}", .{entry.name}) catch @panic("OOM");
            defer b.allocator.free(step_desc);
            const run_step = b.step(step_name, step_desc);
            run_step.dependOn(&run_cmd.step);
        }
    }
}
