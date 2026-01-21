variable "cidr_range" {
  description = "CIDR used by the main VPC"
  type        = string
}

variable "enable_nat_gateway" {
  description = "CIDR used by the main VPC"
  type        = bool
  default     = true
}