package main

import rego.v1

test_bucket_delete_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "module.storage.aws_s3_bucket.this",
		"type": "aws_s3_bucket",
		"change": {"actions": ["delete"]},
	}]}
}

test_replace_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "module.network.aws_vpc.this",
		"type": "aws_vpc",
		"change": {"actions": ["delete", "create"]},
	}]}
}

test_open_ingress_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "module.network.aws_vpc_security_group_ingress_rule.app_internal",
		"type": "aws_vpc_security_group_ingress_rule",
		"change": {"actions": ["create"], "after": {"cidr_ipv4": "0.0.0.0/0"}},
	}]}
}

test_safe_change_allowed if {
	count(deny) == 0 with input as {"resource_changes": [{
		"address": "module.storage.aws_s3_bucket.this",
		"type": "aws_s3_bucket",
		"change": {"actions": ["update"]},
	}]}
}
