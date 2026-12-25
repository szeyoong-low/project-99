#!/usr/bin/env bash
set -euo pipefail

# Usage: the whole command to be executed must be wrapped in quotes

readonly PRODUCTION_RESOURCE_GROUP_NAME="rg-doc-status-production"
readonly VM_NAME="vm-doc-status-production"

az vm run-command invoke -g "$PRODUCTION_RESOURCE_GROUP_NAME" \
    -n "$VM_NAME" --command-id RunShellScript --scripts "$@" |
    jq -r '.value[0].message | ltrimstr("Enable succeeded: \n")'
