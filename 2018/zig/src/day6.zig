const std = @import("std");

const Point = struct {
    x: i32,
    y: i32,
    area: i32,
};

fn strategy1(points: *std.ArrayList(Point), width: i32, height: i32) !void {
    const grid = try allocator.alloc(?*Point, @intCast(height * width));
    defer allocator.free(grid);

    var y: i32 = 0;
    while (y < height) : (y += 1) {
        var x: i32 = 0;
        while (x < width) : (x += 1) {
            var minDist: u32 = @truncate(-1);
            var minPt: ?*Point = null;
            for (points.items) |*pt| {
                const dist: u32 = @abs(pt.x - x) + @abs(pt.y - y);
                if (dist == minDist) {
                    minPt = null;
                } else if (dist < minDist) {
                    minDist = dist;
                    minPt = pt;
                }
            }
            if (minPt) |pt| {
                pt.area += 1;
            }
            const i: usize = @intCast(y * width + x);
            grid[i] = minPt;
        }
    }

    y = 0;
    while (y < height) : (y += 1) {
        var x: i32 = 0;
        while (x < width) : (x += 1) {
            if (y == 0 or y == height - 1 or x == 0 or x == width - 1) {
                const i: usize = @intCast(y * width + x);
                const pt = grid[i];
                if (pt) |p| {
                    if (p.area != 0)
                        p.area = 0;
                }
            }
        }
    }

    var maxArea: i32 = 0;
    var maxPt: ?*Point = null;
    for (points.items) |*pt| {
        if (pt.area > maxArea) {
            maxArea = pt.area;
            maxPt = pt;
        }
    }
    if (maxPt) |pt| {
        std.debug.print("strategy 1: area {} (point {}, {})\n", .{ pt.area, pt.x, pt.y });
    }
}

fn strategy2(points: *std.ArrayList(Point), width: i32, height: i32) void {
    const MAX_DIST = 10000;

    var area: u32 = 0;

    var y: i32 = 0;
    while (y < height) : (y += 1) {
        var x: i32 = 0;
        while (x < width) : (x += 1) {
            var totalDist: u32 = 0;
            for (points.items) |*pt| {
                totalDist += @abs(pt.x - x) + @abs(pt.y - y);
            }
            if (totalDist < MAX_DIST) {
                area += 1;
            }
        }
    }
    std.debug.print("strategy 2: area {}\n", .{area});
}

var allocator: std.mem.Allocator = undefined;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    allocator = gpa.allocator();

    var points = std.ArrayList(Point).init(allocator);
    defer points.deinit();

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, std.math.maxInt(usize));
        defer allocator.free(buf);

        var it = std.mem.splitScalar(u8, buf, '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;

            const idx = std.mem.indexOf(u8, line, ", ") orelse @panic("invalid input");
            const x = try std.fmt.parseInt(i32, line[0..idx], 10);
            const y = try std.fmt.parseInt(i32, line[idx + 2 ..], 10);

            try points.append(Point{ .x = x, .y = y, .area = 0 });
        }
    }

    var width: i32 = 0;
    var height: i32 = 0;
    for (points.items) |pt| {
        if (pt.x > width) width = pt.x;
        if (pt.y > height) height = pt.y;
    }

    try strategy1(&points, width, height);
    strategy2(&points, width, height);
}
