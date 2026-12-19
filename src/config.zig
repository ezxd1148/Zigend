const cli = @import("cli.zig");
const std = @import("std");
const terminal = @import("terminal.zig");

const Error = error{
    MissingPortValue,
    MissingHostValue,
};

pub fn init_config(t: *terminal.Terminal, args: []const [:0]const u8) !?cli.Config {
    var config: cli.Config = .{};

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
            try t.print("{s}\n", .{cli.help_message});
            return null;
        }
    }

    return config;
}
