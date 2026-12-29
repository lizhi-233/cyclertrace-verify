# Verification model and numerical assumptions

## 1. Semantics

A finite sequence of prescribed states S=(s₁,…,sₙ) has step identifiers and range/cutoff predicates. Parse the trace into consecutive observed identifier segments G=(g₁,…,gₘ), retaining physical source row numbers. Missing identifiers and malformed rows remain diagnostics. A sample is never moved or imputed.

If G is not a subsequence of S, it cannot be made consistent by merely inserting unobserved prescribed states; with reliable observed ordering this is a definite **recorded order violation**. If G is a proper subsequence, missing states are **insufficient**, not proof a physical step was skipped. Greedy forward and backward subsequence scans compute earliest/latest feasible positions of each segment. If positions differ, the segment is ambiguous; do not attribute numeric measurements to a single occurrence. This is O(n+m) in states/segments, excluding parsing and report generation. Unreliable time/record order also withholds alignment judgment. Explicit IDs are trusted as recorded labels, not independently authenticated.

## 2. Measurement interval

Measured x, declared absolute uncertainty e ≥ 0: actual interval at that observation is [x−e,x+e]. For allowed closed interval [L,U]:

- PASS if x−e ≥ L and x+e ≤ U.
- FAIL if x+e < L or x−e > U (disjoint).
- INSUFFICIENT otherwise, including absent measurement.

For absolute current, transform interval to [max(0,|I|−e),|I|+e]. Threshold comparison x≥c passes when the lower bound ≥ c, fails when the upper bound < c, otherwise insufficient. Reverse for ≤. Use signed current in ampere, voltage in volt. Values at inclusive boundaries satisfy the range only when their whole uncertainty interval does.

This is interval arithmetic under an absolute-bound assumption, not a statistical confidence interval. Errors are provided by the experimenter; choosing them from the same measurement can bias the result. No guarantee of continuous-time limits between samples.

## 3. Time bounds

Let first and last observed timestamps be t₀,t₁. Each has absolute error eₜ. A prior/next explicit observed state bounds a transition in the interval between samples. Explicit start/end event or trusted --complete for global first/last sample can tighten the bound. Reported step elapsed τ supplies a start constraint [t−τ−2eₜ,t−τ+2eₜ] (same absolute error bound applied to both clocks). Intersect all available start constraints. Contradiction ⇒ insufficient.

Given start S∈[Sₗ,Sᵤ] and end E∈[Eₗ,Eᵤ], conservative duration D∈[max(0,Eₗ−Sᵤ), Eᵤ−Sₗ]. Unknown upper bound remains null in JSON (not zero/infinity or a guessed timestamp). It can still prove a violation if the lower bound is greater than the allowed maximum. With unknown or inconsistent timing, do not claim a duration or cutoff conclusion. A contradictory interior start/end marker or incompatible elapsed values now also prevents a cutoff decision. Numerical semantics are explicitly based on the parsed binary64 nominal numbers (including generic mA-to-A conversion); no claim of exact decimal arithmetic. v0.1.1 computes measurement/time endpoints with outward-directed addition/subtraction using a TwoSum residual and adjacent binary64 value. A nonzero uncertainty is not rounded inward into a false pass. Exact binary operations keep exact inclusive endpoints; rounding may change a near-edge definite verdict to insufficient. Nonfinite intermediate bounds are withheld and nonzero inputs that underflow to zero are rejected. The error bounds should include instrument resolution and any upstream decimal/unit-conversion uncertainty. TwoSum is a standard numerical technique; see [Ogita, Rump & Oishi (2005)](https://doi.org/10.1137/030601818), not a new mathematical invention.

If any adjacent known timestamps have Δt+2eₜ greater than max_gap_s, or source index breaks, or records are malformed/missing step ID, coverage is incomplete. Current implementation conservatively withholds all duration/cutoff conclusions for that trace in presence of such coverage defects, yet retains uniquely attributable range observations. No interpolation. A later version can limit impact to affected state intervals after validating it.

Worked example: exact start at 0 s, last at 4 s with exact end marker yields D=[4,4] s. With ±0.1 s timestamp/elapsed uncertainty and same evidence, bounds can be [3.8,4.2] s; duration requirement [4,4] cannot be proven. Without an end bound, D has unknown upper bound. Missing a sample is not proof that a step failed.

## 4. Cutoff and latency

For voltage/current cutoff, evaluate the last observed sample of a closed step. If definitely false at a trusted exact endpoint → FAIL; if boundary time is merely bracketed, false on last sample → INSUFFICIENT (threshold could have been met later). For elapsed cutoff use the duration interval. A definitely satisfied sampled cutoff is a witness. If a subsequent same-state observation is still present at a delay lower bound t_last−t_witness−2eₜ greater than allowed latency, report late_cutoff FAIL. To prove latency, upper exit time minus lower witness time must be within allowed delay. No closed bound, contradictory event/elapsed timing, or insufficient witness evidence ⇒ insufficient. Does not claim actual analog threshold crossing time or detect unobserved overshoot.

## 5. Result composition

FAIL outranks INSUFFICIENT, which outranks PASS. Report JSON contains compiled protocol, every finding with physical trace line range, state index, DSL line, allowed interval and observation interval where available, and per-state observed sample counts and checks. State 0/line 0 not a data location (global diagnostics use null state and line 0). Source line is starting physical CSV line, including quoted newlines. All major scientific assumptions are stated in the protocol/report; a sample pass is not proof of battery safety, entire trace authenticity or regulatory compliance.

### Clock consistency (0.1.2)

At an explicit or trusted start the elapsed reading must include zero within its own error. The wall clock and the start refer to one instant. An elapsed reading of 2 s with ±1 s uncertainty contradicts that marker even when the global timestamp is uncertain. Within a segment each elapsed upper bound must reach the largest prior lower bound. Missing optional readings do not reset this constraint. These are necessary consistency checks, not a general clock reconstruction algorithm. Two new regressions reproduced false passes before the fix. The touching-interval case guards against rejecting a possible shared endpoint.
