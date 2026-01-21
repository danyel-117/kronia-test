variable "lambda_arn" {
    description = "Exposes the Lambda ARN to be used in other module"
    type        = string
}
variable "lambda_name" {
    description = "Exposes the Lambda Name to be used in other module"
    type        = string
}
variable "vpc_endpoint_id" {
    description = "Exposes the VPC Endpoint to be used in other module"
    type        = string
}