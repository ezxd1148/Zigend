const std = @import("std");
const terminal = @import("terminal.zig");

const Error = error{
    MissingPortValue,
    MissingHostValue,
    MissingTemplatesValue,
    MissingStaticValue,
};

pub const Config = struct {
    debug: bool = false,
    port: u16 = 8080,
    host: []const u8 = "0.0.0.0",
    templates_dir: []const u8 = "src/templates",
    static_dir: []const u8 = "src/static",
};

pub const help_message: []const u8 =
    "Zigend: Simple Zig Framework for Web Development\n" ++
    "-d, --debug: Enable Debugging (default to false)\n" ++
    "-p, --port: Set port to listen to (default to 8080)\n" ++
    "-H, --host: Set host to listen to (default to 0.0.0.0)\n" ++
    "--set-templates: Set target directory of templates\n" ++
    "--set-static: Set target directory of static\n";

pub fn init_config(t: *terminal.Terminal, args: []const [:0]const u8) !?Config {
    var config: Config = .{};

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
            config.port = try std.fmt.parseInt(u16, args[i], 10) catch {
                // if port is not valid to be used or it catches any error when trying to use that port
                try t.print("Invalid port: {s}\n", .{args[i]});
                return null;
            };
        }

        //host
        if (std.mem.eql(u8, arg, "-H") or std.mem.eql(u8, arg, "--host")) {
            i += 1;
            if (i >= args.len) {
                return Error.MissingHostValue;
            }
            config.host = args[i];
        }

        //templates dir
        if (std.mem.eql(u8, arg, "--set-templates")) {
            i += 1;
            if (i >= args.len) {
                return Error.MissingTemplatesValue;
            }
            config.templates_dir = args[i];
        }

        //static dir
        if (std.mem.eql(u8, arg, "--set-static")) {
            i += 1;
            if (i >= args.len) {
                return Error.MissingStaticValue;
            }
            config.static_dir = args[i];
        }

        //help
        if (std.mem.eql(u8, arg, "-h") or std.mem.eql(u8, arg, "--help")) {
            try t.print("{s}\n", .{help_message});
            return null;
        }
    }

    return config;
}
