#!/usr/bin/env bash
# Fails (exit 1) if any billable resource of the lab layer is still alive.
# Persistent resources (state bucket, backups, DNS, AMIs) are tagged Layer=persistent/bootstrap
# and are intentionally ignored.
set -euo pipefail

PROJECT="${PROJECT:-aws-multiaz-linux-web-platform}"
REGION="${REGION:-eu-central-1}"

found=0
report() {
  echo "LEFTOVER: $1"
  found=1
}

filters=("Name=tag:Project,Values=${PROJECT}" "Name=tag:Layer,Values=lab")

check() { # check <label> <value>
  if [[ -n "${2//[[:space:]]/}" && "$2" != "None" ]]; then
    report "$1: $2"
  fi
}

check "EC2 instances" "$(aws ec2 describe-instances --region "$REGION" \
  --filters "${filters[@]}" "Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down" \
  --query 'Reservations[].Instances[].InstanceId' --output text)"

check "EBS volumes" "$(aws ec2 describe-volumes --region "$REGION" \
  --filters "${filters[@]}" \
  --query 'Volumes[].VolumeId' --output text)"

check "Elastic IPs" "$(aws ec2 describe-addresses --region "$REGION" \
  --filters "${filters[@]}" \
  --query 'Addresses[].AllocationId' --output text)"

check "NAT gateways" "$(aws ec2 describe-nat-gateways --region "$REGION" \
  --filter "${filters[@]}" "Name=state,Values=pending,available" \
  --query 'NatGateways[].NatGatewayId' --output text)"

check "Snapshots" "$(aws ec2 describe-snapshots --region "$REGION" --owner-ids self \
  --filters "${filters[@]}" \
  --query 'Snapshots[].SnapshotId' --output text)"

check "Interface/gateway VPC endpoints" "$(aws ec2 describe-vpc-endpoints --region "$REGION" \
  --filters "${filters[@]}" \
  --query 'VpcEndpoints[].VpcEndpointId' --output text)"

check "VPCs" "$(aws ec2 describe-vpcs --region "$REGION" \
  --filters "${filters[@]}" \
  --query 'Vpcs[].VpcId' --output text)"

check "Load balancers" "$(aws resourcegroupstaggingapi get-resources --region "$REGION" \
  --tag-filters "Key=Project,Values=${PROJECT}" "Key=Layer,Values=lab" \
  --resource-type-filters elasticloadbalancing:loadbalancer \
  --query 'ResourceTagMappingList[].ResourceARN' --output text)"

if [[ "$found" -eq 0 ]]; then
  echo "OK: no lab resources found for Project=${PROJECT} in ${REGION}"
else
  echo "FAILED: run 'make down' again or delete the items above, then re-run."
  exit 1
fi
