const std = @import("std");
const zlir = @import("zlir");

const vii = @import("vii");
const vio = vii.io;

const builtin = @import("builtin");
const native_os = builtin.target.os.tag;

const constants = @import("constants.zig");
const constEnums = constants.enums;
const SourceLanguage = constEnums.SourceLanguage;

const clap = @import("clap");
const parseParamsComptime = clap.parseParamsComptime;
const Diagnostic = clap.Diagnostic;
const parsers = clap.parsers;
const parse = clap.parse;
const Help = clap.Help;

var debug_allocator: std.heap.DebugAllocator(.{}) = .init;

pub fn main() !void {
    const gpa, const is_debug = gpa: {
        if (native_os == .wasi) break :gpa .{ std.heap.wasm_allocator, false };
        break :gpa switch (builtin.mode) {
            .Debug, .ReleaseSafe => .{ debug_allocator.allocator(), true },
            .ReleaseFast, .ReleaseSmall => .{ std.heap.smp_allocator, false },
        };
    };
    defer if (is_debug) {
        _ = debug_allocator.deinit();
    };

    const params = comptime parseParamsComptime(
        \\-s, --source <STRING>     Source File path
        \\-l, --sourcelanguage <SOURCELANG>   Source Language
    );

    const parsersStruct = comptime .{ .STRING = parsers.string, .SOURCELANG = parsers.enumeration(SourceLanguage) };
    var diag = Diagnostic{};
    var res = parse(Help, &params, parsersStruct, .{ .diagnostic = &diag, .allocator = gpa, .assignment_separators = "=" }) catch |err| {
        try diag.reportToFile(.stderr(), err);
        return err;
    };
    defer res.deinit();

    if (res.args.source) |x| {
        std.debug.print("{s}", .{x});
    }

    if (res.args.sourcelanguage) |x| {
        if (x == SourceLanguage.ColdFusion) {
            std.debug.print("worked", .{});
        }
    }

    // Prints to stderr, ignoring potential errors.
    std.debug.print("All your {s} are belong to us.\n", .{"codebase"});
    try zlir.bufferedPrint();
}

test "simple test" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(i32) = .empty;
    defer list.deinit(gpa); // Try commenting this out and see if zig detects the memory leak!
    try list.append(gpa, 42);
    try std.testing.expectEqual(@as(i32, 42), list.pop());
}

test "fuzz example" {
    const Context = struct {
        fn testOne(context: @This(), input: []const u8) anyerror!void {
            _ = context;
            // Try passing `--fuzz` to `zig build test` and see if it manages to fail this test case!
            try std.testing.expect(!std.mem.eql(u8, "canyoufindme", input));
        }
    };
    try std.testing.fuzz(Context{}, Context.testOne, .{});
}
