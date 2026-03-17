#!/bin/bash
# =============================================================================
# run_test.sh — JMeter Performance Test Runner
# Author: Hitesh Patil
# Usage: bash scripts/run_test.sh --test load --env staging --users 500 --duration 300
# =============================================================================

set -e

# ── Defaults ──────────────────────────────────────────────────────────────────
TEST_TYPE="load"
ENVIRONMENT="staging"
USERS=100
DURATION=300
GENERATE_REPORT=false
JMETER_HOME="${JMETER_HOME:-/opt/apache-jmeter}"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
RESULTS_DIR="reports/${TEST_TYPE}_${TIMESTAMP}"
LOG_FILE="${RESULTS_DIR}/jmeter.log"

# ── Argument parser ───────────────────────────────────────────────────────────
while [[ "$#" -gt 0 ]]; do
  case $1 in
    --test)      TEST_TYPE="$2";      shift ;;
    --env)       ENVIRONMENT="$2";   shift ;;
    --users)     USERS="$2";         shift ;;
    --duration)  DURATION="$2";      shift ;;
    --report)    GENERATE_REPORT=true ;;
    --help)
      echo "Usage: bash scripts/run_test.sh [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --test       Test type: load | stress | spike | soak  (default: load)"
      echo "  --env        Environment: dev | staging | prod         (default: staging)"
      echo "  --users      Number of concurrent users               (default: 100)"
      echo "  --duration   Test duration in seconds                 (default: 300)"
      echo "  --report     Generate HTML report after test"
      exit 0 ;;
    *) echo "❌ Unknown option: $1"; exit 1 ;;
  esac
  shift
done

# ── Validate inputs ───────────────────────────────────────────────────────────
VALID_TESTS=("load" "stress" "spike" "soak")
if [[ ! " ${VALID_TESTS[*]} " =~ " ${TEST_TYPE} " ]]; then
  echo "❌ Invalid test type: ${TEST_TYPE}. Choose from: load, stress, spike, soak"
  exit 1
fi

if [[ "${ENVIRONMENT}" == "prod" ]]; then
  echo "⚠️  WARNING: You are targeting PRODUCTION environment!"
  read -p "   Type 'yes' to confirm: " confirm
  if [[ "$confirm" != "yes" ]]; then
    echo "Aborted."
    exit 0
  fi
fi

# ── Load environment config ───────────────────────────────────────────────────
CONFIG_FILE="config/environments.properties"
if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "❌ Config file not found: $CONFIG_FILE"
  exit 1
fi

TARGET_HOST=$(grep "^${ENVIRONMENT}.host=" "$CONFIG_FILE" | cut -d'=' -f2)
TARGET_PORT=$(grep "^${ENVIRONMENT}.port=" "$CONFIG_FILE" | cut -d'=' -f2)
PROTOCOL=$(grep "^${ENVIRONMENT}.protocol=" "$CONFIG_FILE" | cut -d'=' -f2)
BASE_PATH=$(grep "^${ENVIRONMENT}.base_path=" "$CONFIG_FILE" | cut -d'=' -f2)

if [[ -z "$TARGET_HOST" ]]; then
  echo "❌ Environment '${ENVIRONMENT}' not found in $CONFIG_FILE"
  exit 1
fi

# ── Setup results directory ───────────────────────────────────────────────────
mkdir -p "${RESULTS_DIR}"
RESULTS_FILE="${RESULTS_DIR}/results.jtl"
TEST_PLAN="test-plans/${TEST_TYPE}_test.jmx"

# ── Print summary ─────────────────────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════╗"
echo "║    JMeter Performance Test Runner    ║"
echo "╚══════════════════════════════════════╝"
echo ""
echo "  Test Type   : ${TEST_TYPE^^} TEST"
echo "  Environment : ${ENVIRONMENT}"
echo "  Target      : ${PROTOCOL}://${TARGET_HOST}:${TARGET_PORT}${BASE_PATH}"
echo "  Users       : ${USERS}"
echo "  Duration    : ${DURATION}s"
echo "  Results Dir : ${RESULTS_DIR}"
echo ""

# ── Run JMeter ────────────────────────────────────────────────────────────────
echo "▶  Starting ${TEST_TYPE} test..."
echo ""

"${JMETER_HOME}/bin/jmeter" \
  -n \
  -t "${TEST_PLAN}" \
  -l "${RESULTS_FILE}" \
  -j "${LOG_FILE}" \
  -Jhost="${TARGET_HOST}" \
  -Jport="${TARGET_PORT}" \
  -Jprotocol="${PROTOCOL}" \
  -Jbase_path="${BASE_PATH}" \
  -Jusers="${USERS}" \
  -Jduration="${DURATION}" \
  -e \
  -o "${RESULTS_DIR}/html-report"

EXIT_CODE=$?

# ── Parse results & check thresholds ─────────────────────────────────────────
echo ""
echo "▶  Parsing results and checking thresholds..."
python3 scripts/parse_results.py \
  --results "${RESULTS_FILE}" \
  --thresholds config/thresholds.properties \
  --output "${RESULTS_DIR}/summary.txt"

PARSE_EXIT=$?

# ── Print summary ─────────────────────────────────────────────────────────────
cat "${RESULTS_DIR}/summary.txt"

# ── Generate HTML report ──────────────────────────────────────────────────────
if [[ "$GENERATE_REPORT" == true ]]; then
  echo ""
  echo "▶  Generating HTML report..."
  bash scripts/generate_report.sh "${RESULTS_FILE}" "${RESULTS_DIR}/html-report"
  echo "✅ Report generated: ${RESULTS_DIR}/html-report/index.html"
fi

# ── Final exit ────────────────────────────────────────────────────────────────
echo ""
if [[ $PARSE_EXIT -eq 0 ]]; then
  echo "✅ TEST PASSED — All thresholds met"
else
  echo "❌ TEST FAILED — One or more thresholds breached (see summary above)"
fi
echo ""

exit $PARSE_EXIT
