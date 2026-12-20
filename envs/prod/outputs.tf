output "vpc_id" {
  value = module.network.vpc_id
}

output "data_bucket" {
  value = module.storage.bucket_id
}

output "queue_url" {
  value = module.messaging.queue_url
}

output "launch_template_id" {
  value = module.compute.launch_template_id
}
