#!/usr/bin/env bash
set -euo pipefail

if [[ ! -r /etc/os-release ]]; then
  echo "ERROR: Cannot identify operating system." >&2
  exit 1
fi
# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != ubuntu || "${VERSION_ID:-}" != 24.04 ]]; then
  echo "ERROR: This exercise was prepared for Ubuntu 24.04 LTS." >&2
  exit 1
fi

if ! command -v sudo >/dev/null 2>&1; then
  echo "ERROR: sudo is required. Log in with the standard Huawei ECS sudo-enabled account." >&2
  exit 1
fi

sudo -v
printf '\n[1/3] Updating Ubuntu package metadata...\n'
sudo apt-get update
printf '\n[2/3] Enabling Ubuntu universe repository...\n'
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y software-properties-common ca-certificates curl unzip python3 python3-apt
sudo add-apt-repository -y universe
printf '\n[3/3] Installing Ansible...\n'
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y ansible

printf '\nAnsible installed successfully:\n'
ansible --version | head -n 2
