const std = @import("std");
const builtin = @import("builtin");
const t = @import("terminal.zig");

pub const Route = struct {
    pub const route_type = enum {
        static,
        templates,
    };

    file: std.Io.File,
    route: []const u8,
    file_type: route_type,

    pub fn init(file: std.Io.File, route: []const u8, file_type: route_type, allocator: std.mem.Allocator) !Route {
        return .{
            .file = file,
            .route = try std.fmt.allocPrint(allocator, "/{s}", .{route}),
            .file_type = file_type,
        };
    }
};

pub const Routes = std.ArrayList(Route);

pub fn init_router(allocator: std.mem.Allocator, io: std.Io) !Routes {
    var routes: Routes = .empty;
    errdefer {
        // clean up opened file so no headache
        for (routes.items) |entry| {
            entry.file.close(io);
            allocator.free(entry.route);
        }
        routes.deinit(allocator);
    }

    var templates = try std.Io.Dir.cwd().openDir(io, "src/templates/", .{ .iterate = true });
    defer templates.close(io);

    var static = try std.Io.Dir.cwd().openDir(io, "src/static/", .{ .iterate = true });
    defer static.close(io);

    var templates_iterate = templates.iterate();
    var static_iterate = static.iterate();

    while (try templates_iterate.next(io)) |entry| {
        if (entry.kind != .file) {
            continue; // we want only file nothing else
        }

        const file = try templates.openFile(io, entry.name, .{});
        errdefer file.close(io);

        const stem = std.Io.Dir.path.stem(entry.name);
        const route_copy = try allocator.dupe(u8, stem);
        defer allocator.free(route_copy);

        try routes.append(allocator, try Route.init(file, route_copy, .templates, allocator));
    }

    while (try static_iterate.next(io)) |entry| {
        if (entry.kind != .file) {
            continue; // we want only file nothing else
        }

        const file = try static.openFile(io, entry.name, .{});
        errdefer file.close(io);

        try routes.append(allocator, try Route.init(file, entry.name, .static, allocator));
    }

    return routes;
}

pub fn deinit(routes: *Routes, allocator: std.mem.Allocator, io: std.Io) void {
    for (routes.items) |r| {
        r.file.close(io);
        allocator.free(r.route);
    }
    routes.deinit(allocator);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;

    var routes = try init_router(allocator, io);
    defer deinit(&routes, allocator, io);

    for (routes.items) |value| {
        std.debug.print("{s}\n", .{value.route});
    }
}
