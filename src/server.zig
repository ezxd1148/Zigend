const std = @import("std");
const t = @import("terminal.zig");
const http = std.http;
const router = @import("router.zig");

pub fn init_server(hostname: []const u8, port: u16, terminal: *t.Terminal, allocator: std.mem.Allocator, io: std.Io) !void {
    const address = try std.Io.net.IpAddress.parse(hostname, port);

    var server = try address.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);

    try terminal.print("Starting server on http://{s}:{d}\n", .{ hostname, port });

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

    // resolve route before looping

    var routes = try router.init_router(allocator, io);
    defer router.deinit(&routes, allocator, io);

    while (true) {
        var request = server.receiveHead() catch |err| switch (err) {
            error.HttpConnectionClosing => break,
            else => {
                break;
            },
        };

        // this is for .GET
        // check if request.target is even inside the routes array

        if (request.head.method == .GET) {
            const file = find_route(routes, request.head.target) orelse {
                continue; // debug
            };

            std.debug.print("{s}\n", .{file.route});

            const site = try fetch_site(file, allocator, io);
            defer allocator.free(site);

            try request.respond(site, .{});
        }

        // // route
        // if (request.head.method == .GET and std.mem.eql(u8, request.head.target, "/")) {
        //     // index file
        //     const site = try fetch_site("index.html", allocator, io);
        //     try request.respond(site, .{});
        // }
        //
        // if (request.head.method == .GET and std.mem.eql(u8, request.head.target, "/style.css")) {
        //     // I think this is not good practice, directory moving
        //     const site = try fetch_site("../static/style.css", allocator, io);
        //     try request.respond(site, .{});
        // }
    }
}

fn find_route(routes: router.Routes, target: []const u8) ?router.Route {
    for (routes.items) |item| {
        if (std.mem.eql(u8, target, "/")) {
            std.debug.print("target is root\n", .{});
            if (std.mem.eql(u8, item.route, "/index")) {
                std.debug.print("Index at /\n", .{});
                return item;
            }
        }

        std.debug.print("Comparing {s} with target: {s}\n", .{ item.route, target });

        if (std.mem.eql(u8, item.route, target)) {
            return item;
        }
    }
    return null;
}

fn fetch_site(file: router.Route, allocator: std.mem.Allocator, io: std.Io) ![]u8 {
    var read_buf: [4096]u8 = undefined;
    var buf: [4096]u8 = undefined;

    var reader = file.file.reader(io, &read_buf);
    const n = try reader.interface.readSliceShort(&buf);

    return allocator.dupe(u8, buf[0..n]);
}
