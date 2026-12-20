mock_provider "aws" {}

variables {
  name               = "test"
  security_group_ids = ["sg-12345678"]
}

run "hardened_template" {
  command = plan

  assert {
    condition     = aws_launch_template.app.metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 must be required"
  }

  assert {
    condition     = aws_launch_template.app.block_device_mappings[0].ebs[0].encrypted == "true"
    error_message = "Root volume must be encrypted"
  }
}
