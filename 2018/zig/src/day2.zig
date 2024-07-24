const std = @import("std");

fn test_pair(a: []const u8, b: []const u8) ?usize {
    std.debug.assert(a.len == b.len);
    var idx: ?usize = null;
    for (a, b, 0..) |c, d, i| {
        if (c != d) {
            if (idx != null) {
                return null;
            }
            idx = i;
        }
    }
    return idx;
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    var lines = std.ArrayList([]const u8).init(allocator);
    defer lines.deinit();

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, @truncate(-1));
        defer allocator.free(buf);

        var it = std.mem.splitScalar(u8, buf, '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;
            try lines.append(line);
        }
    }

    var seen: [26]u8 = undefined;

    var count2: u32 = 0;
    var count3: u32 = 0;
    for (lines.items) |line| {
        for (&seen) |*s| {
            s.* = 0;
        }
        for (line) |c| {
            if (c >= 'a' and c <= 'z') {
                seen[c - 'a'] += 1;
            }
        }
        var found2 = false;
        var found3 = false;
        for (seen) |s| {
            if (!found2 and s == 2) {
                found2 = true;
                count2 += 1;
            } else if (!found3 and s == 3) {
                found3 = true;
                count3 += 1;
            }
        }
    }

    const checksum = count2 * count3;
    std.debug.print("Checksum: {}\n", .{checksum});

    const lineCount = lines.items.len;
    for (0..lineCount) |i| {
        for (i + 1..lineCount) |j| {
            if (test_pair(lines.items[i], lines.items[j])) |idx| {
                const s1 = lines.items[i][0..idx];
                const s2 = lines.items[i][idx + 1 ..];
                std.debug.print("Common letters: {s}{s}\n", .{ s1, s2 });
            }
        }
    }
}
