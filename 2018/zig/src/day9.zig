const std = @import("std");

var allocator: std.mem.Allocator = undefined;

const List = std.DoublyLinkedList(u32);

fn next_wrapping(list: *List, node: *List.Node) ?*List.Node {
    if (node.next) |n| {
        return n;
    } else {
        return list.first;
    }
}

fn prev_wrapping(list: *List, node: *List.Node) ?*List.Node {
    if (node.prev) |n| {
        return n;
    } else {
        return list.last;
    }
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    allocator = gpa.allocator();

    var players: []u32 = undefined;
    var max_marble: usize = undefined;

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, std.math.maxInt(usize));
        defer allocator.free(buf);

        const buf2 = std.mem.trimRight(u8, buf, &[_]u8{ '\r', '\n' });

        var idx: usize = 0;
        var s = buf2;

        idx = std.mem.indexOf(u8, s, " players; last marble is worth ") orelse @panic("invalid input");
        const player_count = try std.fmt.parseInt(usize, s[0..idx], 10);
        players = try allocator.alloc(u32, player_count);
        @memset(players, 0);
        s = s[idx + 31 ..];
        idx = std.mem.indexOf(u8, s, " points") orelse @panic("invalid input");
        max_marble = try std.fmt.parseInt(u32, s[0..idx], 10);
    }
    defer allocator.free(players);

    var circle = List{};
    defer {
        var node = circle.first;
        while (node) |n| {
            node = n.next;
            allocator.destroy(n);
        }
    }

    // add marble 0
    {
        const node = try allocator.create(List.Node);
        node.data = 0;
        circle.append(node);
    }

    var current_marble = circle.first.?;
    var m: u32 = 1;
    var i: usize = 0;
    while (m <= max_marble) : (m += 1) {
        i = (i + 1) % players.len;

        if (m % 23 == 0) {
            const player = &players[i];
            player.* += m;
            for (0..6) |_| {
                current_marble = prev_wrapping(&circle, current_marble).?;
            }
            const delete_marble = prev_wrapping(&circle, current_marble).?;
            player.* += delete_marble.data;
            circle.remove(delete_marble);
            allocator.destroy(delete_marble);
        } else {
            current_marble = next_wrapping(&circle, current_marble).?;

            const new_marble = try allocator.create(List.Node);
            new_marble.data = m;
            circle.insertAfter(current_marble, new_marble);
            current_marble = new_marble;
        }
    }

    var max_score: u32 = 0;
    for (players) |p| {
        if (p > max_score) {
            max_score = p;
        }
    }
    std.debug.print("winning score: {}\n", .{max_score});
}
