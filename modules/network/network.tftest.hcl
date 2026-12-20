mock_provider "aws" {}

variables {
  name = "test"
}

run "private_by_default" {
  command = plan

  assert {
    condition     = aws_vpc.this.cidr_block == "10.10.0.0/16"
    error_message = "VPC CIDR must default to 10.10.0.0/16"
  }

  assert {
    condition     = length(aws_subnet.private) == 2
    error_message = "Two private subnets expected"
  }

  assert {
    condition     = length(aws_security_group.app.ingress) == 1 && !contains(flatten([for r in aws_security_group.app.ingress : tolist(r.cidr_blocks)]), "0.0.0.0/0")
    error_message = "Exactly one VPC-internal ingress rule expected"
  }
}
