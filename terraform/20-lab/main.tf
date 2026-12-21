provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      Owner     = var.owner
      ManagedBy = "terraform"
      Layer     = "lab"
      ExpiresAt = var.expires_at
    }
  }
}

locals {
  az_count  = length(var.azs)
  nat_count = var.single_nat_gateway ? 1 : local.az_count
}

# ---------------------------------------------------------------------------
# VPC and subnets (two tiers per AZ: public, private)
# public:  10.10.0.0/24, 10.10.1.0/24     (ALB, NAT)
# private: 10.10.10.0/24, 10.10.11.0/24   (web and ops nodes)
# data:    10.10.20.0/24, 10.10.21.0/24   (databases)
# ---------------------------------------------------------------------------
resource "aws_vpc" "main" {
  #checkov:skip=CKV2_AWS_11:VPC flow logs add CloudWatch cost. Listed as a production improvement. See ADR 0005.

  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project}-vpc"
  }
}

# Remove every rule from the default security group; nothing should rely on it.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project}-default-locked"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project}-igw"
  }
}

resource "aws_subnet" "public" {
  count = local.az_count

  vpc_id                  = aws_vpc.main.id
  availability_zone       = var.azs[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project}-public-${var.azs[count.index]}"
    Tier = "public"
  }
}

resource "aws_subnet" "private" {
  count = local.az_count

  vpc_id                  = aws_vpc.main.id
  availability_zone       = var.azs[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 10 + count.index)
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project}-private-${var.azs[count.index]}"
    Tier = "private"
  }
}

resource "aws_subnet" "data" {
  count = local.az_count

  vpc_id                  = aws_vpc.main.id
  availability_zone       = var.azs[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 20 + count.index)
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project}-data-${var.azs[count.index]}"
    Tier = "data"
  }
}

# ---------------------------------------------------------------------------
# Routing, NAT, S3 gateway endpoint
# ---------------------------------------------------------------------------
resource "aws_eip" "nat" {
  count = local.nat_count

  domain = "vpc"

  tags = {
    Name = "${var.project}-nat-${count.index}"
  }
}

resource "aws_nat_gateway" "main" {
  count = local.nat_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = {
    Name = "${var.project}-nat-${count.index}"
  }

  depends_on = [aws_internet_gateway.main]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project}-public"
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  count = local.az_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# One private route table per AZ, so a per-AZ NAT can be switched on later.
resource "aws_route_table" "private" {
  count = local.az_count

  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project}-private-${var.azs[count.index]}"
  }
}

resource "aws_route" "private_nat" {
  count = local.az_count

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[var.single_nat_gateway ? 0 : count.index].id
}

resource "aws_route_table_association" "private" {
  count = local.az_count

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

resource "aws_route_table_association" "data" {
  count = local.az_count

  subnet_id      = aws_subnet.data[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = concat([aws_route_table.public.id], aws_route_table.private[*].id)

  tags = {
    Name = "${var.project}-s3-endpoint"
  }
}

# ---------------------------------------------------------------------------
# Test instance: proves private subnet + NAT + SSM Session Manager (no SSH, no public IP)
# ---------------------------------------------------------------------------
data "aws_ssm_parameter" "al2023" {
  count = var.enable_test_instance ? 1 : 0

  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "test" {
  count = var.enable_test_instance ? 1 : 0

  name               = "${var.project}-test-ssm"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

resource "aws_iam_role_policy_attachment" "test_ssm" {
  count = var.enable_test_instance ? 1 : 0

  role       = aws_iam_role.test[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "test" {
  count = var.enable_test_instance ? 1 : 0

  name = "${var.project}-test-ssm"
  role = aws_iam_role.test[0].name
}

resource "aws_security_group" "test" {
  count = var.enable_test_instance ? 1 : 0

  name        = "${var.project}-test"
  description = "Test instance: no inbound rules, HTTPS outbound only (SSM and package repositories)"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project}-test"
  }
}

resource "aws_vpc_security_group_egress_rule" "test_https" {
  count = var.enable_test_instance ? 1 : 0

  security_group_id = aws_security_group.test[0].id
  description       = "HTTPS to AWS APIs via NAT"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_instance" "test" {
  #checkov:skip=CKV_AWS_126:Detailed monitoring costs extra and is not needed for a throwaway test instance.

  count = var.enable_test_instance ? 1 : 0

  ami                         = data.aws_ssm_parameter.al2023[0].insecure_value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.private[0].id
  vpc_security_group_ids      = [aws_security_group.test[0].id]
  iam_instance_profile        = aws_iam_instance_profile.test[0].name
  associate_public_ip_address = false
  ebs_optimized               = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name = "${var.project}-test"
  }

  depends_on = [aws_route.private_nat]
}
