const std = @import("std");
const builtin = @import("builtin");
const stdx = @import("stdx");
const t = @import("terminal.zig");

const server = @import("server.zig");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    const buffer = try allocator.alloc(u8, 4096);
    const read_buf = try allocator.alloc(u8, 4096);
    const write_buf = try allocator.alloc(u8, 4096);
    defer allocator.free(buffer);
    defer allocator.free(write_buf);
    defer allocator.free(read_buf);

    // var reader = std.Io.File.stdin().reader(io, read_buf);
    // var writer = std.Io.File.stdout().writer(io, write_buf);

    // var terminal = t.Terminal{
    //     .allocator = allocator,
    //     .reader = &reader.interface,
    //     .writer = &writer.interface,
    // };

    try server.init_server("0.0.0.0", 8080, allocator, io);
}
