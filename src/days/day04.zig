const std = @import("std");
const puzzle = @import("../puzzle.zig");

pub const Scratch = [puzzle.input_size_max]u8;

pub fn solve(input: []const u8, joined: *Scratch) !puzzle.Answers {
    if (input.len > puzzle.input_size_max) return error.InputTooLarge;

    var joined_len: usize = 0;
    var part_one: i64 = 0;
    var lines = std.mem.splitScalar(u8, input, '\n');
    while (lines.next()) |raw| {
        const line = if (std.mem.endsWith(u8, raw, "\r")) raw[0 .. raw.len - 1] else raw;
        if (line.len == 0) continue;
        for (line) |color| {
            switch (color) {
                'r', 'o', 'y', 'g', 'b', 'v', '?' => {},
                else => return error.InvalidBarcode,
            }
        }

        part_one += @intCast(shortest_period(line));
        std.debug.assert(joined_len + line.len <= input.len);
        @memcpy(joined[joined_len..][0..line.len], line);
        joined_len += line.len;
    }
    if (joined_len == 0) return error.InvalidBarcode;
    std.debug.assert(part_one > 0);
    std.debug.assert(part_one <= joined_len);

    return .{
        .part_one = part_one,
        .part_two = @intCast(shortest_period(joined[0..joined_len])),
    };
}

fn shortest_period(barcode: []const u8) usize {
    std.debug.assert(barcode.len > 0);
    std.debug.assert(barcode.len <= puzzle.input_size_max);

    // Positions with the same offset modulo the period share one instruction.
    // Unknowns can match any color, so only two different known colors rule out a period.
    // The final repetition may be partial, so the period need not divide the barcode length.
    period: for (1..barcode.len) |length| {
        for (0..length) |offset| {
            var known: u8 = '?';
            var position = offset;
            while (position < barcode.len) : (position += length) {
                const color = barcode[position];
                if (color == '?') continue;
                if (known != '?' and known != color) continue :period;
                known = color;
            }
        }
        return length;
    }
    return barcode.len;
}

var test_storage: Scratch = undefined;

test "a single barcode can occupy the entire input buffer" {
    const input = try std.testing.allocator.alloc(u8, puzzle.input_size_max);
    defer std.testing.allocator.free(input);
    @memset(input, 'r');
    const answers = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(i64, 1), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 1), answers.part_two);
}

test "published barcode examples" {
    const lines = "rgbrgbrgbr\n?rv\no??v???y\n??bg?v??\n??b?????\n???\n";
    const separate = try solve(lines, &test_storage);
    try std.testing.expectEqual(@as(i64, 16), separate.part_one);

    const input =
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    ;
    const joined = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(?i64, 16), joined.part_two);
}

test "line endings and unknown colors" {
    const answers = try solve("r?\r\ng\r\n", &test_storage);
    try std.testing.expectEqual(@as(i64, 2), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 3), answers.part_two);
    try std.testing.expectError(error.InvalidBarcode, solve("", &test_storage));
    try std.testing.expectError(error.InvalidBarcode, solve("rx", &test_storage));
}

test "real barcode input" {
    const input = std.fs.cwd().readFileAlloc(
        std.testing.allocator,
        "inputs/04.txt",
        puzzle.input_size_max,
    ) catch |err| switch (err) {
        error.FileNotFound => return error.SkipZigTest,
        else => return err,
    };
    defer std.testing.allocator.free(input);

    const answers = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(i64, 8078), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 1857), answers.part_two);
}
