pub const Config = struct {
    debug: bool = false,
    port: u16 = 8080,
    host: []const u8 = "0.0.0.0",
    templates_dir: []const u8 = "src/templates",
};

pub const help_message: []const u8 =
    "Zigend: Simple Zig Framework for Web Development\n" ++
    "-d, --debug: Enable Debugging (default to false)\n" ++
    "-p, --port: Set port to listen to (default to 8080)\n" ++
    "-h, --host: Set host to listen to (default to 0.0.0.0)\n" ++
    "--set-templates: Set target directory of templates\n" ++
    "--set-static: Set target directory of static\n";
