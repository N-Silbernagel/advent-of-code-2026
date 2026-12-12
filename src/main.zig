const std = @import("std");
const puzzle = @import("puzzle.zig");
const day01 = @import("days/day01.zig");
const day02 = @import("days/day02.zig");
const day03 = @import("days/day03.zig");
const day04 = @import("days/day04.zig");

const day_max = 25;
const arg_size_max = 4096;
const usage = "Usage: aoc <day> < input.txt\n";

// A process runs one day, so only one solver needs scratch space at a time.
var input_storage: [puzzle.input_size_max + 1]u8 = undefined;
var scratch: union {
    inventory: day01.Scratch,
    barcode: day04.Scratch,
} = undefined;

pub fn main() void {
    run() catch |err| {
        const stderr = std.io.getStdErr().writer();
        (switch (err) {
            error.InvalidDay => stderr.writeAll(usage),
            error.DayNotRegistered => stderr.writeAll("No solver registered for that day.\n"),
            error.InputTooLarge => stderr.print("Input exceeds {d} bytes.\n", .{
                puzzle.input_size_max,
            }),
            else => stderr.print("Error: {s}\n", .{@errorName(err)}),
        }) catch {
            // If stderr fails, the exit status still signals the original failure.
        };
        std.process.exit(1);
    };
}

fn run() !void {
    var arg_storage: [arg_size_max]u8 = undefined;
    var arg_allocator = std.heap.FixedBufferAllocator.init(&arg_storage);
    var args = try std.process.argsWithAllocator(arg_allocator.allocator());
    defer args.deinit();

    _ = args.skip();
    const day = try parse_day(args.next() orelse return error.InvalidDay);
    if (args.next() != null) return error.InvalidDay;

    const answers = switch (day) {
        1 => blk: {
            scratch = .{ .inventory = undefined };
            break :blk try day01.solve(try read_stdin(), &scratch.inventory);
        },
        2 => try day02.solve(try read_stdin()),
        3 => try day03.solve(try read_stdin()),
        4 => blk: {
            scratch = .{ .barcode = undefined };
            break :blk try day04.solve(try read_stdin(), &scratch.barcode);
        },
        else => return error.DayNotRegistered,
    };

    const stdout = std.io.getStdOut().writer();
    try stdout.print("{d}\n", .{answers.part_one});
    if (answers.part_two) |part_two| try stdout.print("{d}\n", .{part_two});
}

fn read_stdin() ![]const u8 {
    const input = try read_input(std.io.getStdIn().reader(), &input_storage);
    std.debug.assert(input.len <= puzzle.input_size_max);
    return input;
}

fn parse_day(arg: []const u8) error{InvalidDay}!u8 {
    if (arg.len == 0 or arg.len > 2) return error.InvalidDay;
    for (arg) |byte| {
        if (byte < '0' or byte > '9') return error.InvalidDay;
    }
    const day = std.fmt.parseInt(u8, arg, 10) catch unreachable;
    if (day == 0 or day > day_max) return error.InvalidDay;
    return day;
}

fn read_input(reader: anytype, buffer: []u8) ![]const u8 {
    // Reserve the last byte to distinguish an exact fit from truncated input.
    std.debug.assert(buffer.len > 0);
    const size = try reader.readAll(buffer);
    std.debug.assert(size <= buffer.len);
    if (size == buffer.len) return error.InputTooLarge;
    return buffer[0..size];
}

test "day arguments accept one or two digits in the puzzle range" {
    try std.testing.expectEqual(@as(u8, 1), try parse_day("01"));
    try std.testing.expectEqual(@as(u8, 25), try parse_day("25"));
    for ([_][]const u8{ "", "0", "26", "+1", "001", "1a" }) |arg| {
        try std.testing.expectError(error.InvalidDay, parse_day(arg));
    }
}

test "input at the limit is accepted and an extra byte is rejected" {
    var buffer: [4]u8 = undefined;
    var exact = std.io.fixedBufferStream("abc");
    try std.testing.expectEqualStrings("abc", try read_input(exact.reader(), &buffer));
    var over = std.io.fixedBufferStream("abcd");
    try std.testing.expectError(error.InputTooLarge, read_input(over.reader(), &buffer));
}

test {
    _ = day01;
    _ = day02;
    _ = day03;
    _ = day04;
}
