#!/bin/bash
# Usage: deploy_log.sh <bucket> <git_sha> <image_tag> <prev_color> <new_color> <result>
# Appends a JSON line to S3 deployment log
# result: success | smoke-failed | rolled-back

set -euo pipefail

BUCKET="${1}"
GIT_SHA="${2}"
IMAGE_TAG="${3}"
PREV="${4}"
NEW="${5}"
RESULT="${6}"

if [[ -z "$BUCKET" || -z "$GIT_SHA" || -z "$IMAGE_TAG" || -z "$PREV" || -z "$NEW" || -z "$RESULT" ]]; then
    echo "Usage: $0 <bucket> <git_sha> <image_tag> <prev_color> <new_color> <result>"
    exit 1
fi

TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)

# Create JSON object
LINE=$(jq -nc \
  --arg ts "$TS" \
  --arg sha "$GIT_SHA" \
  --arg tag "$IMAGE_TAG" \
  --arg prev "$PREV" \
  --arg new "$NEW" \
  --arg res "$RESULT" \
  '{timestamp:$ts, git_sha:$sha, image_tag:$tag, previous_color:$prev, new_color:$new, result:$res}')

# Generate S3 key with date prefix for easy browsing
KEY="deploy-log/$(date -u +%Y/%m/%d)/${TS}-${GIT_SHA}.json"

# Upload to S3
echo "$LINE" | aws s3 cp - "s3://${BUCKET}/${KEY}"

echo "✓ Logged: $LINE"
echo "  Location: s3://${BUCKET}/${KEY}"
