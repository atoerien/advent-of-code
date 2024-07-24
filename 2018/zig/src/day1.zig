const std = @import("std");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    const file = try std.fs.cwd().openFile("input", .{});
    defer file.close();

    const buf = try file.readToEndAlloc(allocator, @truncate(-1));
    defer allocator.free(buf);
    var nums = std.ArrayList(i32).init(allocator);
    defer nums.deinit();
    var it = std.mem.splitScalar(u8, buf, '\n');
    while (it.next()) |line| {
        if (line.len == 0) continue;
        const sign = line[0];
        var num: i32 = 0;
        var i: usize = 1;
        while (i < line.len) : (i += 1) {
            num *= 10;
            num += line[i] - '0';
        }
        if (sign == '-') {
            try nums.append(-num);
        } else {
            try nums.append(num);
        }
    }

    var seen = std.AutoHashMap(i32, void).init(allocator);
    defer seen.deinit();
    try seen.put(0, {});

    var found = false;

    var sum: i32 = 0;
    var first = true;
    outer: while (true) {
        if (found) break;
        for (nums.items) |num| {
            sum += num;
            if (!found) {
                if (seen.contains(sum)) {
                    found = true;
                    std.debug.print("first duplicate: {}\n", .{sum});
                    if (!first) break :outer;
                } else {
                    try seen.put(sum, {});
                }
            }
        }
        if (first) {
            first = false;
            std.debug.print("sum: {}\n", .{sum});
        }
    }
}
