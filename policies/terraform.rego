package main

import rego.v1

protected_types := {"aws_s3_bucket", "aws_dynamodb_table", "aws_vpc"}

deny contains msg if {
	some rc in input.resource_changes
	rc.type in protected_types
	"delete" in rc.change.actions
	msg := sprintf("%s: deleting protected resource type %s is not allowed", [rc.address, rc.type])
}

deny contains msg if {
	some rc in input.resource_changes
	rc.type == "aws_vpc_security_group_ingress_rule"
	rc.change.after.cidr_ipv4 == "0.0.0.0/0"
	msg := sprintf("%s: ingress from 0.0.0.0/0 is not allowed", [rc.address])
}
