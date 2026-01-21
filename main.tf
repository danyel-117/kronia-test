# Call module for the creation of the Main VPC
module "vpc" {
  source = "./modulos/vpc"

  cidr_range = var.cidr_range
}

# Call module for the creation of the DynamoDB table
module "dynamodb" {
  source = "./modulos/dynamodb"
}

# Call module for the creation of the Main VPC
module "lambda" {
  source = "./modulos/lambda"

  vpc_id          = module.vpc.vpc_main_id
  private_subnets = module.vpc.vpc_private_subnets
  security_grp    = module.vpc.sg_lambda
  dynamodb_table  = module.dynamodb.dynamotable_name
}

# Call module for the creation of the Private API Gateway
module "apigw" {
  source          = "./modulos/apigw"
  lambda_arn      = module.lambda.lambda_arn
  lambda_name     = module.lambda.lambda_name
  vpc_endpoint_id = module.vpc.execute_api_vpc_endpoint_id
}