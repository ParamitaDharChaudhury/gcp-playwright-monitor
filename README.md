[![Playwright Monitor CI](https://github.com/ParamitaDharChaudhury/gcp-playwright-monitor/actions/workflows/ci.yml/badge.svg)](https://github.com/ParamitaDharChaudhury/gcp-playwright-monitor/actions/workflows/ci.yml)

# Automated Website Health & Price Monitor (Playwright + Google Cloud Run)

A serverless, event-driven synthetic monitoring pipeline built with **Python**, **Playwright**, **Docker**, **Google Cloud Run Jobs**, **Cloud Scheduler**, and **Cloud Logging**. 

## Architecture

```mermaid
flowchart LR
    CS[Cloud Scheduler\nDaily 09:00 IST] -->|OIDC Auth via\nLeast-Privilege SA| CR[Cloud Run Job\nPlaywright + Chromium]
    AR[Artifact Registry\nDocker Image] -.->|Pulls Image| CR
    CR -->|Headless Scrape| WEB[(Target Website\nbooks.toscrape.com)]
    CR -->|Structured JSON Logs| CL[Cloud Logging\nINFO / ERROR]
```

## Google Cloud Services & ACE Domains Covered
- **Artifact Registry & Cloud Build (Section 2):** Builds and stores the containerized Playwright Python environment without requiring local Docker installation.
- **Cloud Run Jobs (Section 2 & 3):** Executes the headless browser check on demand and scales to zero immediately after completion.
- **Cloud Scheduler (Section 3):** Triggers the Cloud Run Job daily at 09:00 AM IST.
- **Cloud Logging (Section 3):** Ingests structured JSON logs (`severity`, `status_code`, `item`, `price`) for alerting and auditing.
- **Cloud IAM (Section 4):** Uses a dedicated Service Account (`scheduler-invoker-sa`) bound strictly with `roles/run.invoker` on the target job (principle of least privilege).

## Project Structure
- `monitor.py` – Headless Chromium script that validates HTTP status and extracts target product title and price.
- `Dockerfile` – Uses Microsoft's official `playwright/python` base image (`v1.62.0-noble`).
- `deploy.sh` – End-to-end `gcloud` CLI automation script for API enablement, container build, IAM setup, and scheduling.
- `test_monitor.py`
- `.github/workflows/ci.yml`

## Local Testing
```bash
pip install playwright
playwright install chromium
python monitor.py
```

## Cloud Deployment (Cloud Shell)
```bash
chmod +x deploy.sh
./deploy.sh
```

## Troubleshooting & Lessons Learned
1. **Subdomain Verification (`toscrape.com` vs `books.toscrape.com`):**
 Initial runs targeted the root landing domain, causing a `30000ms` locator timeout waiting for `article.product_pod`. Updating `TARGET_URL` to the catalog subdomain resolved the timeout.
2. **Playwright Version Alignment:** Matched the Docker base image tag (`v1.62.0-noble`) to the local Python Playwright version to prevent browser binary mismatch errors.
3. **Structured JSON Logging for Cloud Operations:** Formatted stdout logs with a `severity` field (`INFO` / `ERROR`) so Cloud Logging automatically parses log levels for metric-based alerts.
4. **Memory Allocation for Headless Chromium:** Configured Cloud Run Job memory to `1Gi` (above the 512Mi default) to prevent Chromium out-of-memory crashes during page rendering.
