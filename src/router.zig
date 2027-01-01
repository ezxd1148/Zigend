const std = @import("std");
const builtin = @import("builtin");
const t = @import("terminal.zig");
const tokenizers = @import("tokenizers.zig");

pub const Route = struct {
    pub const Kind = enum {
        static,
        templates,
    };

    path: []const u8,
    route: []const u8,
    kind: Kind,
    content_type: []const u8,

    pub fn init(allocator: std.mem.Allocator, path: []const u8, route: []const u8, kind: Kind) !Route {
        const path_copy = try allocator.dupe(u8, path);
        errdefer allocator.free(path_copy); //free if there are any error tho

        const route_copy = try std.fmt.allocPrint(allocator, "/{s}", .{route});
        return .{
            .path = path_copy,
            .route = route_copy,
            .kind = kind,
            .content_type = content_type_for(path),
        };
    }
};

fn content_type_for(path: []const u8) []const u8 {
    const ext = std.fs.path.extension(path);
    if (std.mem.eql(u8, ext, ".ezml")) {
        return "text/html; charset=utf-8";
    }
    if (std.mem.eql(u8, ext, ".html")) {
        return "text/html; charset=utf-8";
    }
    if (std.mem.eql(u8, ext, ".css")) {
        return "text/css; charset=utf-8";
    }
    if (std.mem.eql(u8, ext, ".js")) {
        return "text/javascript; charset=utf-8";
    }
    if (std.mem.eql(u8, ext, ".ico")) {
        return "image/x-icon";
    }
    if (std.mem.eql(u8, ext, ".png")) {
        return "image/png";
    }
    if (std.mem.eql(u8, ext, ".svg")) {
        return "image/svg+xml";
    }
    return "application/octet-stream";
}

pub const Routes = std.ArrayList(Route);

fn add_dir_routes(routes: *Routes, allocator: std.mem.Allocator, io: std.Io, dir_path: []const u8, kind: Route.Kind) !void {
    var dir = try std.Io.Dir.cwd().openDir(io, dir_path, .{ .iterate = true });
    defer dir.close(io);

    var it = dir.iterate();
    while (try it.next(io)) |entry| {
        if (entry.kind != .file) {
            continue;
        }

        const ext = std.Io.Dir.path.extension(entry.name);
        if (kind == .templates and std.mem.eql(u8, ext, ".ezml")) {
            continue;
        }

        const full_path = try std.Io.Dir.path.join(allocator, &.{ dir_path, entry.name });
        defer allocator.free(full_path);

        const route_name = switch (kind) {
            .templates => std.Io.Dir.path.stem(entry.name),
            .static => entry.name,
        };

        try routes.append(allocator, try Route.init(allocator, full_path, route_name, kind));
    }
}

pub fn init_router(templates_dir: []const u8, static_dir: []const u8, allocator: std.mem.Allocator, io: std.Io) !Routes {
    var routes: Routes = .empty;
    errdefer {
        deinit(&routes, allocator);
    }

    try add_dir_routes(&routes, allocator, io, templates_dir, .templates);
    try add_dir_routes(&routes, allocator, io, static_dir, .static);
    return routes;
}

pub fn deinit(routes: *Routes, allocator: std.mem.Allocator) void {
    for (routes.items) |r| {
        allocator.free(r.path);
        allocator.free(r.route);
    }
    routes.deinit(allocator);
}
