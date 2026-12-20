resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = merge(var.tags, { Name = "${var.name}-vpc" })
}

resource "aws_subnet" "private" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone = var.azs[count.index]
  tags              = merge(var.tags, { Name = "${var.name}-private-${count.index}" })
}

resource "aws_security_group" "app" {
  name        = "${var.name}-app"
  description = "App tier, VPC-internal traffic only"
  vpc_id      = aws_vpc.this.id
  tags        = var.tags

  # Inline rules make Terraform authoritative: any rule added by hand shows up as drift.
  ingress {
    description = "App traffic from inside the VPC"
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Standalone rules were replaced by inline rules on the security group.
# Forget them in state without touching the real rules.
removed {
  from = aws_vpc_security_group_ingress_rule.app_internal
  lifecycle {
    destroy = false
  }
}

removed {
  from = aws_vpc_security_group_egress_rule.all
  lifecycle {
    destroy = false
  }
}
