#!/bin/bash
# =============================================================================
# generate_report.sh — JMeter HTML Report Generator
# Author: Hitesh Patil
# Usage: bash scripts/generate_report.sh <results.jtl> <output-dir>
# =============================================================================

set -e

RESULTS_FILE="${1}"
OUTPUT_DIR="${2:-reports/html-report}"
JMETER_HOME="${JMETER_HOME:-/opt/apache-jmeter}"

if [[ -z "$RESULTS_FILE" ]]; then
  echo "Usage: bash scripts/generate_report.sh <results.jtl> [output-dir]"
  exit 1
fi

if [[ ! -f "$RESULTS_FILE" ]]; then
  echo "❌ Results file not found: $RESULTS_FILE"
  exit 1
fi

# Remove existing report dir if present (JMeter fails if dir already exists)
if [[ -d "$OUTPUT_DIR" ]]; then
  rm -rf "$OUTPUT_DIR"
fi

mkdir -p "$OUTPUT_DIR"

echo "▶  Generating JMeter HTML Dashboard Report..."
echo "   Input  : $RESULTS_FILE"
echo "   Output : $OUTPUT_DIR"

"${JMETER_HOME}/bin/jmeter" \
  -g "$RESULTS_FILE" \
  -o "$OUTPUT_DIR"

echo ""
echo "✅ Report generated successfully!"
echo "   Open: $OUTPUT_DIR/index.html"
