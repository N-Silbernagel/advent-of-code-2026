const std = @import("std");
const puzzle = @import("../puzzle.zig");

const colors = "roygbv";

pub fn solve(input: []const u8) !puzzle.Answers {
    if (input.len > puzzle.input_size_max) return error.InputTooLarge;
    const program = if (std.mem.endsWith(u8, input, "\r\n"))
        input[0 .. input.len - 2]
    else if (std.mem.endsWith(u8, input, "\n"))
        input[0 .. input.len - 1]
    else
        input;

    var current: usize = 0;
    var distance: i64 = 0;
    var counts: [colors.len]i64 = @splat(0);
    for (program) |color| {
        const next = std.mem.indexOfScalar(u8, colors, color) orelse return error.InvalidColor;
        const steps = if (next > current) next - current else colors.len - current + next;
        std.debug.assert(steps >= 1);
        std.debug.assert(steps <= colors.len);
        std.debug.assert((current + steps) % colors.len == next);
        distance += @intCast(steps);
        counts[next] += 1;
        current = next;
    }

    // Measure each move's shortfall from a full turn as a backward step around the wheel.
    // Any route must reach the farthest backward offset. Visiting colors in increasing
    // offset order reaches it without backtracking. Repeats cost no extra shortfall.
    var rearranged_distance: i64 = counts[0] * colors.len;
    var previous_offset: usize = 0;
    for (1..colors.len) |offset| {
        const count = counts[colors.len - offset];
        if (count == 0) continue;

        rearranged_distance += @as(i64, @intCast(colors.len - (offset - previous_offset)));
        rearranged_distance += (count - 1) * colors.len;
        previous_offset = offset;
    }

    const full_turns = @as(i128, program.len) * colors.len;
    std.debug.assert(rearranged_distance == full_turns - previous_offset);
    std.debug.assert(rearranged_distance >= distance);
    return .{ .part_one = distance, .part_two = rearranged_distance };
}

test "the input limit includes the final newline" {
    const input = try std.testing.allocator.alloc(u8, puzzle.input_size_max + 1);
    defer std.testing.allocator.free(input);
    @memset(input, 'r');
    input[puzzle.input_size_max] = '\n';
    const answers = try solve(input[0..puzzle.input_size_max]);
    try std.testing.expectEqual(@as(i64, puzzle.input_size_max * colors.len), answers.part_one);
    try std.testing.expectError(error.InputTooLarge, solve(input));
}

test "part two matches the published rearrangement examples" {
    try std.testing.expectEqual(@as(?i64, 32), (try solve("rybryb")).part_two);
    try std.testing.expectEqual(@as(?i64, 33), (try solve("vrvbvg")).part_two);
    try std.testing.expectEqual(@as(?i64, 55), (try solve("groovyyoyo")).part_two);
    try std.testing.expectEqual(@as(?i64, 103), (try solve("roygbvroygbvroygbv")).part_two);
}

test "part one matches the published waypoint examples" {
    try std.testing.expectEqual(@as(i64, 16), (try solve("obbvb\n")).part_one);
    try std.testing.expectEqual(@as(i64, 11), (try solve("roygbv\r\n")).part_one);
    try std.testing.expectEqual(@as(i64, 30), (try solve("vbgyor")).part_one);
    try std.testing.expectEqual(@as(i64, 35), (try solve("vvvvvv")).part_one);
}
