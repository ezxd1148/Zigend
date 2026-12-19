const std = @import("std");
const builtin = @import("builtin");
const stdx = @import("stdx");
const t = @import("terminal.zig");

const server = @import("server.zig");
const config = @import("config.zig");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    const args = try init.minimal.args.toSlice(allocator);
    defer allocator.free(args);

    var read_buf: [4069]u8 = undefined;
    var write_buf: [4069]u8 = undefined;

    var reader = std.Io.File.stdin().reader(io, &read_buf);
    var writer = std.Io.File.stdout().writer(io, &write_buf);

    var terminal = t.Terminal{
        .allocator = allocator,
        .reader = &reader.interface,
        .writer = &writer.interface,
    };

    // check if null then return else just continue
    const conf = try config.init_config(&terminal, args) orelse return;
    try server.init_server(conf.host, conf.port, &terminal, allocator, io);
}
