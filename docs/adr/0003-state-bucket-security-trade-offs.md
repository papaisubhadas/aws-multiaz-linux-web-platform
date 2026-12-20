# ADR 0003: State bucket security trade-offs in the lab

Status: accepted

## Context
Checkov flags four findings on the Terraform state bucket: access logging, cross-region
replication, KMS encryption by default, and event notifications.

## Decision
Skip these four checks for this bucket only, each with a reason in the code. The bucket still has
versioning, SSE-S3 encryption, a public-access block, a TLS-only policy and prevent_destroy.

## Consequences
- No access log trail for the state bucket. CloudTrail covers management events.
- A regional S3 outage or accidental deletion of the account's bucket would need the offline
  state backup and a re-import.
- In production I would use SSE-KMS, access logging to a central log account, cross-region
  replication and event alerts on state changes.
