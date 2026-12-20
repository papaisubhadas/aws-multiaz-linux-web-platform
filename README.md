# Multi-AZ Linux Web Platform on AWS (lab project)

Terraform, Packer and Ansible lab that builds a Multi-AZ Linux web platform
(Nginx + PHP-FPM + MariaDB behind an ALB), breaks it on purpose, and measures recovery.
The environment is rebuilt from code at the start of every session and destroyed at the end.

## Limitations (read first)
- This is a personal lab, not a production system. It has no real users.
- It runs for a few hours at a time, in one region, across two availability zones.
- MariaDB replication is asynchronous, so a failure can lose the most recent writes.
- Database failover is a tested script, not automatic.

## Status
Only items marked **Verified** have evidence in `evidence/`.

| Area | Status |
|---|---|
| Bootstrap stack (state bucket, budget, OIDC role) | Planned |
| Persistent stack (backup bucket, DNS, certificate) | Planned |
| Golden image (Packer + Ansible hardening) | Planned |
| Web tier (ALB, ASG, Nginx, PHP-FPM) | Planned |
| Database (primary and replica) | Planned |
| Observability and SLOs | Planned |
| Backup, point-in-time recovery, restore tests | Planned |
| Game days (AZ loss and others) | Planned |

## Quick start
```bash
# one-time
cp terraform/00-bootstrap/terraform.tfvars.example terraform/00-bootstrap/terraform.tfvars
make bootstrap

# every session (once the lab stack exists)
make up
make evidence
make down          # destroys, then runs verify-clean
```

## Repository layout
See `docs/adr/` for design decisions and `evidence/` for dated proof of each claim.
