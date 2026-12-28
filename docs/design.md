> Historical BatteryLab exploratory design, superseded by [MoonCell Verify pivot](pivot.md). Not the current verification contract.

# Design: auditable battery cycling analysis

## Domain boundary
One CSV describes one cell. Each sample specifies `cycle`, `phase`, `time_s`, `current_mA`, `voltage_V`. Input must retain acquisition order; timestamps are global elapsed seconds. Phase identifies charge/discharge/rest independently from current sign. Each phase should contain both interval endpoints; time may repeat at a phase boundary. No silent unit inference, sorting, interpolation across missing rows, or clipping efficiency. Mass in mg is optional and explicitly denotes active material mass; without it specific capacity remains unavailable. Default CE convention is discharge/charge; reverse only by explicit option. Reference cycle is explicit or first eligible paired cycle.

## Pipeline
CSV parse → validation and line-level diagnostics → accepted samples (original row provenance) → integrate consecutive same-cycle same-phase intervals by trapezoid in mAh → cycle metrics and within-cycle phase capacity curve → CSV and SVG exports. A gap, invalid data row, unexpected timestamp or incomplete phase invalidates use of affected cycle metrics for CE/retention; partial integrated totals remain visible and clearly flagged. No integration across phase/cycle boundaries; a nonzero transition gap is flagged. Thresholds are configurable, not chemistry-independent safety standards. Synthetic examples are analytical fixtures, not experiments.

Core functions are pure MoonBit; native CLI handles local I/O. Test hand-derived numerical cases, malformed input, sequential gaps, sign conventions, baseline selection and CLI exports. No external paid dependencies, no remote publication.
