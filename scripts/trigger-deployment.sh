#!/usr/bin/env bash
set -euo pipefail

# Deploys a commit to the production VM through a managed Run Command, and
# fails if the script on the VM fails. For manual deploys and GitHub Actions.
#
# Usage: ./scripts/trigger-deployment.sh <commit SHA> [deploy ID]
# Get the branch head with `git rev-parse HEAD`
# Pre: run from the project root, logged in to Azure, with the commit pushed

readonly RUN_COMMAND=(
    --resource-group rg-doc-status-production
    --vm-name vm-doc-status-production
    --name deploy
)

commit_sha="${1:?usage: trigger-deployment.sh <commit SHA> [deploy ID]}"
# Only there to be different every time: Azure skips a command that hasn't
# changed, so retrying the same commit with the same ID would do nothing.
deploy_id="${2:-$(date +%s%N)}"

az vm run-command create "${RUN_COMMAND[@]}" \
    --script "$(cat scripts/apply-changes-to-vm.sh)" \
    --parameters COMMIT_SHA="$commit_sha" DEPLOY_ID="$deploy_id" \
    --timeout-in-seconds 1800 --output none

result="$(az vm run-command show "${RUN_COMMAND[@]}" --instance-view \
    --query instanceView --output json)"
jq -r '.output, .error | values' <<< "$result"

if ! jq -e '.executionState == "Succeeded" and .exitCode == 0' \
        <<< "$result" > /dev/null; then
    echo "error: deploying $commit_sha failed" >&2
    jq '{executionState, exitCode, startTime, endTime}' <<< "$result" >&2
    exit 1
fi
echo "Deployed $commit_sha at $(date --iso-8601=seconds)"
