const std = @import("std");

const Mode = enum {
    text,
    tag,
};

const Token = union(enum) {
    raw_text: []const u8,
    tag_content: []const u8,
};

pub const Error = error{
    UnclosedTag,
    UnknownTag,
    OutOfMemory,
};

pub const Value = struct {
    name: []const u8,
    value: []const u8,
};

pub const template_scanner = struct {
    source: []const u8,
    pos: usize = 0,
    mode: Mode = .text,

    pub fn next(self: *template_scanner) Error!?Token {
        while (true) {
            if (self.pos >= self.source.len) {
                // stop if postiion is more then the length of source(file)
                return null;
            }

            switch (self.mode) {
                .text => {
                    if (std.mem.indexOfPos(u8, self.source, self.pos, "{{")) |start| {
                        const text_slice = self.source[self.pos..start];
                        self.pos = start + 2; // skip {{
                        self.mode = .tag;

                        if (text_slice.len > 0) {
                            return Token{ .raw_text = text_slice };
                        }
                        continue;
                    }

                    const rest = self.source[self.pos..];
                    self.pos = self.source.len;
                    return Token{ .raw_text = rest };
                },
                .tag => {
                    const end = std.mem.indexOfPos(u8, self.source, self.pos, "}}") orelse return Error.UnclosedTag;
                    const tag_slice = std.mem.trim(u8, self.source[self.pos..end], " \t\r\n");

                    self.pos = end + 2;
                    self.mode = .text;
                    return Token{ .tag_content = tag_slice };
                },
            }
        }
    }
};

fn lookup(values: []const Value, name: []const u8) ?[]const u8 {
    for (values) |value| {
        if (std.mem.eql(u8, value.name, name)) {
            return value.value;
        }
    }
    return null;
}

pub fn render(allocator: std.mem.Allocator, source: []const u8, values: []const Value) Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);

    var scanner = template_scanner{ .source = source };
    while (try scanner.next()) |token| {
        switch (token) {
            .raw_text => |text| try out.appendSlice(allocator, text),
            .tag_content => |tag| {
                const value = lookup(values, tag) orelse return Error.UnknownTag;
                try out.appendSlice(allocator, value);
            },
        }
    }

    return out.toOwnedSlice(allocator);
}

// my first time using test kinda nervous

test "scanner splits text and tags" {
    var scanner = template_scanner{ .source = "<h1>{{ docs.test }}</h1>" };
    try std.testing.expectEqualStrings("<h1>", (try scanner.next()).?.raw_text);
    try std.testing.expectEqualStrings("docs.test", (try scanner.next()).?.tag_content);
    try std.testing.expectEqualStrings("</h1>", (try scanner.next()).?.raw_text);
    try std.testing.expect((try scanner.next()) == null);
}

test "scanner handles adjacent tags" {
    var scanner = template_scanner{ .source = "{{a}}{{b}}" };
    try std.testing.expectEqualStrings("a", (try scanner.next()).?.tag_content);
    try std.testing.expectEqualStrings("b", (try scanner.next()).?.tag_content);
    try std.testing.expect((try scanner.next()) == null);
}

test "scanner reports unclosed tag" {
    var scanner = template_scanner{ .source = "hello {{ oops" };
    try std.testing.expectEqualStrings("hello ", (try scanner.next()).?.raw_text);
    try std.testing.expectError(error.UnclosedTag, scanner.next());
}
