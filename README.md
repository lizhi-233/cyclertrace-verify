# CyclerTrace Verify

[在线运行](https://lizhi-233.github.io/cyclertrace-verify/) · [验收证据与架构图](docs/evidence.md) · [GitHub Actions](https://github.com/lizhi-233/cyclertrace-verify/actions/workflows/ci.yml)

**以 MoonBit 实现的电池实验协议一致性验证引擎。** 不是电池容量计算器，也不是仪器控制软件。

[English](README.en.md) · [DSL 规范](docs/protocol.md) · [判定模型](docs/verification-model.md) · [API](docs/api.md) · [竞品对照](docs/pivot.md) · [赛事核查](docs/contest.md) · [测试与真实数据](docs/validation.md) · [质量审查](docs/quality-audit.md) · [新手讲解](docs/learning-zh.md) · [发布清单](docs/release-checklist.md) · [版本说明](CHANGELOG.md)

给定事先写好的实验工步协议和实际 CSV 记录，编译有限状态序列，核对观测工步次序、每个采样点的电流/电压、工步持续时间与截止条件，并返回：

| 判定 | 含义 |
|---|---|
| `pass` | 所有必需证据在声明的采样及误差模型内满足协议 |
| `fail` | 有明确的观测违规（例：电流测量误差区间仍完全超出限值） |
| `insufficient` | 存在记录缺失、边界不明、序列歧义或误差区间跨越阈值，不能证明合规 |

**通过不是连续时间安全认证。** 不推断两次采样之间的真实波形；不修补时间、猜测工步、删异常或控制设备。整个程序只读取文件，输出需使用新文件名。

## 快速运行

无需安装即可试用在线演示。点击「放电迟停」→「运行一致性验证」→「定位记录」，查看为何 CSV 第 3–4 行证明延迟超限。把第 3 行 2.98 改为 3.05 再运行，对比判定。详见[三分钟教程](docs/evidence.md)。

从源码运行需要 Git、MoonBit 和兼容的 C 编译器。推荐 Linux。此版本的 Windows 原生运行库要求 MSVC，没有它可直接测试 Wasm-GC。

1. 安装 [MoonBit 官方工具链](https://www.moonbitlang.com/download)。测试版本：`moonc v1.0.0-rc3+59b6157b9`（2026-12-22）、`moon 0.1.20261218`。Windows 请从官方入口安装，并在 PowerShell 运行下列命令；实际测试平台见验证报告。
2. 获取源码并执行检查，已有仓库可跳过前两行。

```sh
git clone https://github.com/lizhi-233/cyclertrace-verify.git
cd cyclertrace-verify
moon version --all
moon check --target native --deny-warn
moon test --target native --deny-warn
moon build --target native --release
moon run --target native cmd/main -- verify examples/cc_cv_rest.mcv examples/synthetic_pass.csv
```

示例协议 CC → CV → REST。示例数值全部是为测试编造的**合成输入**，不是实测数据或可操作的电池安全参数。另两条轨迹分别含明确电流违规、缺失采样，返回不同判定。

使用原生 CLI（Windows 通常是 `main.exe`；以 `moon build` 打印的产物路径为准）：

```sh
moon run --target native cmd/main -- verify examples/cc_cv_rest.mcv examples/synthetic_fail.csv --report fail.json --findings fail.csv
moon run --target native cmd/main -- verify examples/cc_cv_rest.mcv examples/synthetic_bdf.csv --format bdf
moon run --target native cmd/main -- compile examples/cc_cv_rest.mcv --dot states.dot
moon run --target native cmd/main -- diff examples/cc_cv_rest.mcv examples/cc_cv_rest.mcv
moon run --target native cmd/main -- batch examples/cc_cv_rest.mcv examples/synthetic_pass.csv examples/synthetic_insufficient.csv
```

退出码：0 = 通过或编译成功，1 = 明确违规，2 = 证据不足，3 = 输入错误或 I/O 失败。直接运行编译产物可可靠获取该退出码。JSON 是完整报告，CSV 为诊断；不会覆盖已有输出文件。`--complete` 只在有独立证据证明首尾记录就是实验起止时使用。

## 离线网页演示

```sh
moon build --target wasm-gc --release web
python3 scripts/build_demo.py
```

双击 `dist/cyclertrace-verify.html`，使用支持 Wasm-GC 和 JS String Builtins 的新版 Chromium 系浏览器。WebAssembly 引擎已内嵌在单一 HTML 中，不请求网络、不上传数据。可载入协议、CSV、切换三态样例、查看状态图／采样散点／源行诊断并下载 JSON。Python 仅用于打包 HTML，不参与验证计算。浏览器不支持相应特性时使用原生 CLI。

## 项目结构

- `protocol.mbt`：严格 DSL 解析及有限状态编译，嵌套有界 repeat。
- `csv.mbt`、`trace.mbt`：含来源行号的 CSV / BDF 子集导入。
- `verdict.mbt`、`monitor.mbt`：保守区间判定、序列匹配与解释。
- `report.mbt`：JSON、诊断 CSV、DOT 状态机和位置式协议差异。
- `cmd/main`：原生 CLI；`web`：MoonBit Wasm-GC 导出及本地界面。
- `verify_wbtest.mbt`：真实执行的回归测试；`scripts`：CLI/Wasm/真实数据可复现核验。
- `legacy`：原 BatteryLab 探索性容量积分代码，仅保留早期开发成果，**不计入现项目独立贡献或测试数量**。
- `docs`：中英文规则、API、数学模型、来源及验收缺口。

## 支持范围

通用 CSV 和 BDF 的指定字段（两种表头），不是全格式验证器。可处理固定顺序、嵌套有界循环、明确电流/电压/时间范围、单个阈值截止。支持不精确测量、采样间隔、记录序号缺失、缺少步骤标识和完整性声明。条件分支、多个截止条件布尔组合、流式处理及设备原始二进制格式不在此版本中。BDF 转换可由成熟项目在上游完成。

## 真实数据验证

SINTEF Li-Gr / LANDT 公共 BDF 样本，25,162 行；按原 SHA-256 下载，不修改原始数据。只对**示范协议假设**运行，未获得实验者的原始指令，故不得宣称已验证真实实验原协议。详见 [验证说明](docs/validation.md)。

## 许可和状态

[Apache-2.0](LICENSE)。公开源码候选版 0.1.2，模块名 `lizhi-233/cyclertrace_verify`。Mooncakes 账号归属待核实，尚未正式发布。可用 `python3 scripts/smoke_consumer.py` 从本地 ZIP 验证外部模块调用。仅需 Wasm 时加 `--wasm-only`。详见[发布清单](docs/release-checklist.md)。

[0.1.2 实测](docs/evidence.md) 覆盖同一组 108 项原生和 Wasm-GC 测试。新增工步计时矛盾检查和放电迟停案例。参阅 [AI 辅助说明](AI_DEVELOPMENT.md) 和[贡献指南](CONTRIBUTING.md)。
