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
    condition     = aws_vpc_security_group_ingress_rule.app_internal.cidr_ipv4 == "10.10.0.0/16"
    error_message = "Ingress must be VPC-internal only"
  }
}
