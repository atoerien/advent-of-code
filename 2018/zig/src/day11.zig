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

    var input: i32 = undefined;

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, @truncate(-1));
        defer allocator.free(buf);

        input = try std.fmt.parseInt(i32, std.mem.trimRight(u8, buf, &[_]u8{'\n'}), 10);
    }

    const GRID_SIZE = 300;
    const grid = try allocator.alloc(i32, GRID_SIZE * GRID_SIZE);
    defer allocator.free(grid);

    var idx: usize = 0;
    var y: i32 = 1;
    while (y <= GRID_SIZE) : (y += 1) {
        var x: i32 = 1;
        while (x <= GRID_SIZE) : (x += 1) {
            const rack_id = x + 10;
            var power = rack_id * y;
            power += input;
            power *= rack_id;
            power = @rem(@divTrunc(power, 100), 10);
            power -= 5;
            grid[idx] = power;

            idx += 1;
        }
    }

    var max_power: i32 = 0;
    var max_x: i32 = 0;
    var max_y: i32 = 0;

    y = 1;
    while (y <= (GRID_SIZE - 2)) : (y += 1) {
        var x: i32 = 1;
        while (x <= (GRID_SIZE - 2)) : (x += 1) {
            var power: i32 = 0;
            var dy: i32 = 0;
            while (dy < 3) : (dy += 1) {
                var dx: i32 = 0;
                while (dx < 3) : (dx += 1) {
                    idx = @intCast((y + dy - 1) * GRID_SIZE + (x + dx - 1));
                    power += grid[idx];
                }
            }
            if (power > max_power) {
                max_power = power;
                max_x = x;
                max_y = y;
            }
        }
    }

    std.debug.print("max 3x3 power: {} @ {},{}\n", .{ max_power, max_x, max_y });

    var max_size: i32 = 0;
    max_power = 0;
    max_x = 0;
    max_y = 0;

    y = 1;
    while (y <= GRID_SIZE) : (y += 1) {
        var x: i32 = 1;
        while (x <= GRID_SIZE) : (x += 1) {
            var power: i32 = 0;
            var size: i32 = 1;
            while (size <= GRID_SIZE) : (size += 1) {
                if (x + size > GRID_SIZE)
                    break;
                if (y + size > GRID_SIZE)
                    break;

                var dx: i32 = size - 1;
                var dy: i32 = 0;
                while (dy < size) : (dy += 1) {
                    idx = @intCast((y + dy - 1) * GRID_SIZE + (x + dx - 1));
                    power += grid[idx];
                }

                dx = 0;
                dy = size - 1;
                while (dx < size - 1) : (dx += 1) {
                    idx = @intCast((y + dy - 1) * GRID_SIZE + (x + dx - 1));
                    power += grid[idx];
                }

                if (power > max_power) {
                    max_size = size;
                    max_power = power;
                    max_x = x;
                    max_y = y;
                }
            }
        }
    }

    std.debug.print("max power: {} @ {},{},{}\n", .{ max_power, max_x, max_y, max_size });
}
