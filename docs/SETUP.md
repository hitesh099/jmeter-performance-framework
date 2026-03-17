# Setup Guide

## Prerequisites

| Tool | Version | Install |
|------|---------|---------|
| Java | 8+ | [java.com](https://www.java.com/download/) |
| Apache JMeter | 5.6+ | [jmeter.apache.org](https://jmeter.apache.org/download_jmeter.cgi) |
| Python | 3.8+ | [python.org](https://www.python.org/downloads/) |
| Git | Any | [git-scm.com](https://git-scm.com/) |

---

## Step 1 — Install JMeter

### macOS
```bash
brew install jmeter
```

### Linux (Ubuntu/Debian)
```bash
wget https://downloads.apache.org//jmeter/binaries/apache-jmeter-5.6.3.tgz
tar -xzf apache-jmeter-5.6.3.tgz -C /opt/
export JMETER_HOME=/opt/apache-jmeter-5.6.3
export PATH=$PATH:$JMETER_HOME/bin
```

### Windows
Download the `.zip` from [jmeter.apache.org](https://jmeter.apache.org/download_jmeter.cgi), extract to `C:\jmeter`, and add `C:\jmeter\bin` to your PATH.

---

## Step 2 — Clone & Configure

```bash
git clone https://github.com/YOUR_USERNAME/jmeter-performance-framework.git
cd jmeter-performance-framework

# Edit environment config
nano config/environments.properties
# Set your staging.host, staging.port, etc.
```

---

## Step 3 — Run Your First Test

```bash
bash scripts/run_test.sh --test load --env staging --users 100 --duration 60 --report
```

Open `reports/load_test_<timestamp>/html-report/index.html` in your browser to see the results.

---

## Step 4 — CI/CD Setup

### Jenkins
1. Create a new Pipeline job in Jenkins
2. Set "Pipeline script from SCM" → point to your repo
3. Set "Script Path" to `ci/Jenkinsfile`
4. Done — triggers on every push to `main`

### GitLab CI
1. Copy `ci/.gitlab-ci.yml` to the root of your project as `.gitlab-ci.yml`
2. Push to GitLab — the `performance` stage activates automatically
