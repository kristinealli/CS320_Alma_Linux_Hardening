# AlmaLinux 10 Security Hardening Project

## Requirements

- Ansible on the control machine. This project can be run from WSL.
- An AlmaLinux 10 host that Ansible can reach over SSH.
- A remote account with `sudo` access and a working SSH key.
- The `ansible.posix` collection.

Install the required collection with:

```bash
ansible-galaxy collection install -r requirements.yml
```

The required collection is listed in [requirements.yml](./requirements.yml).
Update [inventory.ini](./inventory.ini) with the address and SSH user for your
lab server. For example:

```ini
[linux_servers]
alma01 ansible_host=<server-ip>

[linux_servers:vars]
ansible_user=<admin-user>
ansible_ssh_private_key_file=~/.ssh/id_ed25519
```

## Settings to Review

Before running the playbook, check the lab-specific values in
[roles/security_hardening/defaults/main.yml](./roles/security_hardening/defaults/main.yml):

- `hardening_ssh_user`: the account used for SSH administration.
- `hardening_mgmt_network`: the network allowed to connect over SSH.
- `hardening_firewall_zone` and `hardening_firewall_interface`: the zone and
  network interface used by the server.
- `hardening_is_web_server`: set to true only when the host serves a website;
  HTTP and HTTPS are disabled by default.
- `hardening_required_services` and `hardening_required_ports`: additional
  application traffic that the server needs.
- `hardening_is_router`: when true, the role does not disable IP forwarding.
- `hardening_manage_mariadb`: set to true only when MariaDB is installed and
  should be restricted to localhost.

Use the correct management network and interface for your VM. An incorrect
value could block your SSH connection.

## Run the Playbook

Create a snapshot of the lab VM before you begin. Do not run this playbook on
a production server. Keep VM console access available, and confirm the
management network and SSH key settings before applying the firewall and SSH
changes. Before the first run, test a new key-based SSH session and verify
`sudo` works; keep your existing SSH session open until the new session is
confirmed.

From the project directory, check the playbook syntax and then run it with the
evidence script:

```bash
ansible-playbook --syntax-check site.yml
./run-hardening-with-evidence.sh
```

The script saves Ansible output to a new timestamped file in `evidence/` and
returns the playbook's exit status. You can also run the command directly:

```bash
mkdir -p evidence
ANSIBLE_LOG_PATH="$PWD/evidence/win_manage_$(date +%Y-%m-%d_%H-%M-%S).log" \
  ansible-playbook -i inventory.ini site.yml
```

If all validation checks pass, the role saves a report on the server at
`/var/log/security-hardening/validation.log`. This report is stable between
successful runs so it does not make an otherwise unchanged run report a
change.

Run the playbook a second time to check idempotence. Tasks that already match
the baseline should report `ok` rather than `changed`.

## Test Validation and Recovery

The validation checks can run on their own with `--tags validate`. For a
controlled lab test, temporarily change one runtime value, confirm that the
validation fails, and then run the full role to restore it. For example:

```bash
ansible -i inventory.ini linux_servers -b -m ansible.builtin.command \
  -a "sysctl -w kernel.dmesg_restrict=0"
./run-hardening-with-evidence.sh --tags validate
./run-hardening-with-evidence.sh
```

The validation-only run should identify the changed `sysctl` value. The final
full run should restore it and pass validation. Use a disposable VM snapshot,
and do not leave the test setting in place.

## Framework Alignment

| Hardening area | CIS Controls alignment | NIST CSF function | Implementation in this project |
|---|---|---|---|
| System updates | Secure Configuration and Vulnerability Management | Protect | Installs available security updates and enables automatic security-only updates. |
| SSH and account security | Account and Access Control Management | Protect | Disables root and password-based SSH access, checks the admin key, and applies account and login protections. |
| Firewalld configuration | Secure Configuration and Network Security | Protect | Allows approved services and ports, restricts SSH to the management network, and enables web traffic only for web servers. |
| File permissions | Data Protection and Secure Configuration | Protect | Sets required ownership and permissions on account and SSH files and restricts user home directories. |
| SELinux and kernel settings | Secure Configuration | Protect | Keeps SELinux enforcing with the targeted policy and applies the requested kernel and network settings. |
| Audit and system logs | Audit Log Management | Detect | Enables auditd, persistent journald storage, authentication and system logs, and log rotation. |
| Validation and recovery testing | Continuous Monitoring and Recovery Planning | Detect / Recover | Uses assertions to check the baseline and saves run evidence. Recovery should be tested separately on a VM snapshot with console access available. |