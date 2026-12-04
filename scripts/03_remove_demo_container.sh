#!/usr/bin/env bash
set -euo pipefail
printf 'This will remove only the Lab 01 Docker container and Compose network.\n'
printf 'It does not delete the ECS, Docker installation, Ansible or the source files.\n'
read -r -p "Type REMOVE to continue: " answer
if [[ "$answer" != REMOVE ]]; then
  echo "Cancelled."
  exit 0
fi
sudo docker compose -f /opt/kics-cloudops/compose.yaml down
printf 'Removed. Run ansible-playbook playbooks/02_deploy.yml to recreate it.\n'
