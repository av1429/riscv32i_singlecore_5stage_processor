# Measurement Reports

Status: **NOT MEASURED**. This directory contains templates and input schemas
only. While the BSV source compiles cleanly with `bsc -verilog` and `bsc -sim`,
no functional simulation, workload execution, synthesis, physical
implementation, timing, power, or Python analysis has been performed.

- `performance_template.md`: per-workload observations and counter definitions.
- `area_power_template.md`: physical metrics and required provenance.
- `measurements_template.csv`: empty counter inputs for `scripts/performance_analysis.py`.

Copy templates to new report files when actual evidence exists. Mark each entry
`MEASURED`, `ANALYTICAL`, or `NOT MEASURED`, include source report paths, and
preserve units and scope. A blank/TBD/null field never means zero.
