#!/usr/bin/env python3
"""
parse_results.py — JMeter Results Parser & Threshold Checker
Author: Hitesh Patil

Reads a JMeter .jtl results file, calculates key performance metrics,
compares against defined thresholds, and prints a formatted summary report.

Usage:
    python3 scripts/parse_results.py \
        --results reports/load_test_2024/results.jtl \
        --thresholds config/thresholds.properties \
        --output reports/load_test_2024/summary.txt
"""

import argparse
import csv
import sys
from pathlib import Path
from datetime import datetime


# ── Helpers ───────────────────────────────────────────────────────────────────

def load_properties(filepath: str) -> dict:
    """Load a .properties file into a dict."""
    props = {}
    with open(filepath, "r") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#"):
                key, _, value = line.partition("=")
                props[key.strip()] = value.strip()
    return props


def percentile(data: list, p: float) -> float:
    """Calculate the Nth percentile of a sorted list."""
    if not data:
        return 0.0
    sorted_data = sorted(data)
    index = int(len(sorted_data) * p / 100)
    return sorted_data[min(index, len(sorted_data) - 1)]


def parse_jtl(filepath: str) -> dict:
    """
    Parse a JMeter JTL (CSV format) results file.
    Returns a dict of aggregate metrics.
    """
    response_times = []
    total = 0
    errors = 0
    start_time = None
    end_time = None

    with open(filepath, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            try:
                elapsed = int(row.get("elapsed", 0))
                timestamp = int(row.get("timeStamp", 0))
                success = row.get("success", "true").lower() == "true"

                response_times.append(elapsed)
                total += 1
                if not success:
                    errors += 1

                if start_time is None or timestamp < start_time:
                    start_time = timestamp
                if end_time is None or timestamp > end_time:
                    end_time = timestamp

            except (ValueError, KeyError):
                continue

    if total == 0:
        print("❌ No results found in JTL file. Is the path correct?")
        sys.exit(1)

    duration_sec = ((end_time - start_time) / 1000) if (start_time and end_time) else 1
    throughput = total / duration_sec if duration_sec > 0 else 0
    error_rate = (errors / total) * 100 if total > 0 else 0

    return {
        "total":        total,
        "errors":       errors,
        "passed":       total - errors,
        "error_rate":   round(error_rate, 2),
        "avg_ms":       round(sum(response_times) / len(response_times), 0),
        "min_ms":       min(response_times),
        "max_ms":       max(response_times),
        "p50_ms":       percentile(response_times, 50),
        "p90_ms":       percentile(response_times, 90),
        "p95_ms":       percentile(response_times, 95),
        "p99_ms":       percentile(response_times, 99),
        "throughput":   round(throughput, 1),
        "duration_sec": round(duration_sec, 0),
        "start_time":   datetime.fromtimestamp(start_time / 1000).strftime("%Y-%m-%d %H:%M:%S") if start_time else "N/A",
    }


def check_thresholds(metrics: dict, thresholds: dict) -> list:
    """
    Compare metrics against thresholds.
    Returns a list of (check_name, value, threshold, passed) tuples.
    """
    checks = []

    def check(label, actual, threshold_key, mode="max"):
        threshold = float(thresholds.get(threshold_key, 0))
        if mode == "max":
            passed = actual <= threshold
        else:  # min
            passed = actual >= threshold
        checks.append((label, actual, threshold, passed, mode))

    check("Error Rate (%)",      metrics["error_rate"], "max_error_rate_percent",   mode="max")
    check("Avg Response (ms)",   metrics["avg_ms"],     "max_response_time_ms",     mode="max")
    check("P90 Response (ms)",   metrics["p90_ms"],     "p90_response_time_ms",     mode="max")
    check("P95 Response (ms)",   metrics["p95_ms"],     "p95_response_time_ms",     mode="max")
    check("P99 Response (ms)",   metrics["p99_ms"],     "p99_response_time_ms",     mode="max")
    check("Throughput (req/s)",  metrics["throughput"], "min_throughput_rps",       mode="min")

    return checks


def format_report(metrics: dict, checks: list) -> str:
    """Format metrics and threshold results into a readable summary."""
    overall = all(c[3] for c in checks)

    lines = [
        "",
        "=" * 47,
        "    PERFORMANCE TEST RESULTS SUMMARY",
        "=" * 47,
        f"  Timestamp      : {metrics['start_time']}",
        f"  Duration       : {int(metrics['duration_sec'])}s",
        "-" * 47,
        f"  Total Requests : {metrics['total']:,}",
        f"  Passed         : {metrics['passed']:,}  ({100 - metrics['error_rate']:.2f}%)",
        f"  Failed         : {metrics['errors']:,}  ({metrics['error_rate']:.2f}%)",
        "-" * 47,
        "  Response Times:",
        f"    Average      : {int(metrics['avg_ms'])} ms",
        f"    Min          : {metrics['min_ms']} ms",
        f"    P50 (Median) : {int(metrics['p50_ms'])} ms",
        f"    P90          : {int(metrics['p90_ms'])} ms",
        f"    P95          : {int(metrics['p95_ms'])} ms",
        f"    P99          : {int(metrics['p99_ms'])} ms",
        f"    Max          : {metrics['max_ms']} ms",
        "-" * 47,
        f"  Throughput     : {metrics['throughput']} req/sec",
        "-" * 47,
        "  Threshold Checks:",
    ]

    for label, actual, threshold, passed, mode in checks:
        status = "✅ PASS" if passed else "❌ FAIL"
        operator = "<=" if mode == "max" else ">="
        lines.append(f"    {status}  {label}: {actual} (threshold: {operator} {threshold})")

    lines += [
        "-" * 47,
        f"  OVERALL: {'✅ PASSED' if overall else '❌ FAILED'}",
        "=" * 47,
        "",
    ]
    return "\n".join(lines)


# ── Main ──────────────────────────────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(description="Parse JMeter results and check thresholds")
    parser.add_argument("--results",    required=True, help="Path to JMeter .jtl results file")
    parser.add_argument("--thresholds", required=True, help="Path to thresholds.properties file")
    parser.add_argument("--output",     required=False, help="Path to write summary text file")
    args = parser.parse_args()

    if not Path(args.results).exists():
        print(f"❌ Results file not found: {args.results}")
        sys.exit(1)

    if not Path(args.thresholds).exists():
        print(f"❌ Thresholds file not found: {args.thresholds}")
        sys.exit(1)

    metrics = parse_jtl(args.results)
    thresholds = load_properties(args.thresholds)
    checks = check_thresholds(metrics, thresholds)
    report = format_report(metrics, checks)

    print(report)

    if args.output:
        Path(args.output).parent.mkdir(parents=True, exist_ok=True)
        with open(args.output, "w") as f:
            f.write(report)

    overall_passed = all(c[3] for c in checks)
    sys.exit(0 if overall_passed else 1)


if __name__ == "__main__":
    main()
