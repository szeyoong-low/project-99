#!/usr/bin/env bash
set -euo pipefail

# Deploys a commit to the production VM through a managed Run Command, and
# fails if the script on the VM fails. This is for manual deploys, not Actions.
#
# Usage: ./scripts/trigger-deployment.sh <commit SHA>
# Get the branch head with `git rev-parse HEAD`
# Pre: run from the project root, logged in to Azure, with the commit pushed

COMMIT_SHA="${1:?usage: trigger-deployment.sh <commit SHA>}"

RUN_COMMAND=(
    --resource-group rg-doc-status-production
    --vm-name vm-doc-status-production
    --name deploy
)

# DEPLOY_ID is only there to be different every time: Azure skips a command
# that hasn't changed, so retrying the same commit would do nothing.
az vm run-command create "${RUN_COMMAND[@]}" \
    --script "$(cat scripts/apply-changes-to-vm.sh)" \
    --parameters COMMIT_SHA="$COMMIT_SHA" DEPLOY_ID="$(date +%s%N)" \
    --timeout-in-seconds 1800 --output none

result="$(az vm run-command show "${RUN_COMMAND[@]}" --instance-view \
    --query instanceView --output json)"
jq -r '.output, .error | values' <<< "$result"

if ! jq -e '.executionState == "Succeeded" and .exitCode == 0' \
        <<< "$result" > /dev/null; then
    echo "error: deploying $COMMIT_SHA failed" >&2
    jq '{executionState, exitCode, startTime, endTime}' <<< "$result" >&2
    exit 1
fi
echo "Deployed $COMMIT_SHA at $(date +%s%N)"
