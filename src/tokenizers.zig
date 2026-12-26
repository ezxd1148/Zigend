const std = @import("std");

const Mode = enum {
    text,
    tag,
};

const Token = union(enum) {
    raw_text: []const u8,
    tag_content: []const u8,
};

pub const template_scanner = struct {
    source: []const u8,
    pos: usize = 0,
    mode: Mode = .text,

    pub fn next(self: *template_scanner) ?Token {
        if (self.pos >= self.source.len) {
            // stop of postiion is more then the length of source(file)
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

                    return self.next();
                } else {
                    // no {{ found just return everything as text
                    const rest = self.source[self.pos..];
                    self.pos = self.source.len;
                    return Token{ .raw_text = rest };
                }
            },
            .tag => {
                if (std.mem.indexOfPos(u8, self.source, self.pos, "}}")) |end| {
                    const tag_slice = std.mem.trim(u8, self.source[self.pos..end], " \t\r\n");
                    self.pos = end + 2;
                    self.mode = .text;
                    return Token{ .tag_content = tag_slice };
                } else {
                    // unclosed {{
                    @panic("Unlosed {{ tag!");
                }
            },
        }
    }
};
