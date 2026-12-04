# docs/issues — 工单正文档案

本目录存放 Codeberg（`quant1x/simd`）工单正文的本仓副本：**一条工单一个文件**，与 Issue 正文同源，
让"为什么做、做到哪一步"跟着代码走，不依赖网页。规则见 [CONTRIBUTING.md](../../CONTRIBUTING.md) §8.1。

## 命名

`<工单号>-<slug>.md`，slug 用串形（全小写、连字符）：

```text
docs/issues/IKGYR9-avx512-dispatch.md
docs/issues/42-avx2-reference-regen.md
```

工单号以建单接口返回的 id 为准，可能是数字，也可能是字母数字串，一律当字符串原样使用；不要假设位数
与格式。文档文件名不用下划线（§6.6）。

## 结构

首行是一级标题（与 Issue 标题一致），随后四段固定顺序；属性（标签 / 指派 / 里程碑 / 截止）**不进文件**，
用建单命令的参数表达。落地后追加「## 落地」段。

```markdown
# 特性[simd]:<一句话>

## 背景（为什么要有它）

<!-- 现状的问题、约束、触发点。只写事实。 -->

## 需求（要什么）

<!-- 一句话说清目标，再分条列出必须满足的语义、边界与失败约定。 -->

## 不在本次范围

<!-- 明确划出去的部分，避免范围悄悄扩大。 -->

## 验收（怎么算做完）

<!-- 用例、对拍、官方基准、可观察的产出。空着等于没定义完成。 -->

## 落地

- 提交：<sha>
- 验证：<跑过的命令与结论>
```

## 建单与关单

```bash
# 先把正文写到本目录, 再用同一个文件建单
labs-git-issue create --title "特性[simd]:<一句话>" \
    --body-file docs/issues/<工单号>-<slug>.md --label type/feature
labs-git-issue comment --index <工单号> --body "已随 <sha> 落地：<验证结论>"
labs-git-issue edit --index <工单号> --state closed --label status/done
```

- 工单号在**建单之后**才知道（托管方返回），所以正文先写成 `draft-<slug>.md`，拿到 id 后同批改名
  `<工单号>-<slug>.md`（引用处一并更新）；本地不预分配、不猜编号。
- 本目录是**本地台账**：本地是源、平台是镜像，正文直接改文件、新评论接在「## 落地」之后，再用
  `edit --body-file` / `comment` 同步；**不从平台导入**（导出会整份覆盖台账，仅用于补回从未手改的历史单）。
- 长评论稿这类一次性文本先落 `temp/`（不入库），再用 `--body-file` 交给命令；本目录只留工单正文与落地结论。
- 收尾即关单：验证通过并经确认后，同一轮内把「## 落地」写进文件、发评论并关单。
- 网页建单时模板由 [.gitea/ISSUE_TEMPLATE/proposal.md](../../.gitea/ISSUE_TEMPLATE/proposal.md) 自动带入，
  内容与上面的结构一致（本目录的副本另加「## 落地」段）。
