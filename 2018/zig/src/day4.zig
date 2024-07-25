const std = @import("std");

const Event = enum {
    begin_shift,
    fall_asleep,
    wake_up,
};

const Record = struct {
    year: u32,
    month: u32,
    day: u32,
    minute: u32,
    hour: u32,
    guard: u32,
    event: Event,
};

fn recordCmp(_: void, a: Record, b: Record) bool {
    if (a.year != b.year) {
        return a.year < b.year;
    }
    if (a.month != b.month) {
        return a.month < b.month;
    }
    if (a.day != b.day) {
        return a.day < b.day;
    }
    if (a.hour != b.hour) {
        return a.hour < b.hour;
    }
    if (a.minute != b.minute) {
        return a.minute < b.minute;
    }
    return false;
}

fn strategy1(allocator: std.mem.Allocator, records: *std.ArrayList(Record)) !void {
    var sleep_map = std.AutoArrayHashMap(u32, u32).init(allocator);
    defer sleep_map.deinit();

    var guard: ?u32 = null;
    for (records.items, 0..) |*r, i| {
        if (r.event == .begin_shift) {
            guard = r.guard;
        } else {
            r.guard = guard orelse @panic("invalid input");
        }

        if (r.event == .wake_up) {
            if (i == 0) @panic("invalid input");
            const prev_r = records.items[i - 1];
            if (prev_r.event != .fall_asleep) @panic("invalid input");
            if (r.hour != 0) @panic("invalid input");
            if (prev_r.hour != 0) @panic("invalid input");
            const sleep_time = r.minute - prev_r.minute;
            const v = try sleep_map.getOrPutValue(r.guard, 0);
            v.value_ptr.* += sleep_time;
        }
    }

    var sleepy_guard: u32 = 0;
    var max_sleep: u32 = 0;

    var it = sleep_map.iterator();
    while (it.next()) |e| {
        const k = e.key_ptr.*;
        const v = e.value_ptr.*;
        if (v > max_sleep) {
            max_sleep = v;
            sleepy_guard = k;
        }
    }

    var minute_map = try allocator.alloc(u32, 60);
    defer allocator.free(minute_map);
    @memset(minute_map, 0);

    for (records.items, 0..) |r, i| {
        if (r.event == .wake_up and r.guard == sleepy_guard) {
            const start_min = records.items[i - 1].minute;
            const end_min = r.minute;
            for (start_min..end_min) |j| {
                minute_map[j] += 1;
            }
        }
    }

    var sleep_min: u32 = 0;
    var max_sleep_min: u32 = 0;
    for (minute_map, 0..) |m, i| {
        if (m > max_sleep_min) {
            sleep_min = @intCast(i);
            max_sleep_min = m;
        }
    }

    std.debug.print("strategy 1: guard #{}, minute {}, ans {}\n", .{ sleepy_guard, sleep_min, sleepy_guard * sleep_min });
}

fn strategy2(allocator: std.mem.Allocator, records: *std.ArrayList(Record)) !void {
    var sleep_map = std.AutoArrayHashMap(struct { min: u32, guard: u32 }, u32).init(allocator);
    defer sleep_map.deinit();

    var guard: ?u32 = null;
    for (records.items, 0..) |*r, i| {
        if (r.event == .begin_shift) {
            guard = r.guard;
        } else {
            r.guard = guard orelse @panic("invalid input");
        }

        if (r.event == .wake_up) {
            if (i == 0) @panic("invalid input");
            const prev_r = records.items[i - 1];
            if (prev_r.event != .fall_asleep) @panic("invalid input");
            if (r.hour != 0) @panic("invalid input");
            if (prev_r.hour != 0) @panic("invalid input");
            const start_min = prev_r.minute;
            const end_min = r.minute;
            for (start_min..end_min) |j| {
                const v = try sleep_map.getOrPutValue(.{ .min = @intCast(j), .guard = r.guard }, 0);
                v.value_ptr.* += 1;
            }
        }
    }

    var sleepy_guard: u32 = 0;
    var sleep_min: u32 = 0;
    var max_sleep: u32 = 0;

    var it = sleep_map.iterator();
    while (it.next()) |e| {
        const k = e.key_ptr.*;
        const v = e.value_ptr.*;
        if (v > max_sleep) {
            max_sleep = v;
            sleepy_guard = k.guard;
            sleep_min = k.min;
        }
    }

    std.debug.print("strategy 2: guard #{}, minute {}, ans {}\n", .{ sleepy_guard, sleep_min, sleepy_guard * sleep_min });
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    var records = std.ArrayList(Record).init(allocator);
    defer records.deinit();

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, @truncate(-1));
        defer allocator.free(buf);

        var it = std.mem.splitScalar(u8, buf, '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;

            var idx: usize = std.mem.indexOf(u8, line, "[") orelse @panic("invalid input");
            var s = line[idx + 1 ..];

            idx = std.mem.indexOf(u8, s, "-") orelse @panic("invalid input");
            const year = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 1 ..];
            idx = std.mem.indexOf(u8, s, "-") orelse @panic("invalid input");
            const month = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 1 ..];
            idx = std.mem.indexOf(u8, s, " ") orelse @panic("invalid input");
            const day = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 1 ..];
            idx = std.mem.indexOf(u8, s, ":") orelse @panic("invalid input");
            const hour = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 1 ..];
            idx = std.mem.indexOf(u8, s, "] ") orelse @panic("invalid input");
            const minute = try std.fmt.parseInt(u32, s[0..idx], 10);
            s = s[idx + 2 ..];

            var event: Event = undefined;
            var guard: u32 = undefined;
            if (std.mem.eql(u8, s, "wakes up")) {
                event = .wake_up;
            } else if (std.mem.eql(u8, s, "falls asleep")) {
                event = .fall_asleep;
            } else {
                event = .begin_shift;
                idx = std.mem.indexOf(u8, s, "Guard #") orelse @panic("invalid input");
                s = s[idx + 7 ..];

                idx = std.mem.indexOf(u8, s, " begins shift") orelse @panic("invalid input");
                guard = try std.fmt.parseInt(u32, s[0..idx], 10);
            }

            try records.append(Record{
                .year = year,
                .month = month,
                .day = day,
                .hour = hour,
                .minute = minute,
                .guard = guard,
                .event = event,
            });
        }
    }

    std.mem.sort(Record, records.items, {}, recordCmp);

    try strategy1(allocator, &records);
    try strategy2(allocator, &records);
}
