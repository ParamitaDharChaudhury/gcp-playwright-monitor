#!/usr/bin/env bash
set -euo pipefail

# Configuration variables
PROJECT_ID=$(gcloud config get-value project)
REGION="asia-south1" # Mumbai region
REPO_NAME="playwright-monitor-repo"
IMAGE_NAME="price-health-monitor"
JOB_NAME="books-price-monitor-job"
SA_NAME="scheduler-invoker-sa"
SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

echo "1. Enabling required Google Cloud APIs..."
gcloud services enable \
  https://googleapis.com \
  https://googleapis.com \
  https://googleapis.com \
  https://googleapis.com \
  https://googleapis.com

echo "2. Creating Artifact Registry Docker repository..."
gcloud artifacts repositories create "${REPO_NAME}" \
  --repository-format=docker \
  --location="${REGION}" \
  --description="Docker repository for Playwright health and price monitor" || true

echo "3. Building and pushing container image using Cloud Build..."
IMAGE_URI="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO_NAME}/${IMAGE_NAME}:v1"
gcloud builds submit --tag "${IMAGE_URI}" .

echo "4. Creating dedicated least-privilege Service Account (ACE Section 4)..."
gcloud iam service-accounts create "${SA_NAME}" \
  --display-name="Cloud Scheduler Cloud Run Invoker" || true

echo "5. Deploying Cloud Run Job..."
gcloud run jobs create "${JOB_NAME}" \
  --image="${IMAGE_URI}" \
  --region="${REGION}" \
  --memory="1Gi" \
  --cpu="1" \
  --max-retries=1 \
  --task-timeout="5m"

echo "6. Granting roles/run.invoker strictly on the specific job (Least Privilege)..."
gcloud run jobs add-iam-policy-binding "${JOB_NAME}" \
  --region="${REGION}" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/run.invoker"

echo "7. Scheduling daily automated execution via Cloud Scheduler (ACE Section 3)..."
SCHEDULER_URI="https://${REGION}-run.googleapis.com/apis/run.googleapis.com/v1/namespaces/${PROJECT_ID}/jobs/${JOB_NAME}:run"
gcloud scheduler jobs create http "daily-price-check" \
  --location="${REGION}" \
  --schedule="0 9 * * *" \
  --time-zone="Asia/Kolkata" \
  --uri="${SCHEDULER_URI}" \
  --http-method=POST \
  --oauth-service-account-email="${SA_EMAIL}"

echo "Deployment complete!"
