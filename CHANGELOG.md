# Changelog
All notable changes to this project will be documented in this file.

## [Unreleased]

## [0.1.0] - 2026-12-04
### Changed
- feat[multi]:初始化 simd 仓库并迁入定长向量原语
  - 迁入 foundations/mpr/simd 的 C++ / Rust / Go / Zig / Python 实现与 testdata 参考值
  - 包路径改为根即包：Go github.com/quant1x/simd、Rust [lib] path = simd.rs、Python package-dir simd = "."
  - 跨语言改名：mpr.simd→simd、mpr::simd→simd（C++ 命名空间）、mpr_simd→simd（Zig 模块与 CMake 目标）
  - 清单：Cargo.toml、pyproject.toml、go.mod、build.zig 与 build.zig.zon、CMakeLists.txt、conanfile.py、CMakePresets.json 与 xsimd 配方
  - 配置：.gitattributes / .editorconfig / .gitignore / .clangd 按新布局修正路径
  - 文档：README.md（仓库形态）、simd.md（模块档案）、AGENTS.md、CONTRIBUTING.md、docs/issues/README.md
  - 验证：python -m simd.probe_test 与 simd.capability_test 全过；go test . 通过；cargo test 54 项通过；zig build test 通过；ctest -R simd 1/1 通过
- docs[multi]:补齐协作规范文档（模块模板 / 工单规范 / 工单档案）
  - 工单：#1
  - 新增 docs/MODULE-TEMPLATE.md：模块 / 单元文档骨架，按本仓口径校准（xsimd 锚点、根即包、必实现 rust 与 go、未引入重复度门禁）
  - 新增 docs/git/issue.md 与 .gitea/ISSUE_TEMPLATE/proposal.md：工单字段三分、标题模板、正文四段、标签本体三维、Codeberg 状态落法、鉴权与收尾关单
  - 新增 docs/issues 工单正文档案，docs/ 与 docs/git/ 各补 README 索引
  - CONTRIBUTING §6.3 改为以模板为骨架唯一来源、§8.1 补标签体系与 docs/git/issue.md 入口；AGENTS.md 补硬约束 14 与工单细则入口；README 的规范一节同步
  - 修正 simd.md 迁移残留：ruff/pyright 命令空目标、go test ./ 改 go test .、zig fmt 参数、覆盖率表错位的行、§2 表头 python（spec）改 python
  - 验证：python -m simd.probe_test 与 simd.capability_test、go test .、cargo test（54 项）、zig build test、ctest -R simd（1/1）全部通过；新增 md 均为 UTF-8 无 BOM、LF
- docs[multi]:补工单 #1 的落地记录
  - 工单：#1
  - docs/issues/1-collaboration-docs.md 追加「## 落地」段：提交号、验证结论与新建的平台标签
  - 验证：仅文档改动，不重跑用例
- release version 0.1.0


[Unreleased]: https://codeberg.org/quant1x/simd/compare/v0.1.0...HEAD
[0.1.0]: https://codeberg.org/quant1x/simd/compare/v0.0.0...v0.1.0
[0.0.0]: https://codeberg.org/quant1x/simd/releases/tag/v0.0.0
