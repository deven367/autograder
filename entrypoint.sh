#!/bin/bash
set -e

: "${ORG?Need to set ORG (GitHub organization name)}"
: "${RUNNER_NAME?Need to set RUNNER_NAME}"
: "${GITHUB_PAT?Need to set GITHUB_PAT}"
: "${GHE_HOST?Need to set GHE_HOST (e.g. github.iu.edu)}"

cd /home/runner

# Fetch fresh registration token from GHE
RUNNER_TOKEN=$(curl -L \
  -X POST \
  -H "Accept: application/vnd.github+json" \
  -H "Authorization: Bearer $GITHUB_PAT" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  https://$GHE_HOST/api/v3/orgs/$ORG/actions/runners/registration-token \
  | jq -r .token)

echo "Configuring runner ${RUNNER_NAME} for org ${ORG} on ${GHE_HOST}"

./config.sh --url "https://${GHE_HOST}/${ORG}" \
  --token "$RUNNER_TOKEN" \
  --labels "gizmo" \
  --work "_work" \
  --unattended \
  --replace

cleanup() {
    echo "Removing runner ${RUNNER_NAME}..."
    ./config.sh remove --unattended --token "$RUNNER_TOKEN"
}
trap cleanup EXIT

exec ./run.sh
