// Copyright (C) 2026 Quant1X <wangfengxy@sina.cn>
// SPDX-License-Identifier: MIT

const std = @import("std");

// Zig 侧的构建入口：暴露模块，并把离线用例挂到 `zig build test`。

const TestCase = struct {
    name: []const u8,
    path: []const u8,
    /// 用例链接按 AVX2 + FMA 单独编译的目标文件（双对象路径）。
    avx2_object: bool = false,
};

const offline_tests = [_]TestCase{
    .{ .name = "simd", .path = "simd_test.zig" },
    .{ .name = "simd_avx2", .path = "simd_avx2_test.zig", .avx2_object = true },
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // 对外模块：消费者用 `@import("simd")` 拿到公开声明。
    _ = b.addModule("simd", .{
        .root_source_file = b.path("simd.zig"),
        .target = target,
        .optimize = optimize,
    });

    // 双对象路径: AVX2 核按含 avx2 + fma 的 -mcpu 单独编成目标文件, 由用例链接。
    const avx2_object: ?*std.Build.Step.Compile = if (target.result.cpu.arch == .x86_64) blk: {
        const avx2_target = b.resolveTargetQuery(.{
            .cpu_arch = .x86_64,
            .os_tag = target.result.os.tag,
            .abi = target.result.abi,
            .cpu_features_add = std.Target.x86.featureSet(&.{ .avx, .avx2, .fma }),
        });
        break :blk b.addObject(.{
            .name = "simd_avx2",
            .root_module = b.createModule(.{
                .root_source_file = b.path("simd_avx2_abi.zig"),
                .target = avx2_target,
                .optimize = optimize,
            }),
        });
    } else null;

    const test_step = b.step("test", "运行全部离线用例");
    for (offline_tests) |item| {
        if (item.avx2_object and avx2_object == null) continue;
        const module = b.createModule(.{
            .root_source_file = b.path(item.path),
            .target = target,
            .optimize = optimize,
        });
        if (item.avx2_object) module.addObject(avx2_object.?);
        const artifact = b.addTest(.{
            .name = item.name,
            .root_module = module,
        });
        test_step.dependOn(&b.addRunArtifact(artifact).step);
    }
}
