const std = @import("std");

const Coords = struct {
    x: i32,
    y: i32,
};

const Star = struct {
    x: i32,
    y: i32,
    vx: i32,
    vy: i32,

    fn getCoords(self: *Star) Coords {
        return Coords{ .x = self.x, .y = self.y };
    }
};

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var stars = std.ArrayList(Star).init(allocator);
    defer stars.deinit();

    var minX: i32 = std.math.maxInt(i32);
    var maxX: i32 = std.math.minInt(i32);
    var minY: i32 = std.math.maxInt(i32);
    var maxY: i32 = std.math.minInt(i32);

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, @truncate(-1));
        defer allocator.free(buf);

        var it = std.mem.splitScalar(u8, buf, '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;

            var idx: usize = std.mem.indexOf(u8, line, "position=<") orelse @panic("invalid input");
            var s = line[idx + 10 ..];

            idx = std.mem.indexOf(u8, s, ", ") orelse @panic("invalid input");
            const x = try std.fmt.parseInt(i32, std.mem.trimLeft(u8, s[0..idx], &[_]u8{' '}), 10);
            s = s[idx + 2 ..];
            idx = std.mem.indexOf(u8, s, "> velocity=<") orelse @panic("invalid input");
            const y = try std.fmt.parseInt(i32, std.mem.trimLeft(u8, s[0..idx], &[_]u8{' '}), 10);
            s = s[idx + 12 ..];
            idx = std.mem.indexOf(u8, s, ", ") orelse @panic("invalid input");
            const vx = try std.fmt.parseInt(i32, std.mem.trimLeft(u8, s[0..idx], &[_]u8{' '}), 10);
            s = s[idx + 2 ..];
            idx = std.mem.indexOf(u8, s, ">") orelse @panic("invalid input");
            const vy = try std.fmt.parseInt(i32, std.mem.trimLeft(u8, s[0..idx], &[_]u8{' '}), 10);

            try stars.append(Star{
                .x = x,
                .y = y,
                .vx = vx,
                .vy = vy,
            });

            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
        }
    }

    var grid = std.AutoHashMap(Coords, *Star).init(allocator);
    defer grid.deinit();

    var t: u32 = 1;
    outer: while (true) {
        grid.clearRetainingCapacity();
        for (stars.items) |*star| {
            star.x += star.vx;
            star.y += star.vy;
            if (star.x < minX or star.x > maxX or star.y < minY or star.y > maxY) {
                break :outer;
            }
            try grid.put(star.getCoords(), star);
        }

        // if all stars have another star adjacent to them (including diagonals),
        // then flag as a potential message
        // this works because the message is in all-caps, so none of the letters
        // will have any 'disconnected' pixels
        var found_message = true;
        for (stars.items) |*star| {
            if (!grid.contains(.{ .x = star.x - 1, .y = star.y - 1 }) and
                !grid.contains(.{ .x = star.x, .y = star.y - 1 }) and
                !grid.contains(.{ .x = star.x + 1, .y = star.y - 1 }) and
                !grid.contains(.{ .x = star.x - 1, .y = star.y }) and
                !grid.contains(.{ .x = star.x + 1, .y = star.y }) and
                !grid.contains(.{ .x = star.x - 1, .y = star.y + 1 }) and
                !grid.contains(.{ .x = star.x, .y = star.y + 1 }) and
                !grid.contains(.{ .x = star.x + 1, .y = star.y + 1 }))
            {
                found_message = false;
                break;
            }
        }

        if (found_message) {
            std.debug.print("Found potential message after {} seconds:\n", .{t});

            var startX = maxX;
            var endX = minX;
            var startY = maxY;
            var endY = minY;

            var it = grid.keyIterator();
            while (it.next()) |k| {
                if (k.x < startX) startX = k.x;
                if (k.x > endX) endX = k.x;
                if (k.y < startY) startY = k.y;
                if (k.y > endY) endY = k.y;
            }

            const line = try allocator.alloc(u8, @intCast(endX - startX + 2));
            defer allocator.free(line);

            var y: i32 = startY;
            while (y <= endY) : (y += 1) {
                var i: usize = 0;
                var x: i32 = startX;
                while (x <= endX) : (x += 1) {
                    if (grid.contains(.{ .x = x, .y = y })) {
                        line[i] = '*';
                    } else {
                        line[i] = ' ';
                    }
                    i += 1;
                }
                line[i] = '\n';
                std.debug.print("{s}", .{line});
            }
        }

        t += 1;
    }
}
