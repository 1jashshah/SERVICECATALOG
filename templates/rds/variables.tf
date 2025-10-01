variable "aws_region" {
  description = "AWS region where RDS will be created"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name for tagging and naming resources"
  type        = string
  default     = "myproject"
}

variable "db_subnet_ids" {
  description = "List of subnet IDs for the RDS subnet group"
  type        = list(string)
}

variable "vpc_security_group_ids" {
  description = "List of VPC Security Groups to associate with the RDS instance"
  type        = list(string)
}

variable "allocated_storage" {
  description = "The allocated storage in GBs"
  type        = number
  default     = 20
}

variable "engine" {
  description = "The database engine to use"
  type        = string
  default     = "mysql"
}

variable "engine_version" {
  description = "The version of the database engine"
  type        = string
  default     = "8.0"
}

variable "instance_class" {
  description = "The instance type of the RDS instance"
  type        = string
  default     = "db.t3.micro"
}

variable "db_name" {
  description = "The name of the database to create"
  type        = string
  default     = "mydb"
}

variable "db_username" {
  description = "Master username for the DB"
  type        = string
}

variable "db_password" {
  description = "Master password for the DB"
  type        = string
  sensitive   = true
}

variable "parameter_group_name" {
  description = "Name of the DB parameter group"
  type        = string
  default     = "default.mysql8.0"
}

variable "publicly_accessible" {
  description = "Whether the DB should have a public IP"
  type        = bool
  default     = false
}

variable "multi_az" {
  description = "Whether to deploy RDS in Multi-AZ"
  type        = bool
  default     = false
}

variable "storage_encrypted" {
  description = "Whether to enable encryption at rest"
  type        = bool
  default     = true
}
