const std = @import("std");
const t = @import("terminal.zig");
const http = std.http;
const router = @import("router.zig");
const config = @import("config.zig");
const tokenizers = @import("tokenizers.zig");

const max_file_size = 10 * 1024 * 1024; // 10 mb
const template_values = [_]tokenizers.Value{
    // command and what to switch at the value
    .{ .name = "docs.text", .value = "Hello, World!" },
};

pub fn init_server(conf: config.Config, terminal: *t.Terminal, allocator: std.mem.Allocator, io: std.Io) !void {
    const address = try std.Io.net.IpAddress.parse(conf.host, conf.port);

    var server = try address.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);

    var routes = try router.init_router(conf.templates_dir, conf.static_dir, allocator, io);
    defer router.deinit(&routes, allocator);

    try terminal.print("Starting server on http://{s}:{d}\n", .{ conf.host, conf.port });

    while (true) {
        const stream = server.accept(io) catch |err| {
            // error handling lol
            std.log.err("accept failed: {t}", .{err});
            continue;
        };

        const thread = std.Thread.spawn(.{ .allocator = allocator }, handle_connection, .{ stream, allocator, io, &routes }) catch |err| {
            std.log.err("spawn failed: {t}\n", .{err});
            stream.close(io);
            continue;
        };
        thread.detach();
    }
}

fn handle_connection(stream: std.Io.net.Stream, allocator: std.mem.Allocator, io: std.Io, routes: *const router.Routes) !void {
    defer stream.close(io);

    var read_buf: [4096]u8 = undefined;
    var write_buf: [4096]u8 = undefined;

    var reader = stream.reader(io, &read_buf);
    var writer = stream.writer(io, &write_buf);

    var server = std.http.Server.init(&reader.interface, &writer.interface);

    while (true) {
        var request = server.receiveHead() catch break;

        // this is for .GET
        // check if request.target is even inside the routes array

        if (request.head.method != .GET) {
            try request.respond("Method not allowed", .{
                .status = .method_not_allowed,
                .extra_headers = &.{.{ .name = "content-type", .value = "text/plain; charset=utf-8" }},
            });
            continue;
        }

        const target = request.head.target;
        const path_only = if (std.mem.indexOfScalar(u8, target, '?')) |q| target[0..q] else target;

        const route = find_route(routes, path_only) orelse {
            try request.respond("Not found", .{
                .status = .not_found,
                .extra_headers = &.{.{ .name = "content-type", .value = "text/plain; charset=utf-8" }},
            });
            continue;
        };

        const body = std.Io.Dir.cwd().readFileAlloc(io, route.path, allocator, .limited(max_file_size)) catch |err| switch (err) {
            error.FileNotFound => {
                try request.respond("Not found", .{ .status = .not_found }); // 404 support
                continue;
            },
            error.StreamTooLong => {
                // max file size is just 10mb
                try request.respond("File too large", .{ .status = .internal_server_error });
                continue;
            },
            else => {
                return err;
            },
        };
        defer allocator.free(body);

        if (route.kind == .templates) {
            const rendered = tokenizers.render(allocator, body, &template_values) catch |err| switch (err) {
                error.UnknownTag => {
                    try request.respond("Template error unkown tag", .{ .status = .internal_server_error });
                    continue;
                },
                error.UnclosedTag => {
                    try request.respond("Template error unclosed tag in line idk find it yourself", .{ .status = .internal_server_error });
                    continue;
                },
                error.OutOfMemory => {
                    return error.OutOfMemory;
                },
            };
            defer allocator.free(rendered);

            try request.respond(rendered, .{
                .extra_headers = &.{.{ .name = "content-type", .value = route.content_type }},
            });

            continue;
        }

        try request.respond(body, .{
            .extra_headers = &.{.{ .name = "content-type", .value = route.content_type }},
        });
    }
}

fn find_route(routes: *const router.Routes, target: []const u8) ?router.Route {
    const lookup = if (std.mem.eql(u8, target, "/")) "/index" else target;
    for (routes.items) |item| {
        if (std.mem.eql(u8, item.route, lookup)) return item;
    }
    return null;
}
