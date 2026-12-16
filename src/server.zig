const std = @import("std");
const t = @import("terminal.zig");
const http = std.http;

pub fn init_server(hostname: []const u8, port: u16, allocator: std.mem.Allocator, io: std.Io) !http.Server {
    const address = try std.Io.net.IpAddress.parse(hostname, port);

    var server = try address.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);

    while (true) {
        const stream = try server.accept(io);

        const thread = try std.Thread.spawn(.{ .allocator = allocator }, handle_connection, .{ stream, allocator, io });
        thread.detach();
    }
}

fn handle_connection(stream: std.Io.net.Stream, allocator: std.mem.Allocator, io: std.Io) !void {
    defer stream.close(io);

    var read_buf = try allocator.alloc(u8, 4096);
    var write_buf = try allocator.alloc(u8, 4096);

    var reader = stream.reader(io, &read_buf);
    var writer = stream.writer(io, &write_buf);

    var server = std.http.Server.init(&reader, &writer);

    while (true) {
        var request = server.receiveHead() catch |err| switch (err) {
            error.HttpConnectionClosing => break,
            else => {
                break;
            },
        };
    }
}
