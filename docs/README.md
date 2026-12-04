# docs — 标准骨架、计划与工单

本目录存放不属于源码树的文档：标准骨架、口径依据、跨模块计划与工单正文。规则见
[CONTRIBUTING.md](../CONTRIBUTING.md) §6.5；文件名用串形（§6.6）。

| 文件 / 目录 | 内容 |
| --- | --- |
| [MODULE-TEMPLATE.md](MODULE-TEMPLATE.md) | 功能级模块 / 单元 `.md` 的**标准骨架**（标题 + 五节：路线图 / 功能清单 / 依赖 / 测试 / TODO）。新写或重写模块文档时从它复制改名，不凭记忆另起结构 |
| [git/](git/README.md) | git 使用细则：工单规范（`issue.md`：字段三分 / 标题模板 / 正文四段 / 标签本体 / 状态落法） |
| [issues/](issues/README.md) | 工单正文档案：`<工单号>-<slug>.md`，与 Codeberg Issue 正文同源（网页建单的模板是 [.gitea/ISSUE_TEMPLATE/proposal.md](../.gitea/ISSUE_TEMPLATE/proposal.md)），落地后补「## 落地」并关单 |

新增子目录时同批补 `README.md` 作索引。
