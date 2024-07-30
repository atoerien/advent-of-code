const std = @import("std");

fn _sumMetadata(arr: []const u32, sum: *u32) usize {
    const childCount = arr[0];
    const metaCount = arr[1];
    var idx: usize = 2;
    for (0..childCount) |_| {
        idx += _sumMetadata(arr[idx..], sum);
    }
    for (0..metaCount) |_| {
        sum.* += arr[idx];
        idx += 1;
    }
    return idx;
}

fn sumMetadata(arr: []const u32) u32 {
    var sum: u32 = 0;
    _ = _sumMetadata(arr, &sum);
    return sum;
}

fn _calcValue(arr: []const u32, val: *u32) !usize {
    const childCount = arr[0];
    const metaCount = arr[1];
    var idx: usize = 2;
    var sum: u32 = 0;
    if (childCount == 0) {
        for (0..metaCount) |i| {
            sum += arr[2 + i];
        }
        idx += metaCount;
    } else {
        const childValues = try allocator.alloc(u32, childCount);
        defer allocator.free(childValues);
        for (0..childCount) |i| {
            idx += try _calcValue(arr[idx..], &childValues[i]);
        }
        for (0..metaCount) |_| {
            const meta = arr[idx];
            if (meta > 0 and meta <= childCount) {
                sum += childValues[meta - 1];
            }
            idx += 1;
        }
    }
    val.* = sum;
    return idx;
}

fn calcValue(arr: []const u32) !u32 {
    var val: u32 = 0;
    _ = try _calcValue(arr, &val);
    return val;
}

var allocator: std.mem.Allocator = undefined;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    allocator = gpa.allocator();

    var arr = std.ArrayList(u32).init(allocator);
    defer arr.deinit();

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, std.math.maxInt(usize));
        defer allocator.free(buf);

        const buf2 = std.mem.trimRight(u8, buf, &[_]u8{ '\r', '\n' });
        var it = std.mem.splitScalar(u8, buf2, ' ');
        while (it.next()) |item| {
            const i = try std.fmt.parseInt(u32, item, 10);
            try arr.append(i);
        }
    }

    const meta_sum = sumMetadata(arr.items);
    std.debug.print("metadata sum: {}\n", .{meta_sum});

    const value = try calcValue(arr.items);
    std.debug.print("root node value: {}\n", .{value});
}
