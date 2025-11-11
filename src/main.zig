const std = @import("std");
const ffi = @cImport({
    @cInclude("tyco_c.h");
});

pub const TycoError = error{ Tyco };

pub fn loadFile(allocator: std.mem.Allocator, path: [:0]const u8) TycoError!std.json.Parsed(std.json.Value) {
    var result = ffi.tyco_parse_file_json(path);
    defer ffi.tyco_json_result_free(&result);
    if (result.status != ffi.TYCO_OK or result.json == null) {
        const message = if (result.@"error" != null) std.mem.span(result.@"error") else "Unknown error";
        std.log.err("Tyco parse error: {s}", .{message});
        return error.Tyco;
    }
    const jsonSlice = std.mem.span(result.json);
    const parsed = std.json.parseFromSlice(std.json.Value, allocator, jsonSlice, .{}) catch |err| {
        std.log.err("JSON parse error: {s}", .{@errorName(err)});
        return error.Tyco;
    };
    return parsed;
}

pub fn loadString(allocator: std.mem.Allocator, content: [:0]const u8, name: [:0]const u8) TycoError!std.json.Parsed(std.json.Value) {
    var result = ffi.tyco_parse_string_json(content, name);
    defer ffi.tyco_json_result_free(&result);
    if (result.status != ffi.TYCO_OK or result.json == null) {
        const message = if (result.@"error" != null) std.mem.span(result.@"error") else "Unknown error";
        std.log.err("Tyco parse error: {s}", .{message});
        return error.Tyco;
    }
    const jsonSlice = std.mem.span(result.json);
    const parsed = std.json.parseFromSlice(std.json.Value, allocator, jsonSlice, .{}) catch |err| {
        std.log.err("JSON parse error: {s}", .{@errorName(err)});
        return error.Tyco;
    };
    return parsed;
}
