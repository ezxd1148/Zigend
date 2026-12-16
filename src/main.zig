const std = @import("std");
const builtin = @import("builtin");
const stdx = @import("stdx");
const t = @import("terminal.zig");

const server = @import("server.zig");
const Config = @import("cli.zig");

const Error = error{
    MissingPortValue,
    MissingHostValue,
};

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    const args = try init.minimal.args.toSlice(allocator);
    defer allocator.free(args);
    var config = Config.Config{};

    const buffer = try allocator.alloc(u8, 4096);
    const read_buf = try allocator.alloc(u8, 4096);
    const write_buf = try allocator.alloc(u8, 4096);
    defer allocator.free(buffer);
    defer allocator.free(write_buf);
    defer allocator.free(read_buf);

    var reader = std.Io.File.stdin().reader(io, read_buf);
    var writer = std.Io.File.stdout().writer(io, write_buf);

    var terminal = t.Terminal{
        .allocator = allocator,
        .reader = &reader.interface,
        .writer = &writer.interface,
    };

    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        const arg = args[i];

        //debug
        if (std.mem.eql(u8, arg, "-d") or std.mem.eql(u8, arg, "--debug")) {
            config.debug = true;
        }

        //port
        if (std.mem.eql(u8, arg, "-p") or std.mem.eql(u8, arg, "--port")) {
            i += 1;
            if (i >= args.len) {
                return Error.MissingPortValue;
            }
            config.port = try std.fmt.parseInt(u16, args[i], 10);
        }

        //host
        if (std.mem.eql(u8, arg, "--host")) {
            i += 1;
            if (i >= args.len) {
                return Error.MissingHostValue;
            }
            config.host = args[i];
        }

        //help
        if (std.mem.eql(u8, arg, "-h") or std.mem.eql(u8, arg, "--help")) {
            try terminal.print("{s}\n", .{Config.help_message});
            return;
        }
    }

    try server.init_server(config.host, config.port, &terminal, allocator, io);
}
