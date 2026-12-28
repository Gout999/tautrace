# TauTrace

[![Verify](https://github.com/Gout999/tautrace/actions/workflows/check.yml/badge.svg)](https://github.com/Gout999/tautrace/actions/workflows/check.yml)

**How stable is a reading over one second, ten seconds, or a minute?** TauTrace is a pure MoonBit library for overlapping Allan deviation (OADEV) and overlapping Hadamard deviation (OHDEV). Give it regularly indexed sensor readings or clock data. It reports the deviation and the number of usable window comparisons at each averaging time.

**中文簡介**　缺失樣本會令兩段原本穩定的讀數看起來有雜訊。TauTrace 保留取樣序號，在缺口處重新累積窗口，並顯示每個時間尺度可用的比較次數。內附命令列範例及可離線操作的繁體中文示範。

## A six-point counterexample

A logger resets during a dropout. Its last three readings before the reset are all zero. Its next three readings are all 100. Tick 3 is missing.

| Tick | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Reading | 0 | 0 | 0 | — | 100 | 100 | 100 |

At one tick per window, dropping the gap creates an extra comparison between 0 and 100. This gives OADEV = √1000 ≈ **31.62278** over five pairs. TauTrace uses the four continuous pairs and returns **0**. At two ticks per window neither segment is long enough, so the estimate is absent. Reporting zero there would imply a measurement that never happened.

## Run from source

Install the [MoonBit toolchain](https://www.moonbitlang.com/download/) and Git. The library has no third-party runtime dependencies. The reference run used moonc v1.0.0-rc3 and moon 0.1.20261218.

```sh
git clone https://github.com/Gout999/tautrace.git
cd tautrace
moon check --deny-warn
moon build
moon test
moon run cmd/example
moon run cmd/measure -- 1 "$(cat examples/gap.csv)"
```

The CLI takes a sampling period in seconds followed by the CSV text as one argument. Use it for small, non-sensitive inputs that fit the shell argument limit. The gap example prints the following JSON, formatted here for readability.

```json
{
  "samples": 6,
  "segments": 2,
  "points": [
    {"factor":1,"tau":1,"allan":{"value":0,"terms":4},"hadamard":{"value":0,"terms":2}},
    {"factor":2,"tau":2}
  ]
}
```

For the **offline demo**, download the `TauTrace-offline` artifact from a [successful GitHub Actions run](https://github.com/Gout999/tautrace/actions/workflows/check.yml) or run the following with Node.js 22+.

```sh
node scripts/demo.mjs
```

Open `_build/TauTrace.html` in a browser. Choose a restart, linear ramp or NIST fixture. Change the averaging time or paste up to 50,000 measurements. Exporting the table saves a local CSV. The HTML embeds the compiled MoonBit engine. No server or network access is needed.

## Use the MoonBit API

See the [generated public interface](pkg.generated.mbti), [example package](cmd/example) and [black-box tests](trace_test.mbt). From another package in the same checkout, import `"Gout999/tautrace"` in `moon.pkg`. Once you have imported the package, a minimal program is

```moonbit
fn main {
  let samples = @tautrace.read_ticks("0,0\n1,0\n2,0\n4,100\n5,100\n6,100")
  let report = @tautrace.trace(samples, 1.0, [1, 2])
  if report.points[0].allan is Some(e) {
    println(e.value)
    println(e.terms)
  }
}
```

| Data source | Entry point | Interpretation |
| --- | --- | --- |
| Continuous stationary gyroscope log | `oadev(rates, m)` and `ohdev(rates, m)` | Deviation in the original rate units. An ideal linear rate ramp cancels in OHDEV. |
| Clock time-error samples in seconds | `phase_to_rates(offsets, seconds)` then `trace` | Each adjacent difference divided by the sample period yields fractional frequency. Missing intervals yield no derivative. |
| Live telemetry | `Meter::new(m)`, `push(x)`, `gap()`, `allan()`, `hadamard()` | Send a gap before resuming after a lost tick. Snapshots preserve accumulated evidence. |

**Input contract.** One optional exact header `tick,value`, then two unquoted numeric fields per row. Blank rows are ignored. Ticks are strictly increasing non-negative Int32 indices with at most 10 decimal digits. Each missing tick denotes a lost sample. Use a positive finite period and finite values. `InvalidRow` counts physical lines from one. Array errors count observations from zero. The CLI and demo select powers of two. The library accepts custom factors in the supplied order.

## How it works

For factor *m*, each block contains *m* consecutive readings. Its duration is τ = *m* × sampling period. Advance one sample after each comparison. For consecutive block means A, B and C the statistics are

- OADEV = √mean((B − A)² / 2)
- OHDEV = √mean(((C − B) − (B − A))² / 6)

For each continuous segment of length *n*, the respective term counts are max(0, *n* − 2*m* + 1) and max(0, *n* − 3*m* + 1). Pool the squared differences across segments before taking the square root. This gives each valid comparison equal weight. Gaps leave completed sums intact and reset all pending windows.

The batch path uses centered prefix sums. The streaming path uses a circular buffer of *m* readings and 2*m* window sums, a compensated rolling sum and scaled sums of squares. Updates take O(1) time per factor. A report for *k* factors processes the input in O(*nk*) time using O(max *m* + *k*) extra live storage. For a live stream keep one meter per required factor.

**Boundaries.** The grid must be regular apart from missing ticks. The library performs no interpolation, jitter correction, automatic outlier removal or sensor calibration. A gap can hide a real change. Inspect segment boundaries separately. The counts describe overlapping comparisons, which can be correlated. They do not provide confidence intervals. Meter and report factors are capped at 1,000,000. A meter accepts at most 2,147,483,647 samples across all segments. Very large magnitudes or long records can still cause floating-point cancellation or overflow. Rescale before analysis if needed.

## Validation and provenance

```sh
moon test --target wasm,wasm-gc,js,native
moon build bridge --target js --release
node scripts/check-bridge.mjs
node scripts/benchmark.mjs
```

- The nine NBS values and the portable 1,000-point generator follow W. J. Riley, [NIST SP 1065, Handbook of Frequency Stability Analysis](https://doi.org/10.6028/NIST.SP.1065), §§12.3–12.4, Tables 29–31. Ten published OADEV/OHDEV values are checked to their displayed precision. The portable fixture includes the initial seed as its first reading.
- The prefix and streaming paths are compared on 600 prefixes across five factors. An early discrepancy in rounded means led to subtracting window sums before dividing by the factor. The exact-equality regression uses bounded, exactly representable inputs.
- An independent JavaScript enumerator checks all 6,544 eight-tick sequences over missing, −1 and 2 that contain at least two observations. It compares availability, counts and values for 25,568 point/statistic combinations with absolute tolerance 1e−12.
- The benchmark checks term counts on synthetic traces up to 50,000 readings and prints the median of seven runs after warmup. Timing includes CSV parsing, estimates and JSON serialization. It excludes rendering. Hardware and runtime affect throughput.
- This implementation follows the mathematical definitions in NIST SP 1065. [AllanTools](https://allantools.readthedocs.io/en/stable/functions.html) was consulted for terminology and definitions. No AllanTools source or executable is bundled. The restart and ramp fixtures are synthetic. No hardware measurements or metrology certification are claimed.

## Development and license

OpenAI Codex generated the implementation, tests, demo and documentation and ran the recorded checks. The automated tests document the scope of verification. Review assumptions and test with representative data before using results in engineering decisions.

[MIT license](LICENSE)
