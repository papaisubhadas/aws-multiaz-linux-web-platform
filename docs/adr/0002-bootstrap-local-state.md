# ADR 0002: The bootstrap stack uses local state

Status: accepted

## Context
Every other stack stores its state in an S3 bucket. That bucket must be created by something
that does not itself depend on the bucket.

## Decision
`terraform/00-bootstrap` uses local state, created once and kept off Git. The bucket has
`prevent_destroy`, versioning, encryption and a public-access block. Later stacks use the S3
backend with native locking (`use_lockfile`).

## Consequences
- The local bootstrap state file must be backed up by the author (it is small).
- If it is lost, the bucket can be re-imported with `terraform import`.
- Production would typically create this from a separate management account or pipeline.
