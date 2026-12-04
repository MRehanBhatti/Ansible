# HCCDP Huawei Cloud | Lab 01: Ansible + One ECS + Docker

**Audience:** KICS Huawei HCCDP Solution Architect students  
**Operating system:** Fresh Ubuntu Server **24.04 LTS** Huawei ECS  
**Duration:** ~150–180 minutes, depending on lab network and Docker Hub  
**Architecture:** One ECS = both Ansible controller and managed node (local connection)  
**Outcome:** Students configure the ECS declaratively and deploy a working web portal.

> Important scope correction: this lab does **not** create/provision an ECS resource via the Huawei API. The ECS already exists. It uses Ansible to configure its OS and deploy the Docker application. Huawei ECS provisioning using KooCLI or cloud APIs belongs in the next lab.

## 0. Prerequisites (instructor checks before class)

- Huawei Cloud ECS with Ubuntu **24.04 LTS**, at least **2 vCPU, 2 GB RAM** (recommended), and 10 GB available disk for lab package/image installation.
- Administrator SSH access via a sudo-enabled login (commonly `ubuntu`, but check your image).
- Public connectivity from the ECS to Ubuntu apt repositories and Docker Hub on **TCP 443**; DNS working. An Elastic IP or suitable outbound NAT can provide this.
- Huawei Security Group inbound **TCP 22** from instructor/student public IP `/32`; inbound **TCP 8080** from the viewing client IP `/32`. The ECS must have an EIP for direct public browser access.
- A PC with SSH or the Huawei Cloud remote console. Windows 11 PowerShell can use `ssh` and `scp`.
- Do not expose TCP 2375/2376 (Docker API). Do not run this exercise on an ECS hosting valuable applications.

Huawei security groups filter inbound connections; Docker's published ports may bypass UFW firewall rules, so **restrict port 8080 at the Huawei security group**, rather than relying on UFW alone.

## Architecture

```text
Student Windows PC / Huawei Cloud console
          |
       SSH :22
          v
+---------------------------------------------+
| Huawei ECS: Ubuntu 24.04 (single server)     |
|                                             |
|  Ansible controller                          |
|       |  inventory: localhost, local          |
|       v                                     |
|  Ansible managed node (same ECS)             |
|       |                                     |
|  apt + systemd + template + command + uri   |
|       v                                     |
|  Docker Engine + Docker Compose v2           |
|       |                                     |
|  nginx:stable-alpine container               |
|       |  mount: /opt/kics-cloudops/site       |
|       v                                     |
|  HTTP :8080, /health, /info.json             |
+---------------------------------------------+
          ^
          | HTTP :8080, allowed SG rule
          |
      Student browser via ECS Elastic IP
```

## STEP 1. Prepare and connect to the ECS (10–15 min)

1. Create/use **one** Ubuntu 24.04 ECS in the Huawei Cloud console.
2. Attach an EIP if students need public browser access.
3. In its **security group inbound rules**, permit **SSH TCP 22** only from your public IP `/32`. Also permit **TCP 8080** from your PC's public IP `/32` (or instructor-authorized classroom range).
4. Use Huawei Cloud remote login or SSH from Windows PowerShell:

   ```powershell
   ssh -i C:\path\to\your-key.pem ubuntu@ECS_PUBLIC_IP
   ```

   Replace the key path, username and IP with the ones actually assigned to your ECS. If your console provides password login instead of a key, follow its supported authentication method.

5. On ECS, check OS and network:

   ```bash
   cat /etc/os-release
   uname -m
   ip -brief address
   sudo -v
   getent hosts registry-1.docker.io
   ```

   Expected: `VERSION_ID="24.04"`, `x86_64` or `aarch64`, sudo works, and DNS returns an address. If apt is locked shortly after boot, allow cloud-init to finish: `sudo cloud-init status --wait` (if cloud-init is installed).

## STEP 2. Transfer and extract the project ZIP (5–10 min)

On the **student's Windows PC**, download the provided ZIP. Open PowerShell in the ZIP's download directory and run (substitute ECS account, address and private key path):

```powershell
scp -i C:\path\to\your-key.pem .\KICS_HCCDP_Ansible_Lab01.zip ubuntu@ECS_PUBLIC_IP:~/
```

Or upload the ZIP using an SFTP client. On the **Ubuntu ECS**:

```bash
sudo apt-get update
sudo apt-get install -y unzip
cd ~
unzip -o KICS_HCCDP_Ansible_Lab01.zip
cd KICS_HCCDP_Ansible_Lab01
ls -la
```

If the downloaded ZIP already resides on the ECS, skip the transfer. The archive contains a single top-level project directory.

## STEP 3. Install Ansible from scratch (10–20 min)

Execute **on the ECS**, from inside `~/KICS_HCCDP_Ansible_Lab01`:

```bash
bash scripts/00_install_ansible.sh
ansible --version
ansible-playbook --version
```

The bootstrap enables Ubuntu `universe` and installs Ansible using Ubuntu's repository packages. The Ansible playbook will install Docker later — **do not manually install Docker before Step 6**.

**Learn:** Ansible controller, YAML, inventory, modules, local connection.

## STEP 4. Explore the inventory and configuration (5–10 min)

```bash
pwd
cat ansible.cfg
cat inventory/hosts.ini
cat inventory/group_vars/all.yml
ansible-inventory --list --yaml
```

The inventory contains:

```ini
[ecs]
localhost ansible_connection=local ansible_python_interpreter=/usr/bin/python3
```

**Why local?** This is intentionally a *one-ECS* exercise. Students need no SSH key pair from the ECS back into itself. Production Ansible commonly runs from an independent controller and manages hosts over SSH; that architecture is planned for Lab 02.

## STEP 5. Run the first Ansible commands (10 min)

```bash
ansible ecs -m ansible.builtin.ping
ansible ecs -m ansible.builtin.command -a 'hostname'
ansible-playbook playbooks/01_connectivity.yml
ansible-playbook playbooks/02_deploy.yml --syntax-check
ansible-playbook playbooks/02_deploy.yml --list-tasks
```

**Expected:** successful `ping: pong`, ECS hostname, Ubuntu facts, no syntax errors. Ansible's `ping` module is an execution test, **not an ICMP ping**.

## STEP 6. Deploy Docker and the web app with Ansible (20–35 min)

From the project root:

```bash
ansible-playbook playbooks/02_deploy.yml
```

If the account uses password-protected sudo and Ansible complains about a sudo password, use:

```bash
ansible-playbook playbooks/02_deploy.yml --ask-become-pass
```

Watch each task. The playbook will:

1. Assert Ubuntu 24.04 + validate port and student settings.
2. Install `docker.io` and `docker-compose-v2` from Ubuntu packages.
3. Start Docker and enable its systemd service at boot.
4. Create `/opt/kics-cloudops/site/`.
5. Render `index.html`, `info.json`, and the Compose YAML using Ansible templates.
6. Copy the `health` endpoint.
7. Validate Compose YAML, deploy container, and query HTTP health.

The **first run** normally reports several `changed` tasks and `failed=0`. Downloading Nginx requires connectivity to Docker Hub. Do not interrupt image downloads unnecessarily.

## STEP 7. Confirm the application is running (10 min)

```bash
bash scripts/01_verify.sh
```

Alternatively inspect manually:

```bash
sudo docker ps
sudo docker compose -f /opt/kics-cloudops/compose.yaml ps
sudo docker logs --tail 30 kics-cloudops-portal
curl -i http://127.0.0.1:8080/
curl -i http://127.0.0.1:8080/health
curl -s http://127.0.0.1:8080/info.json | python3 -m json.tool
```

Expected `/health`: **HTTP 200** with body `ok`. The verifier checks Docker's own container health status and the app metadata.

Open in your PC browser:

```text
http://ECS_PUBLIC_IP:8080
```

**If local curl works but the public browser fails:** review ECS EIP, Huawei Security Group inbound TCP 8080, client public IP restriction, and any host firewall. Do not loosen SSH to `0.0.0.0/0` as a troubleshooting shortcut.

## STEP 8. Prove Ansible is idempotent (10 min)

Rerun **without editing any files**:

```bash
ansible-playbook playbooks/02_deploy.yml
```

**Expected:** `failed=0`, and normally `changed=0` after an already-successful deployment. `ok` tasks are fine. A package update or other environmental drift can make a task change legitimately; explain that rather than force a fake `changed=0`.

The Compose CLI deployment task uses built-in Ansible `command` because it avoids requiring students to download an additional Ansible Galaxy collection in this introductory lab. Its `changed_when` detects the usual Compose lifecycle messages.

**Discussion:** What is the difference between `ok` and `changed`? Why is idempotence important for managing 100 ECS instances?

## STEP 9. Deploy an application configuration update (15 min)

On ECS:

```bash
nano inventory/group_vars/all.yml
```

Change only the relevant values, for example:

```yaml
student_name: "Ali Ahmed"
student_id: "HCCDP-025"
app_version: "v1.1.0"
app_message: "Ansible updated my deployment without manual editing on the web server."
```

Preserve the rest of the YAML (particularly `app_port`, `app_dir`, and `nginx_image`). Save, then run:

```bash
ansible-playbook playbooks/02_deploy.yml
curl -s http://127.0.0.1:8080/info.json | python3 -m json.tool
```

Refresh the browser (Ctrl+F5). Confirm the version, student name, and welcome message changed. **This updates the app's configuration/display version, not the Nginx image version.**

## STEP 10. Simulate failure and recover using Ansible (15–20 min)

Do **not** stop the ECS or remove the Docker package. Stop only the demonstration container:

```bash
bash scripts/02_stop_app_for_recovery.sh
sudo docker ps -a --filter name=kics-cloudops-portal
```

The browser should now fail until repaired. Recover with the same playbook:

```bash
ansible-playbook playbooks/02_deploy.yml
bash scripts/01_verify.sh
```

**Explain:** `docker compose up -d` restores the stopped service *when the playbook runs*. Ansible is **not** continuously self-healing without an external trigger or controller.

### Optional challenge: configuration drift

Delete only the generated web page, **not** the Ansible template:

```bash
sudo rm /opt/kics-cloudops/site/index.html
ansible-playbook playbooks/02_deploy.yml
```

The `template` task should recreate it. Refresh the browser.

## STEP 11. Submission evidence and grading (10 min)

Every student submits **five screenshots** and a short reflection:

| Evidence | Marks |
| --- | ---: |
| Ansible installation and `ansible --version` | 2 |
| Inventory + successful connectivity playbook | 3 |
| Initial Docker deployment play recap with `failed=0` | 5 |
| Browser portal + `/health` or verification output | 4 |
| Configuration update (`v1.1.0`) plus successful recovery | 4 |
| Explanation of local controller and idempotence | 2 |
| **TOTAL** | **20** |

**Challenge question:** Explain why a single-ECS `ansible_connection=local` lab cannot yet demonstrate SSH-based multi-server orchestration.

## Troubleshooting guide

| Symptom | Likely cause | Correct action |
| --- | --- | --- |
| `ansible: command not found` | bootstrap was not run or package install failed | Run `bash scripts/00_install_ansible.sh` and inspect apt errors |
| `Could not get lock ... apt` | cloud-init or unattended upgrade installing packages | Wait for package manager to finish; never delete apt lock files blindly |
| `No package matching docker-compose-v2` | Ubuntu `universe` not enabled / wrong OS | Run `sudo add-apt-repository -y universe && sudo apt-get update`; verify Ubuntu 24.04 |
| `Missing sudo password` | sudo requires password | Add `--ask-become-pass` to playbook command |
| `permission denied ... docker.sock` | invoked Docker without privileges | Use `sudo docker ...`; the playbook already uses `become: true` |
| `port is already allocated` | TCP 8080 already in use | Use `sudo ss -ltnp | grep ':8080'`; stop only the conflicting lab service or edit `app_port` and Huawei SG accordingly |
| `toomanyrequests`, TLS or timeout pulling Nginx | Docker Hub rate limit or connectivity | Check `sudo docker pull nginx:stable-alpine`, DNS/HTTPS, proxy, or retry after quota/network issues are resolved |
| `curl ... 127.0.0.1:8080` fails | container not started/health not ready | Inspect `sudo docker compose -f /opt/kics-cloudops/compose.yaml ps` and `sudo docker logs kics-cloudops-portal` |
| Browser times out but local curl works | EIP/SG/network path blocked | Verify correct EIP, TCP 8080 inbound rule and allowed source IP |
| `YAML parsing error` | bad spacing or missing quotation | Revert to the shipped `all.yml` layout; run `--syntax-check` |
| Second playbook says `changed` | package/configuration drift or Docker state change | Read the changed task and explain; inspect actual state |
| Health returns 200 but Docker shows `starting` | container health probe has not yet passed | Run `bash scripts/01_verify.sh`, which waits for Docker health |

## Cleanup and billing discipline

Stop/remove **only the exercise app**:

```bash
bash scripts/03_remove_demo_container.sh
```

Recreate it at any time:

```bash
ansible-playbook playbooks/02_deploy.yml
```

**Instructor responsibility:** stop/delete unused Huawei ECS/EIP/cloud resources in the console according to the lab policy to avoid continued charges. Deleting the local application will **not** terminate the billed ECS.

## Teacher discussion after lab

- Why use inventory when there is only one host?
- What is a playbook? What is a module? What is a task?
- Why avoid an SSH key on this local one-ECS configuration?
- Why is Ansible better than a copy/paste shell script for desired state?
- Does `restart: unless-stopped` equal high availability? (No.)
- What would change if the controller ran on an independent ECS and managed ten private ECS addresses?

## External documentation

- Ansible installation: https://docs.ansible.com/projects/ansible/latest/installation_guide/installation_distros.html
- Docker Compose reference: https://docs.docker.com/reference/cli/docker/compose/
- Huawei Cloud security group rules: https://support.huaweicloud.com/intl/en-us/usermanual-ecs/en-us_topic_0140323152.html
- Ubuntu 24.04 Compose package: https://packages.ubuntu.com/noble/docker-compose-v2
