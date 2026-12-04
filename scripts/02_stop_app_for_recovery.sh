#!/usr/bin/env bash
set -euo pipefail
printf 'Stopping ONLY the KICS demonstration container (not Docker or the ECS)...\n'
sudo docker stop kics-cloudops-portal
printf '\nStopped. Now rerun:\n  ansible-playbook playbooks/02_deploy.yml\n'
