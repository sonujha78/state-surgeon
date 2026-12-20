variable "name" {
  description = "Launch template name"
  type        = string
}

variable "ami_id" {
  description = "AMI ID"
  type        = string
  default     = "ami-ff0fea8310f3"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "security_group_ids" {
  description = "Security groups attached to instances"
  type        = list(string)
}

variable "tags" {
  type    = map(string)
  default = {}
}
