const std = @import("std");
const lib = @import("main.zig");

test "golden suite" {
    const allocator = std.testing.allocator;
    const suite_root = "../tyco-test-suite";
    var inputs_dir = try std.fs.cwd().openDir("../tyco-test-suite/inputs", .{ .iterate = true });
    defer inputs_dir.close();
    var it = inputs_dir.iterate();
    while (try it.next()) |entry| {
        if (entry.kind != .file or !std.mem.endsWith(u8, entry.name, ".tyco")) continue;

        const stem = entry.name[0 .. entry.name.len - 5];
        const json_name = try std.fmt.allocPrint(allocator, "{s}.json", .{stem});
        defer allocator.free(json_name);

        const expected_path = try std.fs.path.joinZ(allocator, &.{ suite_root, "expected", json_name });
        defer allocator.free(expected_path);
        const expected_slice = std.mem.sliceTo(expected_path, 0);
        if (!try fileExists(expected_slice)) continue;

        const input_path = try std.fs.path.joinZ(allocator, &.{ suite_root, "inputs", entry.name });
        defer allocator.free(input_path);
        const actual = try lib.loadFile(allocator, input_path);
        defer actual.deinit();

        const expected_json = try readFile(allocator, expected_slice);
        defer allocator.free(expected_json);
        const expected_parsed = try std.json.parseFromSlice(std.json.Value, allocator, expected_json, .{});
        defer expected_parsed.deinit();

        if (!jsonEqual(actual.value, expected_parsed.value)) {
            std.log.err("Mismatch for {s}", .{entry.name});
            return error.TestUnexpectedResult;
        }
    }
}

fn fileExists(path: []const u8) !bool {
    _ = std.fs.cwd().statFile(path) catch |err| {
        if (err == error.FileNotFound) return false;
        return err;
    };
    return true;
}

fn readFile(allocator: std.mem.Allocator, path: []const u8) ![]u8 {
    var file = try std.fs.cwd().openFile(path, .{});
    defer file.close();
    return file.readToEndAlloc(allocator, std.math.maxInt(usize));
}

fn jsonEqual(a: std.json.Value, b: std.json.Value) bool {
    if (std.meta.activeTag(a) != std.meta.activeTag(b)) return false;

    return switch (a) {
        .null => true,
        .bool => |val| val == b.bool,
        .integer => |val| val == b.integer,
        .float => |val| val == b.float,
        .number_string => |val| std.mem.eql(u8, val, b.number_string),
        .string => |val| std.mem.eql(u8, val, b.string),
        .array => |arrA| blk: {
            const arrB = b.array;
            if (arrA.items.len != arrB.items.len) break :blk false;
            var i: usize = 0;
            while (i < arrA.items.len) : (i += 1) {
                if (!jsonEqual(arrA.items[i], arrB.items[i])) break :blk false;
            }
            break :blk true;
        },
        .object => |objA| blk: {
            const objB = b.object;
            if (objA.count() != objB.count()) break :blk false;
            var it = objA.iterator();
            while (it.next()) |entry| {
                const other = objB.get(entry.key_ptr.*) orelse break :blk false;
                if (!jsonEqual(entry.value_ptr.*, other)) break :blk false;
            }
            break :blk true;
        },
    };
}
