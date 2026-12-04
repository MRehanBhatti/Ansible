# Quick Start — Run on a FRESH Ubuntu 24.04 Huawei ECS

**Requires:** Downloaded `KICS_HCCDP_Ansible_Lab01.zip` uploaded to `~/` on ECS, sudo-enabled user, ECS internet access, inbound Huawei SG TCP 8080 from your PC, and preferably an EIP.

```bash
sudo apt-get update && sudo apt-get install -y unzip
cd ~
unzip -o KICS_HCCDP_Ansible_Lab01.zip
cd KICS_HCCDP_Ansible_Lab01
bash scripts/00_install_ansible.sh
ansible-playbook playbooks/01_connectivity.yml
ansible-playbook playbooks/02_deploy.yml
bash scripts/01_verify.sh
```

Then open `http://ECS_PUBLIC_IP:8080` on the student's PC.

**To edit personalized content:** `nano inventory/group_vars/all.yml`, change `student_name`, `student_id`, `app_version`, `app_message`, save and rerun `ansible-playbook playbooks/02_deploy.yml`.

**Idempotence test:** Rerun without edits, inspect `changed` count. **Recovery test:** `bash scripts/02_stop_app_for_recovery.sh` then rerun the playbook.

If Ansible requests a privilege escalation password, rerun the playbook with `--ask-become-pass`.

Read **README.md** for the complete instructor/student 11-step practical, security instructions, grading and troubleshooting.
