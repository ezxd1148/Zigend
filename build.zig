const std = @import("std");

const targets = [_]std.Target.Query{
    .{ .cpu_arch = .x86_64, .os_tag = .linux, .abi = .gnu },
    .{ .cpu_arch = .aarch64, .os_tag = .linux, .abi = .gnu },
    .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu },
    .{ .cpu_arch = .aarch64, .os_tag = .windows, .abi = .gnu },
    .{ .cpu_arch = .x86_64, .os_tag = .macos },
    .{ .cpu_arch = .aarch64, .os_tag = .macos },
};

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});

    const user_target = b.option(
        []const u8,
        "target",
        "Build only a specific target triple (e.g., x86_64-windows-gnu)",
    );

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/tokenizers.zig"),
            .target = b.graph.host,
            .optimize = optimize,
        }),
    });
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&b.addRunArtifact(tests).step);

    for (targets) |query| {
        const resolved_target = b.resolveTargetQuery(query);
        const triple = query.zigTriple(b.allocator) catch @panic("OOM");

        if (user_target) |filter| {
            if (!std.mem.eql(u8, filter, triple)) continue;
        }

        const root_mod = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = resolved_target,
            .optimize = optimize,
        });

        // Includes both OS and architecture (e.g., zigCalculate-windows-x86_64.exe)
        const exe_name = b.fmt("Zigend-{s}-{s}", .{
            @tagName(query.os_tag.?),
            @tagName(query.cpu_arch.?),
        });

        const exe = b.addExecutable(.{
            .name = exe_name,
            .root_module = root_mod,
        });

        const install_step = b.addInstallArtifact(exe, .{
            .dest_dir = .{
                .override = .{
                    .custom = triple,
                },
            },
        });

        b.getInstallStep().dependOn(&install_step.step);
    }
}
