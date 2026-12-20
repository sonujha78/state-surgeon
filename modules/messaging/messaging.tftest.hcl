mock_provider "aws" {
  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:us-east-1:000000000000:test-events"
    }
  }

  mock_resource "aws_sqs_queue" {
    defaults = {
      arn = "arn:aws:sqs:us-east-1:000000000000:test-queue"
    }
  }
}

variables {
  name = "test"
}

run "dlq_is_wired" {
  command = apply

  assert {
    condition     = aws_sqs_queue.dlq.name == "test-dlq"
    error_message = "DLQ name must be <name>-dlq"
  }

  assert {
    condition     = jsondecode(aws_sqs_queue.main.redrive_policy).maxReceiveCount == 5
    error_message = "maxReceiveCount must default to 5"
  }
}
