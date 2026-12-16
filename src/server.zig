const std = @import("std");
const t = @import("terminal.zig");
const http = std.http;
const router = @import("router.zig");

pub fn init_server(hostname: []const u8, port: u16, terminal: *t.Terminal, allocator: std.mem.Allocator, io: std.Io) !void {
    const address = try std.Io.net.IpAddress.parse(hostname, port);

    var server = try address.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);

    try terminal.print("Starting server on http://{s}:{d}", .{ hostname, port });

    while (true) {
        const stream = try server.accept(io);

        const thread = try std.Thread.spawn(.{ .allocator = allocator }, handle_connection, .{ stream, allocator, io });
        thread.detach();
    }
}

fn handle_connection(stream: std.Io.net.Stream, allocator: std.mem.Allocator, io: std.Io) !void {
    defer stream.close(io);

    const read_buf = try allocator.alloc(u8, 4096);
    const write_buf = try allocator.alloc(u8, 4096);
    defer allocator.free(read_buf);
    defer allocator.free(write_buf);

    var reader = stream.reader(io, read_buf);
    var writer = stream.writer(io, write_buf);

    var server = std.http.Server.init(&reader.interface, &writer.interface);

    while (true) {
        var request = server.receiveHead() catch |err| switch (err) {
            error.HttpConnectionClosing => break,
            else => {
                break;
            },
        };
        // route
        if (request.head.method == .GET and std.mem.eql(u8, request.head.target, "/")) {
            // index file
            const site = try fetch_site("index.html", allocator, io);
            try request.respond(site, .{});
        }

        if (request.head.method == .GET and std.mem.eql(u8, request.head.target, "/style.css")) {
            // I think this is not good practice, directory moving
            const site = try fetch_site("../static/style.css", allocator, io);
            try request.respond(site, .{});
        }
    }
}

fn fetch_site(filename: []const u8, allocator: std.mem.Allocator, io: std.Io) ![]u8 {
    const cwd = std.Io.Dir.cwd();
    const path = try cwd.openDir(io, "src/templates", .{});

    const site = try path.openFile(io, filename, .{ .mode = .read_only });

    var read_buf: [1024]u8 = undefined;
    var buf: [1024]u8 = undefined;

    var reader = site.reader(io, &read_buf);
    const n = try reader.interface.readSliceShort(&buf);

    return allocator.dupe(u8, buf[0..n]);
}
