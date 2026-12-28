# Analysis Script

`performance_analysis.py` uses only the Python standard library, invokes no
external tools, and summarizes future manually supplied measurement CSVs.
It refuses to overwrite an existing output file.

Usage:

```bash
python3 scripts/performance_analysis.py --input <completed.csv> --output <new.json>
```

Copy `reports/measurements_template.csv`, fill actual counter deltas (from
`status.performance` after reset through drained halt, or matched start/end
deltas), and pass the copy. Required counters (`cycles`, `instructions_retired`)
must be nonnegative integers; blank optional cells become JSON `null`; zero
denominators produce `null` ratios. `clock_period_ns` is optional and is never
reported as a measured `Fmax`.

The script does not run simulation, synthesis, or BSC, and does not validate
architectural correctness.
