# MoonBit 2026–2027 黑客松：核实记录与参赛前置条件

核查于北京时间 2026-12-29；先读取[赛事官网](https://moonbitlang.github.io/Hackathon2026/)，后在云浏览器成功打开[正式章程](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd)（显示 12 月 10 日更新）。本文件为规则摘要，不是申报书。

## 报名、资格与时间

- 面向所有开发者，允许个人或最多三人组队（团队奖励按成员人数均分）。章程 §3.2 对单人项目数量写有原则性三项目表述，**单独提交一个新项目是否足够**建议向赛事组核实，不自行推断为必须凑三个或最多三个。
- 用飞书官方表单提交项目基本信息与项目申报书，加入赛事通知微信群并使用 GitHub ID 作为群昵称。初审滚动、拒绝可改表再次审核，通过后才进入启动阶段。以报名 GitHub 账号注册并登录 MoonBit365 领取奖励。
- §5.1 的申报书须由参赛者本人撰写（一页 Markdown 内，至少三个完整应用场景，注明原创/参考/移植以及来源许可）；本项目只提供工程与规则材料，**不代写申报书、不提交**。需要本人理解痛点、工具链、实现路径以及边界。
- §8 表中没有 12 月具体截止日（8–10 月历史日期不可套用），以官网、公众号和赛事群通知为准。12 月报名、验收截止仍未核实；不得假定 12 月 31 日。询问赛事群当前月份是否仍开放、个人单项目口径、以及本地已有探索代码能否计入本期新增工作。公开持续开发是要求/倡导，事后推送本地真实历史能否认可由赛事方判断。不要伪造时间、提交、工单或 PR。

## 奖励

官网与章程 §6 的 2026 年 12 月更新：通过初审后是价值 ¥300 的 MoonBit365 Token（官网说次日发放），本期通过最终验收后 ¥500 现金，合计支持价值 ¥800，不是现金 ¥800。§5 中旧 ¥150 + ¥350 的文字明确注明已由 §6 调整。启动支持不代表最终验收。季度、半年、年度奖独立评选与叠加；参赛者需满足主要贡献者要求。未核实个人资格与具体发放税务，不保证获奖。
Token 仅用于选手本次比赛、不得转让共享或用于无关私活，官网写明发放起三个月内使用。本项目未领取或使用竞赛 Token。

## 月度验收逐项核对（章程 §5.1、§7）

| 要求 | 当前验证状态 |
|---|---|
| MoonBit 主要实现 | 已实现：解析、逻辑、数学、报告和 Wasm 引擎均 MoonBit |
| GitHub 公开访问，真实合理历史 | 本地真实 Git bundle 已备；尚未公开，需批准 |
| 结构清楚，声明核心功能可运行 | P0 已实现；P1/P2 剩余明确，不虚报 |
| README 安装、用法、可复现示例 | 中英文和技术文档齐全 |
| 持续集成覆盖检查、构建、测试 | CI workflow 已编写，等价本地命令实跑；公开 CI 尚未运行 |
| 至少一个可运行示例 | 合成三态、BDF 样例以及离线 Wasm 演示已运行 |
| 测试覆盖核心路径 | 独立测试与实际 CLI/Wasm 核验见 validation.md |
| **发布至 mooncakes.io** | 章程明确要求；尚未发布，需批准并确认模块名 |
| OSI 认可许可证，注明来源及许可 | Apache-2.0，文档注明参考与真实数据来源；发布前由本人确认 |

禁止与成熟 MoonBit 项目高度重复而无增量、重复参赛无新增、空壳及拆分无意义提交、机械生成无法解释、作弊、违反授权许可。官方建议通过 Mooncakes 或赛事查重工具检索；本项目另有 [竞品对照](pivot.md) 与 registry 查重记录。非旁路抄袭、不表述为全新理论。季度评审关注工程完整度、技术贡献、生态增量和验证能力（旧季度公布四项各 25 分，最终以当期通知为准）；**参赛者本人需实际掌握并贡献**，不能将 AI 完成的内容描述为本人独立写完。

## 其他章程要点

原作者著作权/署名权保留；接受报名视为同意章程，入选展示可能被主办方用于署名宣传推广。奖励属赛事激励而非雇佣或买断；税务与发放确认由主办方规定。推荐奖励需符合推荐关系及双方验收规则，每人上限五位，不得刷奖。不联系外部方、不登记私人信息、不发布或正式参赛，直至用户确认。

来源：[赛事官网](https://moonbitlang.github.io/Hackathon2026/)（12 月规则与 FAQ）、[正式章程 §5.1](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd#HUC2d43wcoQzNixvIfEcU3NSnFc)、[§6](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd#doxcn2gngK2YHoEx4NE4trYZ40Y)、[§7–9](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd#doxcns76oTzE8vI3q5F8Gohxgme)。


## Second-phase recheck

Reopened the official webpage and the Feishu charter (still marked Dec 10) on 2026-12-29 Beijing, read §§5, 6, 7, 8, 9. No new December-specific fixed date visible. Section 6 adds the current 300-token/500-cash adjustment and prohibits repetitive, mechanical or fake record creation. Section 7 requires complete open source, actual history, OSI license, prior work/dependency attribution and lawful generated files/data. Section 9 additionally addresses false personal/project information, plagiarism, unlicensed content, misleading history, malicious or unsafe code, and serious dishonesty. §5.1 requires actual participant comprehension and personally written proposal; publicly continuous work is explicit on official website. We preserve local developmental history as local, not as prior public development. Current public authorization extends only to the source/Git history once local checks pass; no registry or application actions are approved.
