const std = @import("std");
const puzzle = @import("../puzzle.zig");

const selected_id_count = 3;

const InventoryEntry = struct {
    id: i64,
    count: u32,
};

// Only a tie across the cutoff changes which IDs we multiply. Keep the first excluded ID.
const Ranking = [selected_id_count + 1]InventoryEntry;

// N one-digit IDs need at least 2*N - 1 bytes, including separators.
const record_count_max = (puzzle.input_size_max + 1) / 2;
pub const Scratch = [record_count_max]i64;

comptime {
    std.debug.assert(record_count_max <= std.math.maxInt(u32));
}

pub fn solve(input: []const u8, storage: *Scratch) !puzzle.Answers {
    if (input.len > puzzle.input_size_max) return error.InputTooLarge;
    const records = if (std.mem.endsWith(u8, input, "\n")) input[0 .. input.len - 1] else input;
    var record_count: usize = 0;
    var lines = std.mem.splitScalar(u8, records, '\n');
    while (lines.next()) |record| {
        const line = if (std.mem.endsWith(u8, record, "\r"))
            record[0 .. record.len - 1]
        else
            record;
        if (line.len == 0) return error.InvalidId;
        for (line) |byte| {
            if (!std.ascii.isDigit(byte)) return error.InvalidId;
        }
        std.debug.assert(record_count < storage.len);
        storage[record_count] = std.fmt.parseInt(i64, line, 10) catch return error.InvalidId;
        record_count += 1;
    }

    // Sorting turns each ID's occurrences into one run, so we can rank it and discard it.
    const ids = storage[0..record_count];
    std.mem.sort(i64, ids, {}, std.sort.asc(i64));
    const empty_ranking: Ranking = @splat(.{ .id = 0, .count = 0 });
    var most = empty_ranking;
    var least = empty_ranking;
    var start: usize = 0;
    while (start < ids.len) {
        const id = ids[start];
        var end = start + 1;
        while (end < ids.len and ids[end] == id) : (end += 1) {}
        if (end < ids.len) std.debug.assert(ids[end] > id);

        const entry = InventoryEntry{ .id = id, .count = @intCast(end - start) };
        rank(&most, entry, .gt);
        rank(&least, entry, .lt);
        start = end;
    }

    const last = selected_id_count - 1;
    if (most[last].count == 0) return error.TooFewIds;
    std.debug.assert(least[last].count > 0);
    if (most[last].count == most[selected_id_count].count) return error.AmbiguousTopIds;
    if (least[last].count == least[selected_id_count].count) return error.AmbiguousBottomIds;

    return .{
        .part_one = try multiply_ids(most[0..selected_id_count]),
        .part_two = try multiply_ids(least[0..selected_id_count]),
    };
}

fn rank(ranking: *Ranking, entry: InventoryEntry, order: std.math.Order) void {
    std.debug.assert(entry.count > 0);
    std.debug.assert(order != .eq);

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

    for (ranking[1..], 0..) |slot, i| {
        if (slot.count == 0) continue;
        const previous = ranking[i];
        std.debug.assert(previous.count > 0);
        std.debug.assert(std.math.order(slot.count, previous.count) != order);
    }
}

fn multiply_ids(entries: *const [selected_id_count]InventoryEntry) !i64 {
    // A later zero makes the product zero even if an intermediate product would overflow.
    for (entries) |entry| {
        std.debug.assert(entry.count > 0);
        if (entry.id == 0) return 0;
    }
    var product: i64 = 1;
    for (entries) |entry| {
        std.debug.assert(entry.id > 0);
        product = try std.math.mul(i64, product, entry.id);
    }
    return product;
}

var test_storage: Scratch = undefined;

test "a full input of single-digit IDs fits with or without a final newline" {
    const input = try std.testing.allocator.alloc(u8, puzzle.input_size_max);
    defer std.testing.allocator.free(input);
    for (input, 0..) |*byte, i| byte.* = if (i % 2 == 0) '1' else '\n';
    @memcpy(input[0..4], "2\n3\n");

    const answers = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(i64, 6), answers.part_one);
    try std.testing.expectEqual(answers, try solve(input[0 .. input.len - 1], &test_storage));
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

    const answers = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(i64, 186276), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 193050), answers.part_two);
}

test "part one accepts more than six distinct IDs" {
    const input = "574\n332\n993\n494\n741\n439\n679\n574\n332\n993\n494\n574\n332\n993\n";
    const answers = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(i64, 574 * 332 * 993), answers.part_one);
}

test "both parts match the real puzzle input" {
    const allocator = std.testing.allocator;
    const input = std.fs.cwd().readFileAlloc(
        allocator,
        "inputs/01.txt",
        puzzle.input_size_max,
    ) catch |err| switch (err) {
        error.FileNotFound => return error.SkipZigTest,
        else => return err,
    };
    defer allocator.free(input);

    const answers = try solve(input, &test_storage);
    try std.testing.expectEqual(@as(i64, 329571312), answers.part_one);
    try std.testing.expectEqual(@as(?i64, 158870400), answers.part_two);
}

test "both parts match a reference across seeded inventories" {
    const seed_count = 256;
    for (0..seed_count) |seed| {
        check_inventory_seed(seed) catch |err| {
            std.debug.print("Day 01 differential test failed at seed {d}\n", .{seed});
            return err;
        };
    }
}

fn check_inventory_seed(seed: u64) !void {
    const distinct_ids = 8;
    const copies_max = 8;
    const id_base_max = 900;

    var prng = std.Random.DefaultPrng.init(seed);
    const random = prng.random();
    const id_base = random.intRangeAtMost(i64, 0, id_base_max);
    var records: [distinct_ids * copies_max]i64 = undefined;
    var record_count: usize = 0;
    for (0..distinct_ids) |offset| {
        const id = id_base + @as(i64, @intCast(offset));
        const count = random.intRangeAtMost(usize, 1, copies_max);
        @memset(records[record_count..][0..count], id);
        record_count += count;
    }

    const ids = records[0..record_count];
    const expected = reference_answers(ids);
    random.shuffle(i64, ids);

    // Every generated ID has at most three digits plus a newline.
    var input_storage: [records.len * 4]u8 = undefined;
    var input = std.io.fixedBufferStream(&input_storage);
    for (ids) |id| try input.writer().print("{d}\n", .{id});
    const actual = solve(input.getWritten(), &test_storage);

    if (expected) |answers| {
        try std.testing.expectEqual(answers, try actual);
    } else |err| {
        try std.testing.expectError(err, actual);
    }
}

fn reference_answers(ids: []const i64) !puzzle.Answers {
    const allocator = std.testing.allocator;
    var counts = std.AutoHashMap(i64, u32).init(allocator);
    defer counts.deinit();
    for (ids) |id| {
        const entry = try counts.getOrPut(id);
        if (!entry.found_existing) entry.value_ptr.* = 0;
        entry.value_ptr.* += 1;
    }

    const entries = try allocator.alloc(InventoryEntry, counts.count());
    defer allocator.free(entries);
    var iterator = counts.iterator();
    for (entries) |*entry| {
        const item = iterator.next().?;
        entry.* = .{ .id = item.key_ptr.*, .count = item.value_ptr.* };
    }
    std.mem.sort(InventoryEntry, entries, {}, struct {
        fn less_frequent(_: void, left: InventoryEntry, right: InventoryEntry) bool {
            return left.count < right.count;
        }
    }.less_frequent);

    const last = entries.len - 1;
    if (entries[last - 2].count == entries[last - 3].count) return error.AmbiguousTopIds;
    if (entries[2].count == entries[3].count) return error.AmbiguousBottomIds;
    return .{
        .part_one = entries[last].id * entries[last - 1].id * entries[last - 2].id,
        .part_two = entries[0].id * entries[1].id * entries[2].id,
    };
}
