output "queue_url" {
  value = aws_sqs_queue.main.url
}

output "dlq_arn" {
  value = aws_sqs_queue.dlq.arn
}

output "topic_arn" {
  value = aws_sns_topic.events.arn
}
