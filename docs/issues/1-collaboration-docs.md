# 文档[simd]:补齐协作规范文档（模块模板 / 工单规范 / 工单档案）

## 背景（为什么要有它）

仓库初始化后只有 README、AGENTS.md 与 CONTRIBUTING.md 的初版；foundations 已沉淀的三份标准文档——模块 /
单元文档骨架、git 工单规范、工单正文档案——都还没有迁入。结果是三处无据可循：新模块文档凭记忆另起结构、
工单的字段与标签口径各说各话、工单正文只存在于网页（离了网页就查不到为什么做、做到哪一步）。

## 需求（要什么）

- 迁入 foundations 的模块 / 单元文档骨架到 `docs/MODULE-TEMPLATE.md`，并按本仓口径校准：语义锚点是
  xsimd 14.3.0、根即包、必实现 `rust` 与 `go`、本仓未引入重复度门禁。
- 迁入 git 工单规范到 `docs/git/issue.md`：字段三分（内容 / 属性 / 时间，只有内容进正文）、标题模板
  `<type>[<scope>]:<一句话>`、正文四段、标签本体三维（`type/*` 必填一枚、`status/*` 互斥一枚、
  `area/*` 可多枚）、Codeberg 的状态落法、命令与鉴权、收尾关单。
- 落地 `.gitea/ISSUE_TEMPLATE/proposal.md`（网页建单模板，`scope` 取本仓取值）。
- 建立 `docs/issues/` 工单正文档案与索引：`<工单号>-<slug>.md`、四段 + 「## 落地」段；`docs/` 与
  `docs/git/` 各补 `README.md` 索引。
- `CONTRIBUTING.md` §6.3 / §8.1、`AGENTS.md`、`README.md` 与各索引同步指向新文档。

## 不在本次范围

- 不在本仓存放 `labs-git-issue` 工具源码（本仓只留规范，工具按发布版安装）。
- 不新建标签体系与里程碑：除本次建单必需的 `kind/文档`、`status/已完成` 外，`area/*` 等留给有需要时
  按 `label map` 再建。
- 不搬 foundations 的 `docs/git/commit-message.md` 事故复盘：提交信息的传递规则已写在
  `CONTRIBUTING.md` §10.2。

## 验收（怎么算做完）

- 三份文档互相引用可跳转，正文无残留 `mpr` 路径与失效链接。
- 各语言用例不受影响（本轮只改文档）：`python -m simd.probe_test`、`simd.capability_test`、`go test .`、
  `cargo test`、`zig build test`、`ctest -R simd` 全部通过。
- 编码自查：UTF-8 无 BOM、LF 行尾。

## 落地

- 提交：27a4539（`docs[multi]:补齐协作规范文档（模块模板 / 工单规范 / 工单档案）`）
- 验证：`python -m simd.probe_test`、`python -m simd.capability_test` 均为 all checks passed；
  `go test .` ok；`cargo test` 54 项通过；`zig build test` 通过；`ctest -R simd` 1/1 通过；
  新增/改动的 md 全部 UTF-8 无 BOM、LF。
- 建单配套：为建单新建平台标签 `kind/文档`、`status/已完成`（本体 `type/docs`、`status/done`）。
