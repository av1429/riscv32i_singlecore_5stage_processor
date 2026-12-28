#!/usr/bin/env python3
"""Summarize future user-supplied counter CSVs. Never run during creation."""
import argparse
import csv
import json
import math
from pathlib import Path

REQUIRED = ("cycles", "instructions_retired")
OPTIONAL_COUNTS = (
    "branch_instructions", "load_instructions", "store_instructions",
    "stall_cycles", "flush_cycles", "redirect_events", "flushed_slots",
)


def count_value(row, name, required=False):
    text = (row.get(name) or "").strip()
    if not text:
        if required:
            raise ValueError(f"missing required counter {name}")
        return None
    value = int(text, 10)
    if value < 0:
        raise ValueError(f"{name} must be nonnegative")
    return value


def ratio(numerator, denominator):
    if numerator is None or denominator is None or denominator == 0:
        return None
    return numerator / denominator


def summarize(row):
    result = {name: (row.get(name) or "").strip() for name in ("design", "workload", "run_id", "source")}
    if not result["design"] or not result["workload"]:
        raise ValueError("design and workload are required")
    for name in REQUIRED:
        result[name] = count_value(row, name, required=True)
    for name in OPTIONAL_COUNTS:
        result[name] = count_value(row, name)
    cycles = result["cycles"]
    retired = result["instructions_retired"]
    if retired > cycles:
        raise ValueError("instructions_retired exceeds cycles for a single-issue core")
    for name in ("branch_instructions", "load_instructions", "store_instructions"):
        if result[name] is not None and result[name] > retired:
            raise ValueError(f"{name} exceeds retired instructions")
    for name in ("stall_cycles", "flush_cycles"):
        if result[name] is not None and result[name] > cycles:
            raise ValueError(f"{name} exceeds observed cycles")
    result["cpi"] = ratio(cycles, retired)
    result["ipc"] = ratio(retired, cycles)
    result["branch_frequency"] = ratio(result["branch_instructions"], retired)
    loads, stores = result["load_instructions"], result["store_instructions"]
    accesses = None if loads is None or stores is None else loads + stores
    if accesses is not None and accesses > retired:
        raise ValueError("load plus store count exceeds retired instructions")
    result["load_store_frequency"] = ratio(accesses, retired)
    result["redirect_frequency"] = ratio(result["redirect_events"], retired)
    period_text = (row.get("clock_period_ns") or "").strip()
    period = float(period_text) if period_text else None
    if period is not None and (not math.isfinite(period) or period <= 0):
        raise ValueError("clock_period_ns must be a finite positive number")
    result["clock_period_ns"] = period
    result["clock_frequency_mhz"] = None if period is None else 1000.0 / period
    result["elapsed_time_ns"] = None if period is None else cycles * period
    # A selected period is not proof of timing closure and is never reported as Fmax.
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True, help="completed measured-counter CSV")
    parser.add_argument("--output", type=Path, required=True, help="output JSON; must not exist")
    args = parser.parse_args()
    if args.output.exists():
        parser.error("output already exists; select a new path to preserve prior reports")
    try:
        records = []
        with args.input.open(newline="", encoding="utf-8") as handle:
            reader = csv.DictReader(handle)
            required_headers = {"design", "workload", *REQUIRED}
            if not required_headers.issubset(set(reader.fieldnames or ())):
                raise ValueError("input lacks required CSV headers")
            for line_number, row in enumerate(reader, start=2):
                if not any((value or "").strip() for value in row.values()):
                    continue
                try:
                    records.append(summarize(row))
                except (ValueError, TypeError) as error:
                    raise ValueError(f"CSV row {line_number}: {error}") from error
        if not records:
            raise ValueError("no measurement rows were supplied")
        payload = {"schema_version": 1, "kind": "workload_measurements", "records": records}
        with args.output.open("x", encoding="utf-8") as handle:
            json.dump(payload, handle, indent=2, allow_nan=False)
            handle.write("\n")
    except (OSError, ValueError, TypeError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
