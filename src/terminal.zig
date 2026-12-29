const std = @import("std");

const Error = error{
    EndOfStream,
    LineTooLong,
};

pub const Terminal = struct {
    allocator: std.mem.Allocator,
    reader: *std.Io.Reader,
    writer: *std.Io.Writer,

    pub fn print(self: *Terminal, comptime fmt: []const u8, args: anytype) !void {
        try self.writer.print(fmt, args);
        try self.writer.flush();
    }

    // considering to remove this because I am not doing a terminal tool
    pub fn read_line(self: *Terminal, out_buffer: []u8) ![]u8 {
        const line = try self.reader.takeDelimiter('\n') orelse
            return Error.EndOfStream;
        const trimmed = std.mem.trim(u8, line, " \t\r");
        if (trimmed.len > out_buffer.len) {
            return Error.LineTooLong;
        }

        @memcpy(out_buffer[0..trimmed.len], trimmed);
        return out_buffer[0..trimmed.len];
    }
};
