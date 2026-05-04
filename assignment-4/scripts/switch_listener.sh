#!/bin/bash
# Usage: switch_listener.sh <listener-arn> <target-group-arn>
# Switches ALB listener to point to specified target group
# Used for Blue-Green deployment traffic switching

set -euo pipefail

LISTENER_ARN="${1}"
TG_ARN="${2}"

if [[ -z "$LISTENER_ARN" || -z "$TG_ARN" ]]; then
    echo "Usage: $0 <listener-arn> <target-group-arn>"
    exit 1
fi

echo "Switching listener $LISTENER_ARN to target group $TG_ARN"

aws elbv2 modify-listener \
  --listener-arn "$LISTENER_ARN" \
  --default-actions "Type=forward,TargetGroupArn=${TG_ARN}" \
  --output json | jq '.Listeners[0].DefaultActions'

echo "✓ Listener switched successfully"
