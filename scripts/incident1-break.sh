#!/usr/bin/env bash
# Incident 1: simulate an apply that dies while holding the state lock (dev).
set -uo pipefail
cd "$(dirname "$0")/../envs/dev"

# apply waits at the confirmation prompt while holding the lock
(sleep 600 | terraform apply -var instance_type=t3.small >/tmp/incident1.log 2>&1) &
sleep 25

# runner dies abruptly: no unlock, no cleanup
pkill -9 -f "terraform apply" || true
pkill -9 sleep || true
echo "Apply killed. The state lock is now stuck."
