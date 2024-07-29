const std = @import("std");

const Status = enum {
    waiting,
    running,
    complete,
};

const Step = struct {
    step: u8,
    dependencies: std.ArrayList(*Step),
    status: Status,
    complete_at: u32,
};

fn stepToIdx(step: u8) usize {
    if (step < 'A' or step > 'Z') {
        @panic("invalid input");
    }
    return @intCast(step - 'A');
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var steps = try allocator.alloc(Step, 26);
    defer {
        for (steps) |*step| {
            step.dependencies.deinit();
        }
        allocator.free(steps);
    }
    for (steps, 0..) |*step, i| {
        step.* = Step{
            .step = @intCast(i + 'A'),
            .dependencies = std.ArrayList(*Step).init(allocator),
            .status = .waiting,
            .complete_at = undefined,
        };
    }

    {
        const file = try std.fs.cwd().openFile("input", .{});
        defer file.close();

        const buf = try file.readToEndAlloc(allocator, std.math.maxInt(usize));
        defer allocator.free(buf);

        var it = std.mem.splitScalar(u8, buf, '\n');
        while (it.next()) |line| {
            if (line.len == 0) continue;

            var idx: usize = std.mem.indexOf(u8, line, "Step ") orelse @panic("invalid input");
            var s = line[idx + 5 ..];

            idx = std.mem.indexOf(u8, s, " must be finished before step ") orelse @panic("invalid input");
            const subject = s[0..idx][0];
            s = s[idx + 30 ..];
            idx = std.mem.indexOf(u8, s, " can begin.") orelse @panic("invalid input");
            const object = s[0..idx][0];

            try steps[stepToIdx(object)].dependencies.append(&steps[stepToIdx(subject)]);
        }
    }

    var order = [_]u8{0} ** 26;
    var i: usize = 0;
    outer: while (true) {
        for (steps) |*step| {
            if (step.status == .complete) continue;

            var ready = true;
            for (step.dependencies.items) |dep| {
                if (dep.status != .complete) {
                    ready = false;
                    break;
                }
            }
            if (ready) {
                step.status = .complete;
                order[i] = step.step;
                i += 1;
                continue :outer;
            }
        }
        break;
    }

    std.debug.print("serial order: {s}\n", .{order});

    for (steps) |*step| {
        step.status = .waiting;
    }

    var t: u32 = 0;
    var workers_available: u32 = 5;
    while (true) {
        for (steps) |*step| {
            if (step.status == .running) {
                if (t >= step.complete_at) {
                    step.status = .complete;
                    workers_available += 1;
                }
            }
        }
        for (steps) |*step| {
            if (workers_available == 0) continue;
            if (step.status == .waiting) {
                var ready = true;
                for (step.dependencies.items) |dep| {
                    if (dep.status != .complete) {
                        ready = false;
                        break;
                    }
                }
                if (ready) {
                    step.status = .running;
                    step.complete_at = t + 61 + step.step - 'A';
                    workers_available -= 1;
                }
            }
        }
        if (workers_available == 5) {
            // no workers were assigned and none are busy,
            // so we must be done
            break;
        }
        t += 1;
    }

    std.debug.print("parallel time: {} seconds\n", .{t});
}
