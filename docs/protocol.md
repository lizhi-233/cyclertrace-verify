# MCV line-based protocol language v0.1

UTF-8, LF/CRLF, whitespace-separated tokens, comments from # to end of line. Every instruction on one line. IDs consist of ASCII letters, digits, underscore, hyphen or period (1–80 chars). Matching is exact and case-sensitive. There is no execution of host commands, evaluation of arbitrary expressions, or hardware control.

```text
protocol example
max_gap_s 10
current_error_A 0.005
voltage_error_V 0.002
time_error_s 0.05
stop_latency_s 10
repeat 2
  step 1
    current_A 0.95 1.05
    voltage_V 3.0 4.25
    duration_s 0 3600
    cutoff voltage_V >= 4.2
  end
  step 2
    current_A -0.01 0.01
    voltage_V 3.0 4.25
    duration_s 60 70
  end
endrepeat
```

Example is a DSL illustration, not a recommended protocol or real measurement.

- Exactly one `protocol ID`, mandatory positive `max_gap_s`. Optional nonnegative absolute errors default zero; `stop_latency_s` defaults to max_gap_s. Settings before steps/loops. Errors must describe calibrated instruments or explicitly stated analysis assumptions. Numerical ranges inclusive, finite, lower <= upper. Duration is nonnegative. No default physical voltage/current limits are invented.
- Required per-step blocks: `current_A min max`, `voltage_V min max`, `duration_s min max`; optional one `cutoff SIGNAL >=|<= VALUE`. SIGNAL: current_A, voltage_V, abs_current_A, elapsed_s. The compiler rejects impossible cutoff relative to the constrained range. Termination policy: first *observed* definitely satisfied threshold is a cutoff witness; allowed latency applies from that witness. Noise straddling a threshold is uncertain, not a crossing.
- Nested repeat 1…10000, max nesting 16, expansion max 10000 states. Compile to numbered occurrences with source lines and next-state references. Consecutive equal identifiers are rejected because the monitor cannot reliably distinguish two contiguous occurrences from one. Conditional jumps, mixed Boolean predicates and unbounded loops deferred.
- `compile` emits JSON graph (terminal next is null) and optional DOT. `diff` compares expanded positions and settings, ignoring source line shifts, not proving equivalence.

## Trace contract

| Generic | BDF preferred | BDF machine key | Units |
|---|---|---|---|
| time_s | Test Time / s | test_time_second | s, global elapsed |
| current_A (or current_mA) | Current / A | current_ampere | A, generic mA converted /1000 |
| voltage_V | Voltage / V | voltage_volt | V |
| step | Step ID | step_id | exact string identifier |
| step_time_s | Step Time / s | step_time_second | seconds since step start |
| record_index | Record Index / 1 | record_index | integer source record |
| event | extension only | event | start/end/sample |

First three required; step missing means order cannot be proven. Optional events are **not standard BDF fields**; use only if independently available. BDF positive current = charging, negative = discharging (see [official specification](https://github.com/battery-data-alliance/battery-data-format)). Generic uses same convention; convert other signs before validation and declare provenance. Read one cell/test per CSV. Extra columns ignored, duplicate/alias collision rejected. No automatic conversion of vendor Excel/GBK files; convert upstream. No invented event or phase based on measured current.

Example source row in generic:
```csv
time_s,step,current_A,voltage_V,step_time_s,event,record_index
0,CC,1,3.5,0,start,1
```

An instrument recording may omit step identifiers, boundary markers or time. Preserve source order. Non-monotonic time/index, missing records or gap exceeding declared bound are evidence defects, not automatic physical violations.


## v0.1.1 input and export limits

Verification import accepts up to 50,000 observation records, 128 CSV columns (including ignored extras), and 8 Mi code units of text. Protocol text: 256 Ki code units. CLI and file picker preflight cap regular files at 8 MiB and 256 KiB respectively. Browser text and core limits use code units, not UTF-8 byte counts; imported file sizes use bytes. CLI batch: at most 16 paths, 16 MiB aggregate bytes and 50,000 aggregate records. Over-limit inputs return input error (exit 3), never a partial pass. Low-level parse_csv remains an unbounded parser for trusted text. Memory is proportional to input and diagnostics; no streaming yet. JSON is lossless for report text; findings CSV prefixes potentially spreadsheet-formula-like text with an apostrophe to reduce formula injection. Review untrusted CSV before opening it in a spreadsheet.
