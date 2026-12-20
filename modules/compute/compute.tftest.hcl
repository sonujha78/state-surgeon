mock_provider "aws" {}

variables {
  name               = "test"
  subnet_id          = "subnet-12345678"
  security_group_ids = ["sg-12345678"]
}

run "hardened_instance" {
  command = plan

  assert {
    condition     = aws_instance.app.metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 must be required"
  }

  assert {
    condition     = aws_instance.app.root_block_device[0].encrypted == true
    error_message = "Root volume must be encrypted"
  }
}
