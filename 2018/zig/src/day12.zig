const std = @import("std");

const Rule = struct {
    lhs: [5]bool,
    rhs: bool,
};

const State = struct {
    allocator: std.mem.Allocator,
    state: []bool,
    left: i64,
    right: i64,

    fn init(allocator: std.mem.Allocator, left: i64, right: i64) !State {
        return State{
            .allocator = allocator,
            .state = try allocator.alloc(bool, @intCast(right - left)),
            .left = left,
            .right = right,
        };
    }

    fn deinit(self: *State) void {
        self.allocator.free(self.state);
    }

    fn clone(self: *const State) !State {
        return State{
            .allocator = self.allocator,
            .state = try self.allocator.dupe(bool, self.state),
            .left = self.left,
            .right = self.right,
        };
    }

    fn get(self: *const State, i: i64) bool {
        if (i < self.left or i >= self.right) {
            return false;
        }
        return self.state[@intCast(i - self.left)];
    }

    fn set(self: *State, i: i64, v: bool) void {
        self.state[@intCast(i - self.left)] = v;
    }

    fn get_state_str(self: *const State, allocator: std.mem.Allocator) ![]const u8 {
        const buf = try allocator.alloc(u8, @intCast(self.right - self.left));
        errdefer allocator.free(buf);

        for (self.state, buf) |v, *c| {
            if (v) {
                c.* = '#';
            } else {
                c.* = '.';
            }
        }

        return buf;
    }

    fn calc_sum(self: *const State) i64 {
        var sum: i64 = 0;
        var i = self.left;
        for (self.state) |v| {
            if (v) {
                sum += i;
            }
            i += 1;
        }
        return sum;
    }

    fn advance_gen(self: *const State, rules: []const Rule) !State {
        var next_left: i64 = 0;
        var i = self.left;
        while (i < self.right) : (i += 1) {
            if (self.get(i)) {
                next_left = i - 2;
                break;
            }
        }

        var next_right: i64 = 0;
        i = self.right - 1;
        while (i >= self.left) : (i -= 1) {
            if (self.get(i)) {
                next_right = i + 3;
                break;
            }
        }

        var next_state = try State.init(self.allocator, next_left, next_right);
        errdefer next_state.deinit();

        i = next_left;
        while (i < next_right) : (i += 1) {
            for (rules) |rule| {
                var j: i64 = -2;
                for (rule.lhs) |r| {
                    const v = self.get(i + j);
                    if (v != r) {
                        break;
                    }
                    j += 1;
                } else {
                    next_state.set(i, rule.rhs);
                    break;
                }
            } else {
                next_state.set(i, false);
            }
        }

        return next_state;
    }

    fn translate(self: *State, d: i64) void {
        self.left += d;
        self.right += d;
    }
};

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var state: State = undefined;

    var rules = std.ArrayList(Rule).init(allocator);
    defer rules.deinit();

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, @truncate(-1));
        defer allocator.free(buf);

        var idx: usize = std.mem.indexOf(u8, buf, "initial state: ") orelse @panic("invalid input");
        var s: []const u8 = buf[idx + 15 ..];

        idx = std.mem.indexOf(u8, s, "\n") orelse @panic("invalid input");
        const state_str = s[0..idx];

        state = try State.init(allocator, 0, @intCast(state_str.len));
        errdefer state.deinit();

        for (state_str, 0..) |c, i| {
            if (c == '#') {
                state.set(@intCast(i), true);
            } else if (c == '.') {
                state.set(@intCast(i), false);
            } else {
                @panic("invalid input");
            }
        }

        var it = std.mem.splitScalar(u8, s[idx + 1 ..], '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;

            idx = std.mem.indexOf(u8, line, " => ") orelse @panic("invalid input");

            var lhs: [5]bool = undefined;
            for (line[0..idx], 0..) |c, i| {
                if (c == '#') {
                    lhs[i] = true;
                } else if (c == '.') {
                    lhs[i] = false;
                } else {
                    @panic("invalid input");
                }
            }

            s = line[idx + 4 ..];
            var rhs: bool = undefined;
            if (s[0] == '#') {
                rhs = true;
            } else if (s[0] == '.') {
                rhs = false;
            } else {
                @panic("invalid input");
            }

            try rules.append(Rule{
                .lhs = lhs,
                .rhs = rhs,
            });
        }
    }
    defer state.deinit();

    // {
    //     const state_str = try state.get_state_str(allocator);
    //     defer allocator.free(state_str);
    //     std.debug.print(" 0: {s}\n", .{state_str});
    // }

    const PART1_GENERATIONS = 20;
    for (0..PART1_GENERATIONS) |_| {
        var next_state = try state.advance_gen(rules.items);
        defer next_state.deinit();
        std.mem.swap(State, &state, &next_state);

        // const state_str = try state.get_state_str(allocator);
        // defer allocator.free(state_str);
        // std.debug.print("{:2}: {s}\n", .{ gen + 1, state_str });
    }

    std.debug.print("sum after {} generations: {}\n", .{ PART1_GENERATIONS, state.calc_sum() });

    const PART2_GENERATIONS = 50000000000;
    for (PART1_GENERATIONS..PART2_GENERATIONS) |gen| {
        var next_state = try state.advance_gen(rules.items);
        defer next_state.deinit();

        if (std.mem.eql(bool, state.state, next_state.state)) {
            std.debug.print("found stable pattern after {} generations\n", .{gen + 1});
            const diff = next_state.left - state.left;
            const iters_left: i64 = @intCast(PART2_GENERATIONS - gen);
            state.translate(iters_left * diff);
            break;
        }

        std.mem.swap(State, &state, &next_state);

        // if (gen % 100000 == 99999) {
        //     const state_str = try state.get_state_str(allocator);
        //     defer allocator.free(state_str);
        //     std.debug.print("{:2}: {s}\n", .{ gen + 1, state_str });
        // }
    }

    std.debug.print("sum after {} generations: {}\n", .{ PART2_GENERATIONS, state.calc_sum() });
}
