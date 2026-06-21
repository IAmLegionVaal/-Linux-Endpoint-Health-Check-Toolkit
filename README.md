# Linux Endpoint Health Check Toolkit

A Linux support toolkit for collecting endpoint health evidence and repairing selected systemd, service and journal problems.

## Diagnostic script

```bash
chmod +x src/linux_endpoint_health_check.sh
sudo ./src/linux_endpoint_health_check.sh
```

The diagnostic script reports operating-system, performance, storage, failed-service, update and security context in text and JSON formats.

## Repair script

Preview the standard maintenance workflow:

```bash
chmod +x src/linux_endpoint_repair.sh
sudo ./src/linux_endpoint_repair.sh --repair --dry-run
```

Reload systemd and clear failed state:

```bash
sudo ./src/linux_endpoint_repair.sh --repair
```

Restart one selected unit:

```bash
sudo ./src/linux_endpoint_repair.sh --service ssh.service
```

Vacuum archived journal data older than 30 days:

```bash
sudo ./src/linux_endpoint_repair.sh --vacuum-journal 30
```

## What the repair does

- Reloads systemd unit definitions.
- Clears stale failed-unit state.
- Can restart and verify one selected service.
- Can remove archived journal data older than a selected age.
- Writes repair logs and a post-repair health report.
- Supports confirmation prompts, dry-run and clear exit codes.

## Safety and limitations

The repair does not modify firewall policy, accounts or package versions. Service restart and journal retention actions are explicit and logged. Package repair and update installation are handled by the dedicated patch-compliance toolkit.

## Supported platforms

- Ubuntu and Debian
- RHEL, Rocky Linux, AlmaLinux, CentOS Stream and Fedora
- Other systemd-based distributions with standard GNU utilities

## Author

Dewald Pretorius — L2 IT Support Engineer
