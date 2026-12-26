const std = @import("std");
const builtin = @import("builtin");
const t = @import("terminal.zig");
const tokenizers = @import("tokenizers.zig");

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

fn find_ezml(templates: std.Io.Dir, allocator: std.mem.Allocator, io: std.Io) ![]std.Io.File {

    // copy a .ezml file, scan it then output a .html file that we will serve
    var ezml_files: std.ArrayList(std.Io.File) = .empty; // dynamic
    errdefer {
        for (ezml_files.items) |file| {
            file.close(io);
        }
        ezml_files.deinit(allocator);
    }

    var iterator = templates.iterate();

    while (try iterator.next(io)) |entry| {
        if (entry.kind != .file) {
            // skips anything that is not a file
            continue;
        }

        if (std.mem.eql(u8, std.Io.Dir.path.extension(entry.name), ".ezml")) {
            std.debug.print("Found!\n", .{});
            const ezml = try templates.openFile(io, entry.name, .{ .mode = .read_write });
            try ezml_files.append(allocator, ezml);
        }
    }

    return ezml_files.toOwnedSlice(allocator);
}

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

    // for this version it is fine to copy only the templates
    // make a new prod folder in root, copy the file then server the copied file

    var templates = try std.Io.Dir.cwd().openDir(io, "src/templates/", .{ .iterate = true });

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

pub fn scan_openfile(files: []const std.Io.File, allocator: std.mem.Allocator, io: std.Io) !void {
    var read_buf: [4096]u8 = undefined;

    for (files, 0..) |file, idx| {
        var reader = file.reader(io, &read_buf);

        const content = try reader.interface.allocRemaining(allocator, .limited(10 * 1024 * 1024)); // read file to 10mb max
        defer allocator.free(content);

        std.debug.print("Scanning file: {d}\n", .{idx});

        var scanner = tokenizers.template_scanner{ .source = content };

        while (scanner.next()) |token| {
            switch (token) {
                .raw_text => |text| {
                    std.debug.print("TEXT: {s}\n", .{text});
                },
                .tag_content => |tag| {
                    std.debug.print("TAG: {{{{ {s} }}}}\n", .{tag});
                },
            }
        }
    }
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;

    const templates = try std.Io.Dir.cwd().openDir(io, "src/templates/", .{
        .iterate = true,
    });
    defer templates.close(io);

    const ezml_files = try find_ezml(templates, allocator, io);
    defer allocator.free(ezml_files);

    try scan_openfile(ezml_files, allocator, io);
}
