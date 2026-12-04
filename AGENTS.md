# AGENTS.md — 智能体入口

> **本仓的规范源是 [CONTRIBUTING.md](CONTRIBUTING.md)**：目录布局、命名与注释、文档、测试、变更流程、
> git 提交与工作准则全在那里。本文件只做三件事 —— 告诉 AI 该读什么、哪些线不能踩、改完怎么验。
> **与 CONTRIBUTING.md 冲突时以后者为准**。

本仓 `simd` 是单模块多语言仓库：定长向量上的 batch 原语，语义锚点是 C++ 的 xsimd 14.3.0
（Rust / Go / Zig 为对等实现，Python 只承担本机能力探测与构建期特化）。

## 1. 开工前必读

按顺序读，读完再动手：

| 顺序 | 读什么 | 为什么 |
| --- | --- | --- |
| 1 | [CONTRIBUTING.md](CONTRIBUTING.md) | 规范全集：布局、命名、注释、文档、测试、工单、提交 |
| 2 | [simd.md](simd.md) | 模块口径、跨语言功能对照、测试与已知缺口（§5 TODO） |
| 3 | [README.md](README.md) 的「仓库形态」 | 各语言包路径怎么对应到目录 |
| 4 | 改动语言的对等实现与对拍用例 | 期望值的唯一来源是 `testdata/` 参考值，不是"某语言实现" |

## 2. 硬约束

| # | 约束 | 细则 |
| --- | --- | --- |
| 1 | **根即包**：源码与包以项目根为基准，**不建 `src/` 与 `include/`** | [§3.1](CONTRIBUTING.md#31-根即包) |
| 2 | 包路径三方同形：Go `github.com/quant1x/simd`（`package simd`）、Rust `simd::`（`[lib] path = "simd.rs"`）、Python `simd`（`package-dir` 把仓库根映射为包） | [§3.1](CONTRIBUTING.md#31-根即包) |
| 3 | **语义以 xsimd 14.3.0 为锚点**：改语义要同批改实现、用例与 `testdata/` 参考值 | [§1](CONTRIBUTING.md#1-项目定位与核心概念) |
| 4 | **工单正文落 `docs/issues/`**：一条工单一个 `<工单号>-<slug>.md`，与 Codeberg Issue 同源（模板 `.gitea/ISSUE_TEMPLATE/proposal.md`，四段缺一段即未定义完成）；标题与标签按 [docs/git/issue.md](docs/git/issue.md)；落地后补「## 落地」并关单 | [§8.1](CONTRIBUTING.md#81-先建单工单正文落-docsissues) |
| 5 | **测试脚本、实验性代码、产出物全落 `temp/`**，层级复刻源码；`temp/` 已被 git 忽略，不入库、不进提交、文档不引用 | [§3.5](CONTRIBUTING.md#35-temp仓库的垃圾站) |
| 6 | 跟着代码走的**正式用例仍在原位**（`*_test.go` 必须在包目录、Rust 内联、`*_test.zig`、`*_test.cpp`、`*_test.py`） | [§7.1](CONTRIBUTING.md#71-入库用例跟代码走) |
| 7 | Python 用例包化跑：`python -m simd.<模块>_test`（开发期先 `pip install -e .`），不要 `pytest <目录>` | [§5.5](CONTRIBUTING.md#55-python-包形态与导入) |
| 8 | Go 用例在包目录跑：`go test .`；用例按相对路径读 `testdata/` | [§7.1](CONTRIBUTING.md#71-入库用例跟代码走) |
| 9 | 注释只说「是什么 / 怎么做」，变更叙事留给提交信息 | [§5.1](CONTRIBUTING.md#51-注释只说是什么怎么做) |
| 10 | 文件编码 UTF-8 无 BOM、LF、末尾一个换行；`.bat` / `.cmd` 例外（GBK + CRLF） | [§5.7](CONTRIBUTING.md#57-文件编码与行尾) |
| 11 | 调试开关一律 `debug_` 前缀（如 `debug_no_avx2=1 go test .`） | [§5.3](CONTRIBUTING.md#53-调试开关) |
| 12 | 提交信息主题 `<type>[<language>]:<中文摘要>`，正文首条写工单号；Windows 下写 `.git/commit-msg.tmp` 再 `git commit -F` | [§10](CONTRIBUTING.md#10-git-提交规范) |
| 13 | **不擅自 `git commit` / `push` / `rebase`**；拉取远端用 `git pull --rebase` | [§10.3](CONTRIBUTING.md#103-禁止事项) |
| 14 | 模块 / 单元 `.md` 从 **`docs/MODULE-TEMPLATE.md`** 复制改名（标题 + 五节，缺节视为未完成），不在模板之外另起结构 | [§6.3](CONTRIBUTING.md#63-模块-md-的五节结构) |

## 3. 常用命令

| 目的 | 命令 |
| --- | --- |
| Python 用例 | `python -m simd.probe_test`、`python -m simd.capability_test` |
| Python 静态检查 | `python -m ruff check .`、`python -m pyright .` |
| Go 用例 | `go test .`；兜底路径 `debug_no_avx2=1 go test .`；基准 `go test . -bench .` |
| Rust 用例 | `cargo test`；静态检查 `cargo fmt --check`、`cargo clippy --all-targets -- -D warnings` |
| Zig 用例 | `zig build test`（单文件 `zig test simd_test.zig`） |
| C++ 构建与用例 | `conan create third_party/conan/xsimd`（一次），再 `conan install . -s build_type=Release -s compiler.runtime=dynamic`、`cmake --preset release-dynamic`、`cmake --build --preset release-dynamic`、`ctest --test-dir build/release-dynamic -C Release -R simd` |
| 参考值重生成 | `cmake --build --preset release-dynamic --target simd_ref`，见 simd.md §4.6 |
| 能力清单 | `python -m simd.probe`（`--output cap.json` 落文件） |
| 工单 | `labs-git-issue create --body-file docs/issues/<工单号>-<slug>.md`、`... show --index <工单号>`、`... edit --index <工单号> --state closed --label status/done` |

## 4. 交付前自检

1. **对拍**：改动的运算与 `testdata/` 参考值逐位比对过（不是「看起来一样」）；差异要么改实现，要么先与用户商定改锚点。
2. **用例**：受影响的各语言用例都跑过，跳过项要能说明原因。
3. **静态检查**：`ruff` / `pyright`、`cargo fmt` / `clippy`、`gofmt` / `go vet`、`zig fmt` 无新增告警。
4. **文档**：`simd.md` 的功能表、测试表、TODO 与实际一致；新增文件在 README 的文件表里补一行；工单文件已补「## 落地」。
5. **落点**：临时脚本与产物都在 `temp/` 下（没混进源码目录），文档与提交信息没有引用 `temp/` 路径。
6. **编码**：UTF-8 无 BOM、LF、末尾换行（提交前的 `pre-commit` 钩子会拦新混入的 BOM）。
