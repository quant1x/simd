# git 工单规范

本文件是 [CONTRIBUTING.md](../../CONTRIBUTING.md) §8.1「先建单」的细则来源：规范正文在那里，这里补齐
**一张工单由哪些字段组成、标题怎么写、标签怎么打、状态怎么落、命令怎么传参**。工具是
`labs-git-issue`（Codeberg / Gitee / GitHub 同一套命令，托管方是运行时参数），本仓不在仓库内放工具源码。

- 正文模板：[.gitea/ISSUE_TEMPLATE/proposal.md](../../.gitea/ISSUE_TEMPLATE/proposal.md)（网页建单自动带入）
- 正文仓库副本：[docs/issues/](../issues/README.md)，一条工单一个 `<工单号>-<slug>.md`

## 1. 一张工单的字段：只有内容进正文

| 类别 | 字段 | 取值 | 谁给 |
| --- | --- | --- | --- |
| **内容** | `title` | 一句话说清要做什么（§2） | 建单时 |
| | `body` | 背景 / 需求 / 不在本次范围 / 验收（§3） | 建单时 |
| **属性** | 标签 `labels` | 本体名，三维见 §4 | `--label` |
| | 指派 `assignees` | 平台用户名，可多人 | `--assignee` |
| | 截止 `due_date` | `YYYY-MM-DD`（GitHub / Gitee 不支持，传了直接报错） | `--due` |
| | 里程碑 `milestone` | 标题或 ID（GitHub 只接受 number） | `--milestone` |
| | 状态 `state` | `open` / `closed` | `--state` / `--label status/done` |
| **时间** | 创建 / 关闭时刻 | 平台记录，**不可回填** | 不由人设置 |

三条规矩：

- **属性不进正文**：标签、指派、截止、里程碑用命令参数表达，正文只写需求本身。
- **时间不进正文**：起止时间是平台字段；接口不允许回填，补录历史时的时刻恒为补录时刻，别用"时间线"
  小节去伪造。
- **标签必须先在仓库里存在**：工具不隐式建标签（那是治理动作），缺了就报错并列出已有标签，用
  `label create` 显式建。

## 2. 标题

模板 `<type>[<scope>]:<一句话>`，半角冒号：

| 段 | 取值 | 说明 |
| --- | --- | --- |
| `type` | `特性` / `缺陷` / `任务` / `文档` | 与本体 `type/feature` `type/bug` `type/task` `type/docs` 一一对应 |
| `scope` | 模块或目录 | 本仓取 `simd` / `docs` / `ci` |
| `<一句话>` | 中文，说清**要什么** | 不写"优化一下"；不用版本号代替 |

type 在标题与标签各写一次是故意的：标题里一眼可见、可搜，`type/` 标签可筛。

示例：`特性[simd]:avx2 分派层支持 avx512`、`缺陷[simd]:ReduceMinF64 在尾部不足一批时返回 NaN`。

## 3. 正文四段

**背景**（为什么要有它）/ **需求**（要什么，含交付期限与依赖）/ **不在本次范围** / **验收**（怎么算做完）。
**缺一段就等于没定义做完**。

同一份正文落 `docs/issues/<工单号>-<slug>.md`（[CONTRIBUTING.md](../../CONTRIBUTING.md) §8.1）：与
Issue 正文同源，首行是一级标题，落地后追加「## 落地」段。工单号建单后才知道，故先用占位名，拿到 id 后
同批改名。

## 4. 标签：本体 + 平台映射

标签先落在**本体**（英文槽位，与平台无关），再换成本平台**已有**的标签名。**传参一律用本体名**
（`--label type/feature`），平台名工具也认并自动归一，但脚本里只写本体名。

| 维度 | 本体 | 张数 | 取值 |
| --- | --- | --- | --- |
| **类别** | `type/*` | 一枚，建单必填 | `type/feature` `type/bug` `type/task` `type/docs` |
| **状态** | `status/*` | 一枚，互斥 | `status/todo` `status/in_progress` `status/done` `status/reserved` `status/deferred` `status/obsolete` |
| **领域** | `area/*` | 可多枚 | 由工具的本体表给出（`labs-git-issue label map` 可查）；本仓暂不预设，新增前先查表再在本文档登记 |

- **平台标签名以 `label map` 为准**：本体名到平台名的映射随仓库变（Codeberg 默认表是 `kind/特性` /
  `status/已完成`，新仓库可直接用本体英文名），所以文档里不写死某一套中文名，**也不手写平台标签名**。
- **`—` 不自动建标签**：平台缺这一格就提示"已忽略"，由人决定要不要建。
- **表外的名字原样透传**：平台特有的标签（月份、模块名）不属本体，读回不能丢。
- **状态互斥由工具校验**：两个状态标签、关单没写状态、开着却带结案标签，都会被拦下。
- **名字必须带 `scope/` 前缀**：平台的作用域互斥按最后一个 `/` 之前的部分生效，不带 `/` 的标签不构成
  作用域。

## 5. 状态在 Codeberg 上怎么落

本仓 origin 是 Codeberg（Gitea API）：**原生状态只有 `open` / `closed`**，第三态与结案原因都靠
`status/` 标签表达。

| 本体状态 | 落到 Codeberg | 说明 |
| --- | --- | --- |
| `status/todo` | open | 开着的单不挂结案标签 |
| `status/in_progress` | open | 同上 |
| `status/reserved` | open | 同上 |
| `status/done` | closed | 关单正路：`--label status/done` 会带出 `closed` |
| `status/deferred` | closed | 平台没有第三态，只能关单挂起 |
| `status/obsolete` | closed | 结案原因写在标签上（如"已拒绝"） |

所以**关单不必两个参数同给**：`edit --index <工单号> --label status/done` 即可；只有"不动标签、只改状态"
时才单给 `--state`。两者一起给且互相矛盾（如 `--state open` 配 `status/done`）由工具拦下报错。

## 6. 命令

```bash
# 建单：正文直接读 docs/issues 下的文件
labs-git-issue create --title "特性[simd]:<一句话>" \
    --body-file docs/issues/<工单号>-<slug>.md \
    --label type/feature [--label area/xxx] [--assignee <用户名>] [--milestone <标题>]

# 查
labs-git-issue list --state open
labs-git-issue show --index <工单号>

# 改（只改传入的字段）；--label / --assignee 是整组替换, 一次给全、重复传参
labs-git-issue edit --index <工单号> --label type/feature --label status/done

# 关单收尾
labs-git-issue comment --index <工单号> --body "已随 <sha> 落地：<验证结论>"
labs-git-issue edit --index <工单号> --state closed --label status/done

# 标签与里程碑
labs-git-issue label map / list / create --name <名称> --color <颜色> [--description <描述>]
labs-git-issue milestone list / create --title <标题> [--due YYYY-MM-DD]

# 先看报文（不联网、不要令牌），确认标签与丢掉的格子
labs-git-issue create --title "..." --body "..." --due 2026-12-31 --dry-run
```

- `--host` / `--repo` 是**全局参数，写在子命令之前**；缺省都从 `origin` 推导，本仓不必显式写。
- `--label` / `--assignee` 的分隔符：**不是逗号也不是空格**，重复传参才是一次给多个。
- 截止日期在 GitHub / Gitee 上直接报错，不静默丢弃。

## 7. 鉴权

- 令牌键按仓库域名推出：Codeberg → `CODEBERG_TOKEN`，**只认这一种写法**（不认 `GH_TOKEN` 之类别名）。
- 令牌放**项目根 `.env`**（已入 `.gitignore`）或 `~/.env`，两处都读、项目根覆盖同名键，最后才读同名
  环境变量。**不进命令行参数**（会进 shell 历史，也会被子进程与崩溃报告带出去）。
- Codeberg 的网页令牌是**全权令牌**，等同账号权限、没有 scope 细分、只显示一次；用完在同一页面吊销。
- 仓库标识优先级：`--repo` > `<HOST>_REPO` > `origin` 的 `owner/name`。

## 8. 边界与收尾

- **不自动建标签 / 里程碑**：缺就报错并给出建的命令，名字与配色由人定。
- **不重试、不批量**：一次一个请求，失败原样抛出状态码与响应片段。
- **不回填时间**：见 §1。
- **收尾即关单**：任务完成、验证通过并经确认后，同一轮内补 `docs/issues` 文件的「## 落地」段、发一条
  `已随 <sha> 落地：<验证结论>` 评论、`--label status/done` 关单。`list --state open` 里只该剩没开工的
  提案 —— **已完成的工单不许留尾巴**。
