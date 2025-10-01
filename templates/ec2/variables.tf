variable "instance_type" {
  description = "EC2 type - select from console dropdown"
  type        = string
  default     = "t3.micro"
  validation {
    condition     = contains(["t3.micro", "t3.small"], var.instance_type)
    error_message = "Must be t3.micro or t3.small."
  }
}

variable "ami_id" {
  description = "AMI ID"
  type        = string
}

variable "environment" {
  description = "Env tag"
  type        = string
  default     = "dev"
}