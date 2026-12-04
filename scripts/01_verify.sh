#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"
PORT="$(python3 - <<'PYPORT'
from pathlib import Path
import yaml
p = yaml.safe_load(Path('inventory/group_vars/all.yml').read_text())
print(p['app_port'])
PYPORT
)"

printf '\n--- Ansible inventory ---\n'
ansible-inventory --list --yaml
printf '\n--- Docker versions ---\n'
sudo docker --version
sudo docker compose version
printf '\n--- Container state ---\n'
sudo docker compose -f /opt/kics-cloudops/compose.yaml ps
printf '\n--- HTTP verification ---\n'
curl -fsS "http://127.0.0.1:${PORT}/health" | grep -Fx 'ok'
curl -fsS "http://127.0.0.1:${PORT}/info.json" | python3 -m json.tool
printf '\n--- Docker health status ---\n'
status=""
for attempt in {1..20}; do
  status="$(sudo docker inspect --format '{{.State.Health.Status}}' kics-cloudops-portal)"
  [[ "$status" == healthy ]] && break
  sleep 2
done
if [[ "$status" != healthy ]]; then
  echo "ERROR: Docker health status is '$status' rather than healthy." >&2
  exit 1
fi
printf 'healthy\n\nPASS: Deployment is functioning locally on port %s.\n' "$PORT"
echo "For public access, attach EIP and permit TCP $PORT in Huawei Cloud security group."
