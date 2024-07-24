const std = @import("std");

const Claim = struct {
    id: u32,
    x: u32,
    y: u32,
    width: u32,
    height: u32,
    overlaps: bool = false,
};

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    var claims = std.ArrayList(Claim).init(allocator);
    defer claims.deinit();

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, @truncate(-1));
        defer allocator.free(buf);

        var it = std.mem.splitScalar(u8, buf, '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;

            var idx: usize = std.mem.indexOf(u8, line, "#") orelse @panic("invalid input");
            var s = line[idx + 1 ..];

            idx = std.mem.indexOf(u8, s, " @ ") orelse @panic("invalid input");
            const id = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 3 ..];
            idx = std.mem.indexOf(u8, s, ",") orelse @panic("invalid input");
            const x = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 1 ..];
            idx = std.mem.indexOf(u8, s, ": ") orelse @panic("invalid input");
            const y = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 2 ..];
            idx = std.mem.indexOf(u8, s, "x") orelse @panic("invalid input");
            const width = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 1 ..];
            const height = try std.fmt.parseInt(u32, s, 10);

            try claims.append(Claim{
                .id = id,
                .x = x,
                .y = y,
                .width = width,
                .height = height,
            });
        }
    }

    var count: u32 = 0;
    const fabric = try allocator.alloc(struct { count: u32, id: u32 }, 1000 * 1000);
    defer allocator.free(fabric);
    @memset(fabric, .{ .count = 0, .id = 0 });

    for (claims.items) |*c| {
        for (c.x..c.x + c.width) |x| {
            for (c.y..c.y + c.height) |y| {
                const idx = (y * 1000) + x;
                const square = &fabric[idx];
                if (square.count == 0) {
                    square.id = c.id;
                } else {
                    if (square.count == 1) {
                        count += 1;
                    }
                    c.overlaps = true;
                    const other_claim = &claims.items[square.id - 1];
                    other_claim.overlaps = true;
                }
                square.count += 1;
            }
        }
    }

    std.debug.print("overlapping squares: {}\n", .{count});

    for (claims.items) |c| {
        if (!c.overlaps) {
            std.debug.print("non-overlapping claim: id {}\n", .{c.id});
        }
    }
}
