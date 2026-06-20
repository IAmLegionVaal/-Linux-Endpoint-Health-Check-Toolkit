# Linux Endpoint Health Check Toolkit

A read-only Bash toolkit for collecting Linux endpoint health evidence in a structured, ticket-ready format.

## Purpose

This project helps L1/L2 support engineers quickly assess a Linux workstation or server without making configuration changes. It gathers operating-system, performance, storage, service, update, and security context into timestamped reports that can be attached to support tickets or escalation notes.

## Features

- Distribution, kernel, hostname, uptime, and virtualization context
- CPU load and top CPU-consuming processes
- Memory and swap utilisation
- Filesystem capacity and inode utilisation
- Failed `systemd` services
- Recent critical journal events
- Listening TCP/UDP sockets
- Pending package updates where supported
- Root filesystem health threshold checks
- Plain-text and JSON output
- Automatic timestamped report directory

## Supported platforms

- Ubuntu and Debian
- RHEL, Rocky Linux, AlmaLinux, CentOS Stream, and Fedora
- Other `systemd`-based distributions with standard GNU utilities

## Usage

```bash
chmod +x src/linux_endpoint_health_check.sh
sudo ./src/linux_endpoint_health_check.sh
```

Optional output directory:

```bash
sudo ./src/linux_endpoint_health_check.sh --output /tmp/linux-health-report
```

## Output

The script creates a timestamped folder containing `health-report.txt`, `health-report.json`, and `command-errors.log`.

## Safety

This toolkit is diagnostic-only. It does not restart services, install packages, change firewall rules, modify accounts, or alter system configuration.

## Validation checklist

- Run on at least one Debian-based distribution
- Run on at least one RHEL-compatible distribution
- Confirm non-root execution shows a clear warning
- Confirm JSON output parses successfully
- Test a low-disk-space scenario in a lab VM
- Review the report for sensitive information before sharing externally

## Professional value

Demonstrates practical Linux support capability, structured evidence collection, safe scripting, cross-distribution awareness, and escalation-ready reporting.

## Author

Dewald Pretorius — L2 IT Support Engineer
