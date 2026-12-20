# ADR 0004: Backup bucket design (KMS, versioning, Object Lock in GOVERNANCE mode)

Status: accepted

## Context
Backups must survive both the disposable lab stack and mistakes or attacks that delete data.
They live in the persistent layer and are never destroyed by `make down`.

## Decision
- Versioned S3 bucket, SSE-KMS with a customer-managed key (rotation on), public access blocked,
  TLS-only policy.
- Object Lock with a default retention of 7 days in GOVERNANCE mode. Object Lock can only be
  enabled at bucket creation, so it is set from day one.
- Lifecycle: old versions removed after 30 days, delete markers cleaned up.
- `prevent_destroy` on the bucket.

## Why GOVERNANCE and not COMPLIANCE
COMPLIANCE mode cannot be shortened or removed by anyone, including the root user, until the
retention ends. That is right for regulated production data and wrong for a lab where a mistake
must be fixable. GOVERNANCE blocks normal deletion but allows a privileged bypass.

## Consequences
- Deleting backups needs an explicit bypass, which protects against accidental or scripted deletion.
- Restic prune creates delete markers; old versions disappear after the lifecycle period.
- Checkov findings for access logging, cross-region replication and event notifications are
  skipped with reasons in the code. A cross-region copy is a stretch goal for the DR drill.
- Cost: one KMS key (about 1 USD per month) plus small S3 storage.

## KMS key policy and Checkov
The key policy grants the account root principal `kms:*` on `*`. In a key policy, the resource
`*` means the key itself, and this statement is the AWS default. It lets IAM policies control
who can use the key. Checkov applies generic IAM rules to it (CKV_AWS_111, 356, 109), which are
false positives here and are skipped in the code with reasons. Instance roles that need the key
will receive narrowly scoped kms permissions in their own IAM policies.
