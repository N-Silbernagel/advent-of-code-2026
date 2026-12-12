const std = @import("std");
const puzzle = @import("../puzzle.zig");

pub fn solve(input: []const u8) !puzzle.Answers {
    if (input.len > puzzle.input_size_max) return error.InputTooLarge;
    const map = if (std.mem.endsWith(u8, input, "\n")) input[0 .. input.len - 1] else input;
    var lines = std.mem.splitScalar(u8, map, '\n');
    const first = lines.peek().?;
    const stride = first.len + 1;
    const width = (if (std.mem.endsWith(u8, first, "\r")) first[0 .. first.len - 1] else first).len;
    if (width == 0) return error.InvalidMap;

    var height: usize = 0;
    while (lines.next()) |raw| {
        const row = if (std.mem.endsWith(u8, raw, "\r")) raw[0 .. raw.len - 1] else raw;
        if (row.len != width) return error.InvalidMap;
        if (lines.peek() != null and raw.len + 1 != stride) return error.InvalidMap;
        for (row) |tile| {
            if (tile != '#' and tile != '.') return error.InvalidMap;
        }
        height += 1;
    }

    std.debug.assert(height > 0);
    std.debug.assert((height - 1) * stride + width <= map.len);

    var aligned: i64 = 0;
    var total: i64 = 0;
    for (0..height) |y| {
        for (0..width) |x| {
            if (map[y * stride + x] != '#') continue;

            // Each square has one topmost corner after breaking ties to the left.
            // Rotating (dx, dy) to (-dy, dx) fixes the other side. The two sides
            // extend dx to the right, dy to the left, and together dx + dy down.
            const dx_max = @min(width - 1 - x, height - 1 - y);
            for (1..dx_max + 1) |dx| {
                const dy_max = @min(x, height - 1 - y - dx);
                std.debug.assert(x + dx < width);
                std.debug.assert(dy_max <= x);
                std.debug.assert(y + dx + dy_max < height);
                for (0..dy_max + 1) |dy| {
                    if (map[(y + dy) * stride + x + dx] != '#') continue;
                    if (map[(y + dx) * stride + x - dy] != '#') continue;
                    if (map[(y + dx + dy) * stride + x + dx - dy] != '#') continue;

                    total += 1;
                    if (dy == 0) aligned += 1;
                }
            }
        }
    }

    std.debug.assert(aligned <= total);
    return .{ .part_one = aligned, .part_two = total };
}

test "published forest examples" {
    const aligned = try solve("#..#\n.##.\n.##.\n#..#\n");
    try std.testing.expectEqual(@as(i64, 2), aligned.part_one);

    const tilted = try solve(".#...\r\n....#\r\n.....\r\n#....\r\n...#.");
    try std.testing.expectEqual(@as(i64, 0), tilted.part_one);
    try std.testing.expectEqual(@as(?i64, 1), tilted.part_two);

    const mixed = try solve("#.###\n.##.#\n##.##\n.#.#.\n.##.#");
    try std.testing.expectEqual(@as(i64, 1), mixed.part_one);
    try std.testing.expectEqual(@as(?i64, 5), mixed.part_two);

    const dense = try solve("#######\n#######\n#######\n#######\n#######\n#######\n#######");
    try std.testing.expectEqual(@as(?i64, 196), dense.part_two);
}

test "rejects malformed forest maps" {
    try std.testing.expectError(error.InvalidMap, solve(""));
    try std.testing.expectError(error.InvalidMap, solve("##\n#"));
    try std.testing.expectError(error.InvalidMap, solve("#x"));
}

test "real forest input" {
    const input = std.fs.cwd().readFileAlloc(
        std.testing.allocator,
        "inputs/03.txt",
        puzzle.input_size_max,
    ) catch |err| switch (err) {
        error.FileNotFound => return error.SkipZigTest,
        else => return err,
    };
    defer std.testing.allocator.free(input);

    const answers = try solve(input);
    try std.testing.expectEqual(@as(i64, 281), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 944), answers.part_two);
}
