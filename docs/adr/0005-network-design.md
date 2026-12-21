# ADR 0005: Network design for the Multi-AZ lab

Status: accepted

## Decision
- One VPC (10.10.0.0/16) across two AZs in eu-central-1, three tiers per AZ: public (ALB, NAT),
  private (web and ops nodes) and data (databases).
- Instances have no public IPs. Access is through SSM Session Manager, so there is no inbound
  port 22 anywhere and a changing home IP does not matter.
- One NAT gateway for the whole lab by default (`single_nat_gateway = true`). Private route
  tables are per AZ, so one NAT per AZ can be switched on later.
- An S3 gateway endpoint (free) keeps S3 traffic off the NAT.
- The default security group has all rules removed.
- Everything is tagged Layer=lab, plus Project, Owner, ManagedBy and ExpiresAt.

## Trade-offs
- A single NAT gateway is a single point of failure for outbound traffic and sits in one AZ.
  Inbound traffic through the ALB is unaffected. Production would use one NAT per AZ, or VPC
  endpoints for the services needed.
- VPC flow logs are off to avoid CloudWatch cost (Checkov CKV2_AWS_11 skipped with a reason).
- NAT gateway and public IPv4 addresses are billed per hour while they exist, which is why
  `make down` and `make verify-clean` exist.
