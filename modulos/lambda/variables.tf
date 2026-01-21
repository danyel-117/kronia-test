variable "private_subnets" {
  description = "List of subnet IDs for EFS mount targets"
  type        = list(string)
}

variable "security_grp" {
  description = "SG used by the lambda function"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "dynamodb_table" {
  description = "DynamoDb table name"
  type        = string
}