# 验收证据与演示路线 · 0.1.2 候选版

[公开源码](https://github.com/lizhi-233/cyclertrace-verify) · [现场演示](https://lizhi-233.github.io/cyclertrace-verify/) · [规则核对](contest.md) · [本人学习手册](learning-zh.md) · [发布前后核查](release-checklist.md)

## 三分钟复现

1. 打开演示，确认默认 CC → CV → REST 三段均通过。点击「违规样例」再运行，定位 CSV 第 3 行，比较允许范围和观测值。更换文本后确认旧报告消失。
2. 加载「放电迟停」并运行。第 3 行在 2 s 达到截止条件，第 4 行在 4 s 仍是 D，延迟下界 2 s 超过 1 s。点击定位记录和定位协议，核对 JSON 的 late_cutoff。这里约定放电电流为负，−500 mA 换算为 −0.5 A。
3. 在该合成样本中将 2.98 改为 3.05，保留末行 2.95，运行应通过。再把 2.95 改为 3.00，末点 ±0.01 V 跨越 3.0 V，结论变为证据不足。只编辑教学副本，不修改实验原始记录。

## 数据流 / Architecture

```mermaid
flowchart LR
  A["MCV protocol"] --> B["protocol.mbt · bounded states"]
  C["CSV / BDF"] --> D["csv + trace · units and source rows"]
  B --> E["monitor · earliest/latest alignment"]
  D --> E
  E --> F["timing, ranges and cutoff latency"]
  N["numeric + verdict · outward bounds"] --> F
  F --> G["report · verdict and findings"]
  G --> H["Native CLI · JSON / CSV"]
  G --> I["Wasm-GC · browser / JSON"]
```

## 工程证据

- [基线 CI](https://github.com/lizhi-233/cyclertrace-verify/actions/runs/52345489727) 对应最初公开的 12 次提交。保留早期探索和 AI 身份，提交时间不能代替公开时间。
- [3d21807 的干净 Ubuntu 运行](https://github.com/lizhi-233/cyclertrace-verify/actions/runs/52440565601) 通过格式检查、双目标检查和测试、原生及 Web 构建、独立数值对照、压力测试、CLI、包外调用、Wasm 和离线 Chrome。两个后端各 108/108，独立测试数为 108。50,000 条合法记录通过，50,000 条双违规产生 100,000 项诊断，50,001 条拒绝。查阅 [最新运行](https://github.com/lizhi-233/cyclertrace-verify/actions/workflows/ci.yml) 时核对提交号。
- 本机 Windows 经 Edge 离线验证窄屏 390 px、输入失效、迟停定位和 JSON 下载。Windows 原生运行库要求 MSVC，MinGW 不可代替。当前 Windows 本地完成原生类型检查，原生执行证据来自 Ubuntu。
- 公开实测文件见 [数据与哈希](validation.md)。构建 Web 后运行 `python3 scripts/real_bdf_check.py --wasm`。本次 Node + Wasm-GC 读取 25,162 条、4 段。open_start 在第 2 行，open_end 在 25,163 行，duration 从 22,464 行起。记录只支持假设协议下的 insufficient。没有实验者的独立原始指令，不据此报告识别准确率。
- [来源与许可](../third_party/README.md) · [AI 使用说明](../AI_DEVELOPMENT.md) · [Mooncakes 对比](pivot.md)。包内包括 Apache-2.0 和核心库声明。正式发布后另存版本页、安装输出和干净调用结果。

## 申报事实索引（供本人核实和取舍）

| 使用者与问题 | 可复现输入与操作 | 可采取的后续行动 |
|---|---|---|
| 材料实验课助教检查恒流段超差 | cc_cv_rest.mcv + synthetic_fail.csv，定位 current_range | 查通道量程、单位和仪器导出，保留原始记录 |
| 循环测试人员复核放电截止延迟 | discharge_delay.mcv + synthetic_delay.csv，比较截止见证和末次采样 | 对照控制器日志与采样周期，区分采样证据和实际动作时刻 |
| 数据复用者筛选公开实验记录 | real_bdf_check.py，检查序号、起止和时长上界 | 索取原始协议和完整导出，再决定可否纳入同协议比较 |

前两项为合成回归，第三项为公开测量与假设协议。没有用户访谈、仪器联调或实际部署成效数据。实现路线为自主编写的 MoonBit 有界协议检查器，借鉴公开格式和数值方法，涉及项目见对比表。参赛者需自行确认原创范围、本人贡献、实际需求和拟交付内容，按章程独立写作。
