# SIMD — 协作规范

> **本文件是本仓库唯一的规范源**：目录布局、命名与注释、文档、测试、变更流程、git 提交与工作准则
> 全部在这里。根目录的 [AGENTS.md](AGENTS.md) 只是面向 AI 的入口索引（读什么、哪些线不能踩、
> 改完怎么验）；与本文件冲突时**以本文件为准**。
> 构建与用例的具体命令见 [README.md](README.md)；模块语义、功能对照、测试与 TODO 见 [simd.md](simd.md)。

simd 是**单模块多语言库**：同一套 batch 语义，以 C++ 的 xsimd 14.3.0 为语义锚点，Rust / Go / Zig
为对等实现，C++ 侧另有薄封装，Python 只承担本机能力探测与构建期特化。

## 目录

| 节 | 主题 | 你大概想找 |
| --- | --- | --- |
| [1](#1-项目定位与核心概念) | 项目定位与核心概念 | 锚点 / 对等实现 / 参考值 |
| [2](#2-语言与版本基线) | 语言与版本基线 | 最低版本、语言角色、术语口径 |
| [3](#3-目录与多语言布局) | 目录与多语言布局 | 根即包、同名不同后缀、`temp/` |
| [4](#4-命名与契约) | 命名与契约 | snake_case、C++ 命名空间、Rust 可见性、标量宽度 |
| [5](#5-代码规范) | 代码规范 | 注释、调试开关、导入、编码、卡点 |
| [6](#6-文档规范) | 文档规范 | `README.md`、模块 `.md`、`docs/`、文件名串形 |
| [7](#7-测试规范) | 测试规范 | 入库用例、对拍、边界优先、`temp/` |
| [8](#8-变更流程) | 变更流程 | 先建单、工单落 `docs/issues/`、提案 |
| [9](#9-版本与发布) | 版本与发布 | tag、setuptools_scm、autochangelog |
| [10](#10-git-提交规范) | git 提交规范 | 主题模板、正文、Windows 传参、禁止事项 |
| [11](#11-工作准则) | 工作准则 | 编码前思考、简洁优先、精准修改、目标驱动 |

---

## 1. 项目定位与核心概念

SIMD 的难点不是"算得快"，而是**各语言算得一样**：同一批 lane、同一个 NaN 取舍、同一条归约顺序，
换一门语言就换一套结果，下游所有对拍与性能结论都不成立。本仓把这类语义钉在一个锚点上，再用四门
语言的对等实现去兑现它。

| 概念 | 含义 | 载体 |
| --- | --- | --- |
| 语义锚点 | 唯一的语义权威，含参考值生成器 | C++ xsimd 14.3.0 + `simd_xsimd_ref.cpp` |
| 对等实现 | 按锚点逐项落地、行为逐位一致的实现 | `simd.rs` / `simd.go` / `simd.zig` |
| 参考值 | 锚点在 AVX2 + FMA 下的输出，各语言对拍的唯一期望值来源 | `testdata/*.txt` |
| 契约 | 批宽、NaN 取舍、溢出与取整等跨语言约定 | [simd.md](simd.md) §2 的口径段 |

设计原则（违反即视为缺陷）：

- **锚点先行**：语义先在锚点（xsimd）上确定并产出参考值，再落到各语言；不得由某门语言反推语义。
- **同义同名**：运算名、类型名跨语言按语义名对齐，便于按名字回溯。
- **冲突以锚点为准**：两侧结果不一致时，修正方向永远是改非锚点实现；确认锚点口径变了，才重生成参考值。
- **一次提交同步到位**：语义改动与受影响实现、用例、`testdata/` 参考值、[simd.md](simd.md) 同批提交。

## 2. 语言与版本基线

### 2.1 最低版本

| 语言 | 最低版本 | 权威出处 |
| --- | --- | --- |
| Python | 3.12+ | `pyproject.toml` 的 `requires-python` |
| Rust | 1.100.1（edition 2024） | `rust-toolchain.toml` 的 `channel` |
| Go | 1.27+ | `go.mod` 的 `go` 指令 |
| C++ | C++20，MSVC v143（19.4x） | 根 `CMakeLists.txt` 与 `conanfile.py` |
| Zig | 0.17.1+ | `build.zig.zon` 的 `minimum_zig_version` |

- 不得使用高于基线要求的语言特性与 API；确实需要时，同批提升基线并更新对应清单。
- 版本基线变更时同批更新本表与 [README.md](README.md)。`pyproject.toml` 的
  `[tool.pyright] pythonVersion` 是**类型检查目标**，不是运行基线。
- C++ 只以 **MSVC v143 + CMake ≥ 3.25 + Conan 2** 为验证环境；GCC / Clang 未纳入验证矩阵。

### 2.2 语言角色

| 语言（角色） | 职责 | 载体 |
| --- | --- | --- |
| **C++（锚点）** | 语义权威、参考值生成、薄封装 | `simd_xsimd.h`、`simd_xsimd_ref.cpp`、`third_party/conan/xsimd` |
| **Rust（生产）** | 面向服务的实现，通用路径 + AVX2 核 | `simd.rs`（crate 根）、`simd_generic.rs`、`simd_amd64.rs` |
| **Go（工具链 / 对等）** | 切片 API，amd64 汇编核 + Go 兜底 | `simd.go`、`simd_amd64.s`、`simd_arm64.s` |
| **Zig（技术储备）** | 对等实现，编译期选核 | `simd.zig`、`simd_generic.zig`、`simd_avx2_abi.zig` |
| **Python（探测）** | 本机能力探测与分派层生成，不参与向量语义 | `probe.py`、`capability.py`、`dispatch_gen.py` |

- **本仓不走"Python spec → Rust 生产"的默认路线**：语义锚点是 xsimd，Python 列在功能表里保留占位
  但不参与判定。
- **必实现语言是 `rust` 与 `go`**；`cpp` 是锚点本体（薄封装随锚点走），`zig` 为对等/储备。
  可选语言未落地时对照表留 `—`，不改变该行状态，但列与行照留。
- **对照表列序固定** `python → rust → c++ → go → zig`，不因角色调整而改。
- **不得把某门语言当成全部语言的语义源头**（反例：文档写"以 Go 实现为基准"）。

### 2.3 术语：语义与实现

- **语义只谈"是否相同"**：行为、契约、默认值、失败约定只有**相同 / 不同**（可写"一致 / 等价 /
  有差异"）。**不存在"语义同构"** —— 含义是抽象的，没有可供映射的结构。
- **"同构 / 异构"只用于实现**：它描述代码的结构与形式（类型系统、内存布局、指令选择）。本仓
  Rust / Go / C++ / Zig 的实现都是原生代码，**结构不同 = 实现异构**；对外行为必须**语义相同**。
- 标准表述："实现异构、语义相同"；判断依据是锚点与 `testdata/` 参考值，不写"参考某语言实现"。

## 3. 目录与多语言布局

### 3.1 根即包

源码与包**一律以项目根为基准**，**不设 `src/` 与 `include/`**：一门语言一个入口文件，其余按功能
前缀平铺或按需分子目录。

| 语言 | 包路径 / 入口 | 清单落点 |
| --- | --- | --- |
| Go | `github.com/quant1x/simd`，`package simd` 位于仓库根 | `go.mod` |
| Rust | `simd::`，crate 根 `simd.rs`（`[lib] path = "simd.rs"`） | `Cargo.toml` |
| Python | `simd`，`[tool.setuptools.package-dir] simd = "."` 把仓库根映射为包 | `pyproject.toml` |
| C++ | `#include "simd_xsimd.h"`，仓库根即 include 根 | `CMakeLists.txt` + `conanfile.py` |
| Zig | `@import("simd")`，模块根 `simd.zig` | `build.zig` / `build.zig.zon` |

**导入 / 包含路径本身属于语义**：Go 的导入路径就是模块路径本身（不再套一层同名目录）；Python 的
`import simd` 对应仓库根。路径一变，下游全部要改，因此路径变更按破坏性变更走（§8.2）。

### 3.2 同一功能平铺、同名不同后缀

同一功能的各语言实现放同一目录，只换后缀、不按语言拆目录：

```text
simd/
├── simd.rs              # Rust crate 根（对外 API）
├── simd_generic.rs      # Rust 通用实现
├── simd_amd64.rs        # Rust AVX2 核
├── simd.go              # Go 入口
├── simd_amd64.s         # Go 汇编核
├── simd.zig             # Zig 入口
├── simd_generic.zig     # Zig 通用实现
├── simd_xsimd.h         # C++ 薄封装
├── testdata/            # 参考值（对拍唯一期望值来源）
└── temp/                # 垃圾站，不入库（§3.5）
```

**不得**按语言拆目录（`rust/`、`go/`）把同一功能物理隔开 —— 同目录并列才能形成"看到 `simd.rs`
顺手去看 `simd.go`"的对照。

**跨语言词干一字不差**：同一语义的文件名不得给某一门语言加 `_` 前缀或其它语言特有记号；只有**没有
跨语言对等物**的单语言文件才可以带语言记号（如 `dispatch_gen.py` 只服务 Go 分派层、`probe.py` 只服务
探测）。

### 3.3 包的登记

- **Go**：包路径 = 目录路径，无额外登记；新增子包时目录即成包。
- **Rust**：新增子模块在 `simd.rs` 里声明（`mod x;`），子模块文件与 crate 根同目录。
- **Python**：`pyproject.toml` 的 `packages` 逐项列出；**新增子包必须同批登记**，否则装出来的包缺模块。
- **Zig**：`build.zig` 的模块与用例、`build.zig.zon` 的 `paths` 需同批覆盖新增文件（漏登记会让
  打包哈希与用例集不一致）。
- **C++**：新增源文件在 `CMakeLists.txt` 里挂目标。

### 3.4 文件命名

- 源代码沿用 `snake_case` 词干 + 语言后缀（`simd_amd64.s`）；功能名唯一时不加多余前缀。
- **本仓自有的 C++ 头文件一律 `.h`，禁止 `.hpp`**；源文件用 `.cpp`。
- **本仓自有的 YAML 一律 `.yaml`，禁止 `.yml`**；`docs/` 下的外部资料不受此约束。
- 文档文件名见 §6.6。

### 3.5 `temp/`：仓库的垃圾站

**测试脚本、实验性质的代码、一切产出物都落仓库根 `temp/`，且 git 不跟踪它。**

- **收什么**：一次性验证与对拍脚本、性能试验与临时基准、原型代码、构建与生成产物（导出的参考值、
  截图、日志、dump）、半成品草稿。
- **不收什么**：跟着代码走的**正式用例**属于源码，仍在原位 —— Go 的 `*_test.go`（必须在包目录内）、
  Rust 的 `#[cfg(test)] mod tests`（必须在 `simd.rs` 内）、Zig 的 `*_test.zig`、C++ 的
  `simd_xsimd_test.cpp`、Python 的 `*_test.py`。这是语言机制决定的，不是"测试可以散落在源码树"的许可。
- **层级复刻源码结构，禁止扁平堆在 `temp/` 根**：验证 `simd.go` 的临时脚本写
  `temp/simd_check.go`；跨文件的全仓审计写 `temp/scripts/`。产物与产生它的脚本同目录。
- **只写项目内**：脚本、临时文件、导出物一律落 `temp/`，**不得写到项目目录之外** —— 家目录、桌面、
  系统临时目录（`%TEMP%` / `/tmp`）、外部仓库一律不写。确需写到项目外时，必须先得到用户明确要求，
  并在回复里点名路径。
- **不入库、不进提交**：`temp/` 已在 `.gitignore` 中。里面允许乱，但只允许在 `temp/` 里乱 ——
  不要把它塞进源码目录，会被下一个人当成契约。
- **文档、代码与提交信息不得引用 `temp/` 里的路径**（那条路径在别人机器上不存在）：有长期价值的
  用例收敛成 §7.1 的正式用例，有长期价值的资料落 `docs/`（§6.5）。
- 与 `target/`、`build/`、`.zig-cache/`、`__pycache__/`、`_version.py` 这类**工具链产物**区分：后者由
  工具与 `.gitignore` 自己管理，不手工挪进 `temp/`。

## 4. 命名与契约

### 4.1 总纲：snake_case 优先

只要目标语言允许小写蛇形，公开函数名**一律 snake_case**，不得用 lowerCamel / PascalCase。
两处例外是语言惯例或语言规则的产物，不是风格偏好。

跨语言"命名一致"指**语义名一致**，不是字形一致：

| 语言 | 公开函数 | 说明 |
| --- | --- | --- |
| Rust / C++ / Python | `reduce_add` | 必须蛇形 |
| Zig | `reduceAdd` | Zig 的公开符号按社区惯例写 camelCase，语义名与 `reduce_add` 逐词对应 |
| Go | `ReduceAddF32` / `ReduceAddF64` | 导出标识符须大写开头，并按元素类型加后缀，逐词对应 |

**禁止**反过来说"要与 Go 同名"而让 Rust / C++ 保留驼峰。

### 4.2 代码内书写惯例

| 语言 | 类型 / 类 | 函数 / 方法 | 变量 / 字段 | 常量 / 枚举成员 |
| --- | --- | --- | --- | --- |
| Python | PascalCase | snake_case | snake_case | UPPER_SNAKE |
| Rust | PascalCase | snake_case | snake_case | 变体 PascalCase、`const` SCREAMING_SNAKE |
| Go | PascalCase | PascalCase（导出）/ camelCase（私有） | camelCase（严禁蛇形） | PascalCase |
| C++ | PascalCase | snake_case | snake_case | UPPER_SNAKE |
| Zig | PascalCase | camelCase（Zig 无蛇形惯例） | camelCase | UPPER_SNAKE |

### 4.3 C++ 命名空间与头文件

- **命名空间就是 `simd`**（与包路径同形），不另立二级命名空间。
- **头文件引用**：一律引号形式、只写文件名 —— `#include "simd_xsimd.h"`。构建的 include 根是仓库根，
  源码树与安装布局都命中这一形态；**禁止** `"../simd_xsimd.h"` 这类逐级回溯写法。第三方与标准库仍用
  尖括号。
- **头文件守卫**统一 `#pragma once`。

### 4.4 Rust 模块树与可见性

- crate 根是 `simd.rs`，子模块 `simd_generic.rs` / `simd_amd64.rs` 用 `mod` 声明；`simd_amd64` 只在
  `x86_64` 目标下编入。
- **公开面最小化**：`pub` 只给 crate 外真正需要的项；模块间共享用 `pub(crate)`。新增 `pub` 条目等于
  新增契约，同批写进 [simd.md](simd.md) 的功能清单。
- 公开路径即语义路径（`simd::reduce_add`），不得用 `pub use` 把符号搬到别的层级后当成新契约。
- `unsafe` 核函数必须写 `/// # Safety`，逐条交代指针可读写的 lane 数。

### 4.5 标量类型

- 跨语言边界只用定宽标量：`f32` / `f64` / `i8` / `i16` / `i32` / `i64` / `u8` / `u16` / `u32` /
  `u64`；**禁止** `usize` / `isize` / `size_t` / Zig 平台宽度类型穿过契约边界（长度与下标可在实现
  内部使用）。
- 不得自造别名（`rust_i8` / `i8_t` 等）；C++ 侧的 `int32_t` 等标准名与 Rust 的 `i32` 按 §4.1 对应。
- 元素宽度、批宽上限、NaN 与溢出取舍属契约，写进 [simd.md](simd.md) §2 的口径段，不靠读实现猜。

## 5. 代码规范

### 5.1 注释：只说是什么、怎么做

**注释回答"这是什么、为什么这样"，不回答"它是怎么变成这样的"。**

- **该写**：功能语义、行为契约、边界条件、指令层面的怪癖（某指令返回非 NaN 的一侧、MSVC 的
  `/fp:precise` 关掉隐式融合）。这类"为什么不得不这么写"最容易失传。
- **不该写**：变更叙事 ——「原来是 X，现在改成 Y」「本轮 / 上一版怎么做的」。它们描述的是过去某一版
  代码，下一次改动后立刻变成谎言；改造动机写进提交信息，由 `git log` / `git blame` 承担。
- **自检**：把注释里的"本轮 / 上一版 / 现在改成 / 曾经"删掉后是否仍成立 —— 仍成立写的是功能；不成立
  写的是过程。
- 跨语言差异、边界取舍等**语义判据**写进 [simd.md](simd.md)，代码注释只留一句指向。

**Python docstring** 按三段写，标点与顺序固定：

```python
def select_kernel(features: Mapping[str, bool | None]) -> str:
    """**按能力表挑内核**: 逐层判定依赖，取第一个全为真的层。

    :param features: 能力名 → 是否支持；`None` 表示未知，按不支持处理
    :return: 命中的内核名，全不命中时为 `generic`
    """
```

`Args:` / `Returns:`（Google 风）与中文标记一律不用；无返回值时整行省略 `:return:`。

### 5.2 通用能力先看锚点与已有实现

写新的运算或辅助函数前，先按顺序确认：锚点（xsimd）有没有同名入口 → 其它语言是否已落地 → 参考值
是否已覆盖。判据：**把函数名里的业务词去掉还能通用**，就该落成公开 API 而不是调用方私有副本；私有
副本必然分叉（NaN 取舍、归约顺序、精度各不相同），且不会被对拍用例覆盖。

### 5.3 调试开关

**行为决策归实现自己，不由调用方干预**。仅为调试 / 测试保留的开关**一律 `debug_` 前缀**：

- 命名 `debug_no_avx2`（Go 侧让整套用例走兜底），不是 `no_avx2` / `force_generic`。
- 默认值即生产行为（不传 = 按运行期检测选核），调试值只能显式给出。
- 在 [simd.md](simd.md) 的测试段写明「调试 / 自检用，生产路径不传」。

### 5.4 重复触发与幂等

- **落盘产物按主键覆盖，不追加**：参考值重生成、分派层重生成（`python -m simd.dispatch_gen`）都要求
  同一输入跑两遍产物一致；追加或按时间戳插入都是反例。
- 生成器与手工编辑不得混用：`simd_impl_*.go` 由 `dispatch_gen.py` 生成，手改会在下次重生成时丢失。
- 确实做不到幂等的路径必须在 [simd.md](simd.md) 的 TODO 段登记"重复触发会怎样、为什么暂时接受"。

### 5.5 Python 包形态与导入

- **顶层包是 `simd`，仓库根即包根**（`[tool.setuptools.package-dir] simd = "."`），不是仓库名之外的
  另一层目录。
- **开发期一律可编辑安装**：仓库根 `pip install -e .` 一次，任意工作目录都能 `import simd.capability`；
  未安装时只能从仓库根用 `python -m simd.xxx` 跑，不作为验证依据。
- **跨模块一律绝对导入**：`from simd.capability import select_kernel`；**禁止**省略顶层包的写法
  （`from capability import ...`），它在源码形态下偶然可用，装出来就断。
- **跑用例只能包化**：`python -m simd.probe_test`、`python -m simd.capability_test`。**禁止**
  `pytest <目录>` 这类目录形态 —— 包名会按文件路径推导，包内导入随之越界。
- **`__init__.py` 只做包门脸**：包级说明与必要的曝光，不堆实现。

### 5.6 Rust / Go / Zig 侧约定

- **Rust**：提交前跑 `cargo fmt --check`、`cargo clippy --all-targets -- -D warnings`、`cargo test`；
  可恢复失败用 `Result`，不在库路径 `unwrap` / `panic`；`Cargo.lock` 不入库（库的惯例）。
- **Go**：`gofmt -l .` 必须为空、`go vet ./...` 必须干净；汇编与 Go 兜底同名成对（`XxxAVX2` /
  `XxxGo`），分派层由 `dispatch_gen.py` 生成，不手改。
- **Zig**：`zig fmt --check .` 必须干净；公开符号用 camelCase（Zig 惯例），与 §4.1 的语义名对应。

### 5.7 文件编码与行尾

编码与行尾由 [.editorconfig](.editorconfig) 定义、由 [.gitattributes](.gitattributes) 落到 git 入库
口径，**两处同改**。两处都只覆盖**本仓自有的源码、项目配置、YAML 与 Markdown 文档**（含无扩展名的
钩子脚本）；`docs/` 下的外部资料，以及 pdf / doc(x) / xlsx / png / html / csv / ipynb / wiki / txt
不设任何属性，**不要用 `[*]` 兜底**。

- **一律 UTF-8 无 BOM、LF 行尾、末尾一个换行、不留行尾空白**（硬规定）。Markdown 例外：行尾双空格
  是硬换行语法，故 `.editorconfig` 对 `*.md` 关闭了 `trim_trailing_whitespace`。
- **Python 编码声明统一写 `# -*- coding: UTF-8 -*-`**（`UTF-8` 大写、保留整行）；ruff 的 `UP009` 主张
  删掉该行，本仓不采纳（见 `pyproject.toml` 的 `[tool.ruff.lint]` 注释）。
- **唯一例外是 Windows 批处理**：`.bat` / `.cmd` 必须 GBK + CRLF。
- **钩子已随仓库分发**：`.githooks/pre-commit` 查本次新增行是否混入 BOM，`.githooks/commit-msg` 查
  提交信息编码与署名尾注；clone 后执行一次 `git config core.hooksPath .githooks` 生效。
- **工具回写陷阱**：编辑器插件、`Set-Content`、跨平台拷贝可能把整份文件改成 CRLF 或加 BOM，而可见
  字符一字未变 —— 症状是 `git status` 报整个文件被改动、`git diff` 为空。按仓库口径重新检出，不要手工另存。

**提交前自查**（PowerShell，一次看 BOM 与 CRLF，无输出即合规）：

```powershell
Get-ChildItem -Recurse -Include *.py,*.rs,*.go,*.cpp,*.h,*.zig,*.md -File |
    Where-Object { $_.FullName -notmatch '\\temp\\' } | ForEach-Object {
    $b = [IO.File]::ReadAllBytes($_.FullName)
    # BOM 要全文找, 不能只看头三字节: 更隐蔽的是某次拼接把它混进了行中间
    $bom = 0; $i = 0
    while (($i = [Array]::IndexOf($b, [byte]0xEF, $i)) -ge 0) {
        if ($i + 2 -lt $b.Length -and $b[$i+1] -eq 0xBB -and $b[$i+2] -eq 0xBF) { $bom++ }
        $i++
    }
    $cr = 0; $j = 0
    while (($j = [Array]::IndexOf($b, [byte]0x0D, $j)) -ge 0) { $cr++; $j++ }
    if ($bom -gt 0 -or $cr -gt 0) { "$($_.FullName)  BOM=$bom  CR=$cr" }
}
```

### 5.8 卡点先抛"不支持"

遇到卡点或无法决策（缺指令、锚点口径未定、外部机制不明）时，先把工程做"对"：**抛明确异常并登记
TODO**，不许用零值 / 空集合 / 静默降级糊过去。

三条一起做，缺一条都算没做完：

1. **抛明确异常**：Rust `unimplemented!("<缺什么>")`、Python `raise NotImplementedError("<哪一项不支持、
   为什么>")`；消息写清缺的是依赖还是口径未定。
2. **登记 TODO**：写进 [simd.md](simd.md) 的 TODO 段，回答"缺什么、卡在哪、满足什么条件能落"。
3. **状态如实**：模块 `.md` 记 `部分落地（缺 X）` 或 `未落地`，不写"计划中"。

**为什么**：零值会被下游读成"这个 lane 就是 0"，把"没实现"伪装成事实；异常让缺口在第一次调用就暴露。

## 6. 文档规范

### 6.1 仓库根必须有 `README.md`

内容是仓库形态（各语言的包路径与入口）、文件清单与各语言命令；新增源码文件要在文件表里补一行。
本仓只有一个模块，目录级 `README.md` 暂不需要；一旦出现新的模块目录，按 foundations 的口径补。

### 6.2 跨语言实现必须有模块 `.md`

本仓即 `[simd.md](simd.md)`：改语义、新增语言实现、新增公开 API 都在同一次提交里更新它 ——
只改代码不改文档视同未完成。

### 6.3 模块 `.md` 的五节结构

**骨架的唯一来源是 [docs/MODULE-TEMPLATE.md](docs/MODULE-TEMPLATE.md)**：新写或重写模块 / 单元 `.md`
时从该文件复制一份改名，不凭记忆另起结构；模板里的填写规则与图例随文件一起复制，成稿时删掉 `>` 指令块。
本文件只列"必须有哪些节、每节承载什么"，细则以模板为准。

| 段 | 承载内容 |
| --- | --- |
| 标题 | 模块名 + 一句话定位，含边界（做什么 / 不做什么） |
| 1. 路线图 | 「当前位置与下一步」一段话 + 逐语言快照表（阶段 / 语言与角色 / 载体 / 状态 / 说明） |
| 2. 功能清单 | 表前先写死必须一致的口径（批宽、NaN、溢出、取整、归约顺序）；**一行一个功能**的跨语言对照表，列序固定 `python → rust → c++ → go → zig`，行尾是落地状态 |
| 3. 依赖 | 出向（依赖了谁、为什么必须是它）与入向（谁依赖它）两张表；只用标准库时写明"无三方运行时依赖" |
| 4. 测试 | 4.1 单元测试、4.2 覆盖率、4.3 重复度、4.4 静态检查、4.5 基准测试、4.6 契约 / 一致性测试 |
| 5. TODO | 表：待办项 / 缺什么 / 卡在哪 / 关联章节 / 关联 issue / 优先级 |

硬规则：

- **缺节视为未完成**；某节确实不适用时保留标题并写「本模块不涉及…」及原因，不整节删除。
- **状态只取三值**（§6.4），不写百分比、不写「计划中」。
- **可追溯**：§1 / §2 中任一非「已落地」行，必须在 §5 有对应对待办，并由 §5 的「关联章节」反向指回。
- **同一功能跨语言填同一行**，功能名取语义名（运算名或 API 名），不按文件切行。
- **五门语言的列与行一律预留到位**：`python` 列本仓不参与语义，仍保留并填 `—`；未实现不等于不写。

### 6.4 落地状态

只写三种：

- `已落地` —— 必实现语言（`rust` 与 `go`）均有实现且均有对应用例，并与参考值逐位一致；
- `部分落地` —— 至少一门已落地，但**缺另一门 / 缺语义 / 缺用例**之一，**必须注明缺什么**；
- `未落地` —— 都没有。

`c++` / `zig` 为锚点与储备，有实现也不改变状态，但文档要为它们留位。不写"计划中"这类无承诺的占位，
待办放 §5 TODO 段。

### 6.5 `docs/` 放资料、计划与工单

- **源码目录里的 `.md` 是档案**：只描述现有的文件（语义、失败约定、依赖、测试、已知缺口），与代码同寿。
- **原始资料、口径依据、跨模块计划与工单正文放 `docs/`**：`docs/MODULE-TEMPLATE.md` 是模块 / 单元
  文档的标准骨架（§6.3），`docs/issues/` 存工单正文（§8.1）。
- `docs/` 每个子目录同样有 `README.md` 作索引，新增或移动文件时同步更新。

### 6.6 文档文件名用串形

文档（`*.md`）文件名一律 **kebab-case**：全小写、单词间用半角连字符 `-`，不用下划线、不用空格、不用
驼峰。例：`docs/issues/IKGYR9-avx2-dispatch.md`。

两条例外都由「名字必须与它描述的对象对齐」推出：

- **模块档案随代码词干**：源文件是 `snake_case`，同词干的 `.md` 也就是 `snake_case`（`simd.md`）。
- **仓库级规范与索引文件全大写**：`README.md` / `CONTRIBUTING.md` / `AGENTS.md` / `CHANGELOG.md` 等，
  大写是「规范 / 索引」的标记，不表示可以用下划线。

改名必须**同批更新所有引用**（索引、正文相对链接、脚本里的路径），一次提交完成。

## 7. 测试规范

### 7.1 入库用例：跟代码走

正式用例属于源码，必须与实现同包同目录（语言机制决定），并纳入统一入口：

| 语言 | 位置 | 运行 |
| --- | --- | --- |
| Python | `*_test.py`，`if __name__ == "__main__":` 入口 | `python -m simd.<模块>_test` |
| Rust | `simd.rs` 内联 `#[cfg(test)] mod tests` | `cargo test` |
| Go | `*_test.go`（必须在包目录内） | `go test .` |
| Zig | `*_test.zig`（挂到 `zig build test`） | `zig build test` |
| C++ | `*_test.cpp`（挂到 CTest） | `ctest --test-dir build/release-dynamic -C Release -R simd` |

- 用例要有**断言**，失败时以非零退出码结束；不依赖人工看输出判断成败。
- 不得依赖网络与外部数据源；必须依赖时用 `testdata/` 里的本地固定样本，并在 [simd.md](simd.md) 的测试段
  说明来源。

### 7.2 实验与临时测试落 `temp/`

一次性复现、探索性验证、性能试验、生成的中间数据与其产物，落 `temp/`（§3.5），层级复刻源码，**不入库**。
判据：这条脚本三个月后还有对拍价值吗？有 → 收敛成 §7.1 的用例入库；没有 → 留在 `temp/` 自生自灭。

### 7.3 跨语言一致性以执行为准

**期望值只由锚点生成**（`simd_ref` 产出 `testdata/*.txt`），各语言比对；不允许反向从某门语言生成
期望值，也不允许"看起来一样"就算通过。对拍样本按边界选取并写进 [simd.md](simd.md) 的测试段。

### 7.4 边界优先

用例重点在数据边界，而不是快乐路径：±0 与次正规、NaN 的符号与载荷、整数溢出回绕、转换越界、
洗牌索引取模、尾部不足一批、空切片与重叠读写。每个边界至少一条用例，覆盖不到的写明原因；
**改动参考值生成口径 = 改契约**，须同批重生成并说明原因。

## 8. 变更流程

### 8.1 先建单，工单正文落 `docs/issues/`

**每项功能或任务先在 Codeberg（`quant1x/simd`）建一张 Issue**，正文按
[.gitea/ISSUE_TEMPLATE/proposal.md](.gitea/ISSUE_TEMPLATE/proposal.md) 的四段写：背景 / 需求 /
不在本次范围 / 验收 —— **缺一段就等于没定义做完**（字段划分、标题模板、标签三维与命令细则见
[docs/git/issue.md](docs/git/issue.md)）；**`docs/issues/` 是工单的本地台账**：本地是源，
Codeberg 上的 issue 是它的镜像，一条工单一个文件（索引与填写说明见
[docs/issues/README.md](docs/issues/README.md)）：

- 文件名 `docs/issues/<工单号>-<slug>.md`（串形 slug，见 §6.6），例 `docs/issues/IKGYR9-avx2-dispatch.md`；
- 内容与 Issue 正文同源：首行是一级标题（`# <工单标题>`），随后是四段；属性（标签 / 指派 / 里程碑 /
  截止）**不进正文**，用命令行参数表达；
- 落地后在文件末尾追加「## 落地」段：提交号、验证结论（跑过哪些用例）；**先写进台账，再用 `comment` 同步**；
- 建单前工单号还不知道：正文先写成 `docs/issues/draft-<slug>.md`，拿到建单返回值后同批改名为
  `<工单号>-<slug>.md`，引用处一并更新 —— 编号由托管方在建单时返回，本地不预分配、不猜、不递推；
- **不从平台导入**：`export` 不是常规步骤（它整份覆盖台账），只在补回从未手改的历史单时用。

建单用本仓工具，不必开网页：

```bash
# --body-file 直接读 docs/issues 下的正文文件; 评论稿这类一次性文本落 temp/
labs-git-issue create --title "特性[simd]:avx2 分派层支持 avx512" \
    --body-file docs/issues/<工单号>-avx512-dispatch.md --label type/feature

labs-git-issue list --state open
labs-git-issue show --index <工单号>
labs-git-issue comment --index <工单号> --body "已随 <sha> 落地：<验证结论>"
labs-git-issue edit --index <工单号> --state closed --label status/done
```

- `--host` / `--repo` 缺省都取 `origin` 远端地址，本仓不必显式写；它们是**全局参数**，写在子命令之前。
- **标题模板** `<type>[<scope>]:<一句话>`：`type` 取 `特性` / `缺陷` / `任务` / `文档`（对应本体
  `type/feature|bug|task|docs`），`scope` 取模块或目录（`simd` / `docs` / `ci`），一句话说清**要什么**，
  不写"优化一下"、不用版本号代替。
- **工单号**：**建单接口返回的那个 id 就是工单号**，原样写进提交信息正文。托管方给的是整数还是字母
  数字串不由我们约定，也不要在脚本或文档模板里假设它的位数与格式 —— 对使用者它只是一个字符串。
- **令牌与仓库**走环境变量或仓库根 `.env`（已在 `.gitignore`）：`CODEBERG_TOKEN=...`。**不进命令行
  参数**（会进 shell 历史）。
- **标签体系**：传参一律用**本体名** —— `type/*`（`type/feature` / `type/bug` / `type/task` /
  `type/docs`，一枚，必填）、`status/*`（一枚，互斥）、`area/*`（可多枚）；平台侧标签名以
  `labs-git-issue label map` 为准，不手写。工具**不隐式建标签**，缺的先
  `labs-git-issue label create --name <本体名> --color <颜色>` 建好再建单。
- **完整细则**（字段三分、标题模板、四段正文、标签三维、Codeberg 的状态落法、鉴权与命令参数）见
  [docs/git/issue.md](docs/git/issue.md)。
- **收尾即关单**：任务完成、验证通过并经确认后，同一轮内就补落地说明并关单 —— 文件末尾补「## 落地」、
  `comment` 写 `已随 <sha> 落地：<验证结论>`，再 `edit --state closed --label status/done`。
  **已完成的工单不许留在 open**，`list --state open` 里只该剩没开工的提案。
- **无单不开工**：不建单直接改代码，事后就只剩提交信息里的一句解释 —— 为什么做、做到哪一步都无从追溯。

### 8.2 提案（RFC）：变更受理与裁决

**需要先立提案**（在 issue 里写清背景、候选方案、影响面；长篇论证落 `docs/` 下的独立文档，新建子目录
须同批补 `README.md` 索引）：

- 换锚点（xsimd 版本、上游 commit、参考 ISA）或重生成 `testdata/` 参考值；
- 破坏性变更（改公开 API、改包路径 / 导入路径、改默认行为）；
- 引入外部依赖或新增第三门语言；
- 某运算的自定义语义（不参与对拍的那批：`zip_*` / `slide_*` / `compress` / `expand` 等）。

**不需要提案**：单侧重构、缺陷修复、用例补全、纯文档与注释修正 —— 直接提交。

轻量约定：编号复用 Issue 号；采纳后**定案结论必须回写仓库文档**（[simd.md](simd.md) 与 `docs/issues/`
里的工单文件）—— 协作者与 AI 读的是仓库，不读 issue 评论。

### 8.3 锚点 → 实现 → 验证

1. **锚点先行**：先在 xsimd 上确认语义，必要时改 `simd_xsimd_ref.cpp` 并重生成 `testdata/`。
2. **实现跟进**：各语言按参考值逐项落地，不自行发明分支。
3. **对拍验证**：用同一批边界样本跑各语言，逐位比对（§7.3）。
4. **文档同批**：[simd.md](simd.md) 的功能清单、状态、TODO 与本轮改动一致。
5. **一次提交**：实现 + 用例 + 参考值 + 文档同一提交；只落一门语言时状态如实标注。

## 9. 版本与发布

- 版本唯一由 git tag（`vMAJOR.MINOR.PATCH`）决定：Python 侧由 setuptools_scm 从 tag 生成 `_version.py`
  （**不入库**）；Rust 侧写根 `Cargo.toml` 的 `[workspace.package] version`；Zig 侧写 `build.zig.zon`
  的 `.version`。
- **Rust 版本唯一源**是 `[workspace.package] version`：包内一律 `version.workspace = true`，不写固定值。
- **普通提交不得触碰版本号**，不得手动打 tag，不得在提交信息里写版本号或发布信息。
- **CHANGELOG.md 由 autochangelog 生成，禁止手工编辑**；需手动维护版本号的技术栈配置文件同样交给
  发布工具，不手动干预。
- `Cargo.toml` 的 `publish = false`：crate 名 `simd` 在 crates.io 上属于别的包，本仓不发布到 registry。

## 10. git 提交规范

### 10.1 提交信息规范

- **提交标题与正文必须使用中文**，准确说明本次变更内容；必要时保留英文术语（如 `avx2`、`fma`、
  `gofmt`）作为对象标识。
- **主题统一模板**：`<type>[<language>]:<summary>`。前缀后的那一个冒号属于前缀本身，一律**半角 `:`**；
  其后的 `<summary>` 是中文，标点按中文习惯。
  - `<type>`：`feat` / `fix` / `refactor` / `perf` / `docs` / `test` / `chore` / `build`。
  - `<language>`：`python` / `rust` / `go` / `cpp` / `zig` / `multi`；跨语言组合用半角逗号分隔（如
    `rust,go`），仅涉及构建 / 文档 / 工具时标 `multi`。
  - 主题禁止空泛描述（`update` / `optimize` / `fix` 这类无对象的词），必须指明对象与语言，例如
    `feat[go]:为 ReduceAddF32 补 arm64 NEON 归约`。
- **正文**在标题后空一行，以 `- ` 分条；**首条写工单号**（`- 工单：<工单号>`）；跨语言同步改动还要写
  变更概述、涉及语言与文件范围、语义一致性说明、验证方式。

  ```
  fix[rust,go]:修正 SwizzleF64 的 32 位索引成对换算

  - 工单：<工单号>
  - Rust / Go 两侧同一批索引样本逐位一致
  - 验证：cargo test；go test .
  ```

- **提交信息不得包含版本号、Git Tag、发布相关信息，或 Copilot / 其他协作代理的名称、署名、
  `Co-authored-by` trailer**；外层工具会自动追加尾注时，一律禁用或提交前移除。
- 提交前逐项核对：主题模板、`type` 是否真实、`language` 是否准确、正文首条工单号、验证命令、
  无版本号与署名尾注、`-F` 文件已回读核对。

### 10.2 Windows 下提交信息的传递约定

**涉及中文的提交信息一律写文件、用 `git commit -F` 传，不碰 `-m` 与命令行内联引号。**

1. 用写文件工具把提交信息写入 UTF-8 临时文件，放 `.git/` 内（不污染工作树），**文件名带本次主题**，
   如 `.git/msg-swizzle.tmp`。
2. **提交前回读核对**（不可跳过）：首行是本次主题、字节数与写入内容相符、无上一次残留。

   ```
   Get-Content .git/msg-swizzle.tmp -Encoding utf8 -TotalCount 3
   (Get-Item .git/msg-swizzle.tmp).Length
   ```

3. 暂存后提交：`git add "<文件>"`，再 `git commit -F .git/msg-swizzle.tmp`。
4. 提交成功后删除临时文件：`Remove-Item .git/msg-swizzle.tmp`。
5. 拉取远端一律 `git pull --rebase`（不产生合并节点）。

### 10.3 禁止事项

- 除非用户明确要求，不得执行 `git commit`、`git push`、`git rebase` 等写操作。
- 不做破坏性 git 操作（`push --force`、`reset --hard` 等）。
- tag 与版本号管理由 autochangelog 负责（§9），不得手动干预。

## 11. 工作准则

### 11.1 编码前思考

- 先写明假设；不确定就问，不猜。
- 有歧义时列出几种解释，不默默选定一种。
- 任务有明显更简单的做法，直接说出来。
- 发现代码矛盾或逻辑不一致，先暂停并请求澄清。

### 11.2 简洁优先

- 用最少的代码解决问题，不做冗余实现。
- 一次性需求不建抽象层、不搭复杂架构。
- 不预置扩展点与配置项去应付"以后可能用到"。
- 能显著精简的代码就直接重写，不层层叠加。

### 11.3 精准修改

- 只改与当前任务直接相关的代码。
- 不顺手优化相邻代码、注释与排版。
- 不重构本来能正常运行的模块。
- 严格沿用现有风格与编码习惯。
- 本次改动留下的无效导入与废弃变量可以直接删；既有的死代码与冗余只做文字提醒。

### 11.4 目标驱动执行

- 动手前先定清楚、可验收的成功标准。
- 修 Bug：先写用例复现，再改到用例通过。
- 新增校验：针对异常输入写用例，保证全部通过。
- 重构：完成后原有测试全部照常通过。
- 多步骤任务先给一段简短执行计划，每一步标明验证方式。
