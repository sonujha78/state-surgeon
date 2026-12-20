#!/usr/bin/env bash
# Incident 3: a "harmless" module rename in prod that Terraform reads as destroy + create.
set -euo pipefail
cd "$(dirname "$0")/../envs/prod"
sed -i 's/module "storage"/module "data_store"/' main.tf
sed -i 's/module\.storage\./module.data_store./' outputs.tf
echo "Renamed module.storage -> module.data_store in envs/prod"
