const std = @import("std");

fn react(input: []u8) usize {
    if (input.len > 1) {
        var i: usize = 0;
        var j: usize = 1;
        outer: while (true) {
            const cur: i8 = @intCast(input[i]);
            const next: i8 = @intCast(input[j]);
            if (@abs(next - cur) == 32) {
                input[i] = 0;
                input[j] = 0;
                while (input[i] == 0) {
                    if (i == 0) {
                        i = j + 1;
                        if (i == input.len) break :outer;
                        while (input[i] == 0) {
                            i += 1;
                            if (i == input.len) break :outer;
                        }
                        j = i + 1;
                        if (j == input.len) break :outer;
                        break;
                    }
                    i -= 1;
                }
                while (input[j] == 0) {
                    j += 1;
                    if (j == input.len) break :outer;
                }
            } else {
                i = j;
                j += 1;
                if (j == input.len) break;
                while (input[j] == 0) {
                    j += 1;
                    if (j == input.len) break :outer;
                }
            }
        }
    }

    var length: usize = 0;
    for (input) |u| {
        if (u != 0) {
            length += 1;
        }
    }
    return length;
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    const buf: []u8 = blk: {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        break :blk try file.readToEndAlloc(allocator, @truncate(-1));
    };
    defer allocator.free(buf);

    const input = @constCast(std.mem.trimRight(u8, buf, &[_]u8{ 0, '\r', '\n' }));

    const units_left = react(input);
    std.debug.print("length: {}\n", .{units_left});

    const new_input = try allocator.alloc(u8, input.len);
    defer allocator.free(new_input);

    var min_length = input.len;
    var min_unit: u8 = 0;
    var unit: u8 = 'a';
    while (unit <= 'z') : (unit += 1) {
        @memcpy(new_input, input);
        for (new_input) |*u| {
            if (u.* == unit or u.* == unit - 32) {
                u.* = 0;
            }
        }
        const length = react(new_input);
        if (length < min_length) {
            min_length = length;
            min_unit = unit;
        }
    }

    std.debug.print("minimum length: {} (problematic unit: {c})\n", .{ min_length, min_unit });
}
