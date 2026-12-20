variable "env" {
  type    = string
  default = "prod"
}

variable "vpc_cidr" {
  type    = string
  default = "10.30.0.0/16"
}

variable "instance_type" {
  type    = string
  default = "t3.large"
}

variable "ami_id" {
  type    = string
  default = "ami-ff0fea8310f3"
}
