const std = @import("std");
const builtin = @import("builtin");

const Error = error{
    UnexpectedCharacter,
};

pub const Token = union(enum) {
    lparen,
    rparen,
    eof,
};

pub const Tokenizer = struct {
    src: []const u8,
    pos: usize = 0, //position

    pub fn next(self: *Tokenizer) !Token {
        while (self.pos < self.src.len and std.ascii.isWhitespace(self.src[self.pos])) {
            self.pos += 1;
        }

        if (self.pos >= self.src.len) {
            return .eof;
        }

        const c = self.src[self.pos];

        //check if opening and closing of bracket

        if (std.mem.eql(u8, c, "{{")) {
            return .lparen;
        }
        if (std.mem.eql(u8, c, "}}")) {
            return .rparen;
        }
        return Error.UnexpectedCharacter;
    }
};
