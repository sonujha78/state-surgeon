resource "aws_launch_template" "app" {
  name                   = var.name
  image_id               = var.ami_id
  instance_type          = var.instance_type
  vpc_security_group_ids = var.security_group_ids
  tags                   = var.tags

  # LocalStack echoes tags back as a tag_specifications block (emulator quirk),
  # which shows up as perpetual false drift. Ignored on purpose.
  lifecycle {
    ignore_changes = [tag_specifications]
  }

  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      encrypted   = true
      volume_type = "gp3"
      volume_size = 20
    }
  }
}
