# Performance Validation

## Goal

Measure real improvements without weakening the Strict security boundary. A 100x improvement is a stretch target, not a claim.

## Rules

- Record a baseline before changing the implementation.
- Use identical input datasets and machine/runtime conditions before and after.
- Separate microbenchmarks from end-to-end application measurements.
- Measure cold and warm runs, median and p95 latency, throughput, memory and CPU.
- Include realistic profile/session counts, not only synthetic worst cases.
- Keep security checks and zero-egress tests enabled during performance work.

## Existing microbenchmark observation

A prior isolated synthetic lookup experiment reported a maximum 92.91x speedup for a Set-based lookup at 4,096 profiles and 500,000 records. At 8 profiles, the Set path was slower (0.27x relative to the array path). These numbers are not an end-to-end application benchmark and have not yet been independently reproduced from this repository.

The implementation must therefore use measured workload thresholds, not a blanket data-structure replacement.

## Required benchmark suite

1. Session discovery and initial indexing.
2. Incremental indexing after one new session.
3. Search latency across 1k / 10k / 100k / 500k records.
4. Profile switching and filtering.
5. Memory footprint after long-running use.
6. Cold launch and warm launch.
7. UI responsiveness under concurrent indexing.

## Reporting

Every performance claim must include machine model, OS version, compiler/build configuration, dataset shape, command, repetitions, raw output and calculation method. Report both wins and regressions.

## Acceptance

A 100x claim is valid only for the specifically named workload if reproducible measurements demonstrate at least 100x under equivalent conditions. It must never be generalized to the whole app without end-to-end evidence.