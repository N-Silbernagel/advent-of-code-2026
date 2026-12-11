const std = @import("std");
const puzzle = @import("../puzzle.zig");

const selected_id_count = 3;

const InventoryEntry = struct {
    id: i64,
    count: usize,
};

const Ranking = [selected_id_count + 1]InventoryEntry;

pub fn solve(input: []const u8) !puzzle.Answers {
    const records = if (std.mem.endsWith(u8, input, "\n")) input[0 .. input.len - 1] else input;
    const record_count = std.mem.count(u8, records, "\n") + 1;
    const allocator = std.heap.page_allocator;
    const ids = try allocator.alloc(i64, record_count);
    defer allocator.free(ids);

    var lines = std.mem.splitScalar(u8, records, '\n');
    for (ids) |*id| {
        const record = lines.next().?;
        const line = if (std.mem.endsWith(u8, record, "\r")) record[0 .. record.len - 1] else record;
        if (line.len == 0) return error.InvalidId;
        for (line) |byte| {
            if (!std.ascii.isDigit(byte)) return error.InvalidId;
        }
        id.* = std.fmt.parseInt(i64, line, 10) catch return error.InvalidId;
    }
    std.debug.assert(lines.next() == null);

    std.mem.sort(i64, ids, {}, std.sort.asc(i64));
    const empty_ranking: Ranking = @splat(.{ .id = 0, .count = 0 });
    var most = empty_ranking;
    var least = empty_ranking;
    var start: usize = 0;
    while (start < ids.len) {
        const id = ids[start];
        var end = start + 1;
        while (end < ids.len and ids[end] == id) : (end += 1) {}

        const entry = InventoryEntry{ .id = id, .count = end - start };
        rank(&most, entry, .gt);
        rank(&least, entry, .lt);
        start = end;
    }

    if (most[selected_id_count - 1].count == 0) return error.TooFewIds;
    if (most[selected_id_count - 1].count == most[selected_id_count].count) return error.AmbiguousTopIds;
    if (least[selected_id_count - 1].count == least[selected_id_count].count) return error.AmbiguousBottomIds;

    return .{
        .part_one = try multiply_ids(most[0..selected_id_count]),
        .part_two = try multiply_ids(least[0..selected_id_count]),
    };
}

fn rank(ranking: *Ranking, entry: InventoryEntry, order: std.math.Order) void {
    var candidate = entry;
    for (ranking) |*slot| {
        if (slot.count == 0) {
            slot.* = candidate;
            break;
        }
        if (std.math.order(candidate.count, slot.count) == order) {
            std.mem.swap(InventoryEntry, &candidate, slot);
        }
    }
}

fn multiply_ids(entries: *const [selected_id_count]InventoryEntry) !i64 {
    for (entries) |entry| {
        if (entry.id == 0) return 0;
    }
    var product: i64 = 1;
    for (entries) |entry| {
        product = try std.math.mul(i64, product, entry.id);
    }
    return product;
}

test "both parts match the published example" {
    const input =
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
        \\
    ;

    const answers = try solve(input);
    try std.testing.expectEqual(@as(i64, 186276), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 193050), answers.part_two);
}

test "part one accepts more than six distinct IDs" {
    const input = "574\n332\n993\n494\n741\n439\n679\n574\n332\n993\n494\n574\n332\n993\n";
    const answers = try solve(input);
    try std.testing.expectEqual(@as(i64, 574 * 332 * 993), answers.part_one);
}

test "both parts match the real puzzle input" {
    const allocator = std.testing.allocator;
    const input = std.fs.cwd().readFileAlloc(allocator, "inputs/01.txt", puzzle.input_size_max) catch |err| switch (err) {
        error.FileNotFound => return error.SkipZigTest,
        else => return err,
    };
    defer allocator.free(input);

    const answers = try solve(input);
    try std.testing.expectEqual(@as(i64, 329571312), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 158870400), answers.part_two);
}
