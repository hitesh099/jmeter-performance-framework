# 🚀 JMeter Performance Testing Framework

> A production-grade, reusable performance testing framework with CI/CD integration, automated HTML reporting, and modular test design — built for microservices and REST API testing at scale.

![JMeter](https://img.shields.io/badge/Apache%20JMeter-D22128?style=flat&logo=apache&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-D24939?style=flat&logo=jenkins&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white)
![GitLab CI](https://img.shields.io/badge/GitLab%20CI-FC6D26?style=flat&logo=gitlab&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white)

---

## 📌 Overview

This framework was designed to solve a real-world challenge: running **consistent, scalable, and CI/CD-integrated performance tests** across microservices without manual intervention. It supports:

- **Load, Stress, Spike, Soak & Endurance** test types out of the box
- **CSV-driven data injection** for realistic multi-user simulation
- **Automated HTML report generation** after every run
- **Jenkins & GitLab CI pipeline integration** — trigger tests on every commit or scheduled run
- **Parameterized environments** — switch between dev, staging, and prod with one config change
- Simulates **10,000+ concurrent users** on distributed JMeter setups

---

## 🗂️ Project Structure

```
jmeter-performance-framework/
├── test-plans/
│   ├── load_test.jmx              # Standard load test plan
│   ├── stress_test.jmx            # Stress test — find the breaking point
│   ├── spike_test.jmx             # Sudden traffic burst simulation
│   └── soak_test.jmx              # Long-duration endurance test
├── config/
│   ├── environments.properties    # Dev / Staging / Prod config
│   └── thresholds.properties      # Pass/fail performance thresholds
├── data/
│   ├── users.csv                  # Test user credentials
│   ├── endpoints.csv              # Dynamic API endpoint list
│   └── payloads/                  # JSON request body templates
├── scripts/
│   ├── run_test.sh                # Main test runner script
│   ├── generate_report.sh         # HTML report generation
│   └── parse_results.py           # Results parsing & threshold checks
├── reports/                       # Auto-generated HTML reports (git-ignored)
├── ci/
│   ├── Jenkinsfile                # Jenkins pipeline definition
│   └── .gitlab-ci.yml             # GitLab CI pipeline definition
├── docs/
│   ├── SETUP.md                   # Installation & setup guide
│   ├── TEST_TYPES.md              # When to use which test type
│   └── REPORTING.md               # Understanding your results
├── docker-compose.yml             # Run JMeter in Docker (no local install needed)
└── README.md
```

---

## ⚡ Quick Start

### Prerequisites
- Java 8+ installed
- Apache JMeter 5.6+ ([Download](https://jmeter.apache.org/download_jmeter.cgi))
- Python 3.8+ (for result parsing)

### 1. Clone the repo
```bash
git clone https://github.com/YOUR_USERNAME/jmeter-performance-framework.git
cd jmeter-performance-framework
```

### 2. Configure your environment
```bash
# Edit the environment config
nano config/environments.properties

# Set your target host, port, and base path
TARGET_HOST=api.yourapp.com
TARGET_PORT=443
BASE_PATH=/api/v1
PROTOCOL=https
```

### 3. Run a load test
```bash
# Basic load test
bash scripts/run_test.sh --test load --env staging --users 500 --duration 300

# Stress test (ramp up to find breaking point)
bash scripts/run_test.sh --test stress --env staging --users 2000 --duration 600

# Full test with report generation
bash scripts/run_test.sh --test load --env staging --users 1000 --duration 300 --report
```

### 4. View the report
```
reports/
└── load_test_2024-01-15_14-30/
    └── index.html   ← Open this in your browser
```

---

## 🔧 Configuration

### environments.properties
```properties
# Staging Environment
staging.host=staging-api.yourapp.com
staging.port=443
staging.protocol=https
staging.base_path=/api/v1

# Production Environment
prod.host=api.yourapp.com
prod.port=443
prod.protocol=https
prod.base_path=/api/v1
```

### thresholds.properties
```properties
# Test will FAIL if these thresholds are breached
max_response_time_ms=2000
max_error_rate_percent=1.0
min_throughput_rps=100
p90_response_time_ms=1500
p95_response_time_ms=1800
p99_response_time_ms=2500
```

---

## 🧪 Test Types

| Test Type | Use Case | Default Users | Default Duration |
|-----------|----------|---------------|-----------------|
| **Load**    | Validate normal traffic behavior | 500 | 5 min |
| **Stress**  | Find system breaking point | Ramp to 5000 | 10 min |
| **Spike**   | Simulate sudden traffic burst | 100 → 3000 → 100 | 3 min |
| **Soak**    | Detect memory leaks & degradation | 300 | 60 min |

---

## 🔗 CI/CD Integration

### Jenkins Pipeline
The `Jenkinsfile` triggers automatically on:
- Every push to `main` or `release/*` branches
- Scheduled nightly runs (2 AM)
- Manual trigger with custom parameters

```groovy
// Key pipeline stages:
// 1. Checkout → 2. Configure Environment → 3. Run Performance Test
// 4. Parse Results → 5. Generate HTML Report → 6. Publish Report
// 7. Fail build if thresholds breached → 8. Notify team
```

### GitLab CI
The `.gitlab-ci.yml` integrates as a `performance` stage in your existing pipeline:

```yaml
stages:
  - build
  - test
  - performance   # ← This framework plugs in here
  - deploy
```

---

## 📊 Sample Results

Below is an example output from a load test run (500 users, 5 minutes):

```
=======================================
  PERFORMANCE TEST RESULTS SUMMARY
=======================================
Test Type    : Load Test
Environment  : Staging
Users        : 500
Duration     : 300s
Timestamp    : 2024-01-15 14:30:00
---------------------------------------
Total Requests     : 45,230
Passed             : 44,987  (99.45%)
Failed             : 243     (0.55%)  ✅ PASS (threshold: <1%)
---------------------------------------
Response Times:
  Average          : 342 ms
  Median (P50)     : 298 ms
  P90              : 780 ms  ✅ PASS (threshold: <1500ms)
  P95              : 1,102 ms ✅ PASS (threshold: <1800ms)
  P99              : 1,876 ms ✅ PASS (threshold: <2500ms)
  Max              : 3,201 ms
---------------------------------------
Throughput         : 150.7 req/sec ✅ PASS (threshold: >100)
---------------------------------------
OVERALL RESULT: ✅ PASSED
=======================================
```

---

## 🐳 Docker Support

No JMeter installation needed — run everything in Docker:

```bash
# Run a load test using Docker
docker-compose run jmeter \
  --test load \
  --env staging \
  --users 500 \
  --duration 300 \
  --report
```

---

## 📁 Data-Driven Testing

Feed realistic test data via CSV files:

```csv
# data/users.csv
username,password,user_type
testuser1@example.com,Pass@123,premium
testuser2@example.com,Pass@456,standard
testuser3@example.com,Pass@789,admin
```

JMeter reads these files and distributes users across virtual threads — each virtual user gets unique credentials, simulating real-world behavior.

---

## 📖 Documentation

- [Setup Guide](docs/SETUP.md) — Full installation walkthrough
- [Test Types Explained](docs/TEST_TYPES.md) — When to use load vs stress vs spike vs soak
- [Understanding Reports](docs/REPORTING.md) — How to read JMeter HTML reports

---

## 🏆 Key Achievements Using This Framework

- Simulated **10,000+ concurrent users** for enterprise microservices on OpenShift & AWS
- Identified bottlenecks that led to **40% improvement in response times**
- Reduced MTTR by **30%** through CI/CD-integrated early detection
- Integrated into pipelines serving **10+ production applications**

---

## 👤 Author

**Hitesh Patil** — Performance Engineer  
📧 hiteshdpatil1@gmail.com  
🔗 [LinkedIn](https://www.linkedin.com/in/hiteshpatil2555)  
☁️ AWS Solutions Architect Associate | Dynatrace Certified

---

## 📄 License

MIT License — free to use, fork, and adapt.
