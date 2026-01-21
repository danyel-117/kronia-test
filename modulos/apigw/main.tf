# Creates a private API Gateway REST API restricted to a specific VPC endpoint.
resource "aws_api_gateway_rest_api" "papigw" {
  name = "private-sre-api"

  endpoint_configuration {
    types            = ["PRIVATE"]
    vpc_endpoint_ids = [var.vpc_endpoint_id]
  }
}

# Defines the /maintenance resource path under the root of the API
resource "aws_api_gateway_resource" "maintenance" {
  rest_api_id = aws_api_gateway_rest_api.papigw.id
  parent_id   = aws_api_gateway_rest_api.papigw.root_resource_id
  path_part   = "maintenance"
}

# Configures a POST method for the /maintenance resource with no authorization.
resource "aws_api_gateway_method" "post" {
  rest_api_id   = aws_api_gateway_rest_api.papigw.id
  resource_id   = aws_api_gateway_resource.maintenance.id
  http_method   = "POST"
  authorization = "NONE"
}

# Integrates the POST method with a Lambda function using AWS_PROXY (Lambda proxy integration).
resource "aws_api_gateway_integration" "lambda" {
  rest_api_id             = aws_api_gateway_rest_api.papigw.id
  resource_id             = aws_api_gateway_resource.maintenance.id
  http_method             = aws_api_gateway_method.post.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.lambda_arn
}

# Applies a resource policy that allows API invocation only from the specified VPC endpoint. (API Gateway is PRIVATE; AWS requires it to have a Resource Policy.
# Without one, we cannot create the Deployment. NOTE: This took me some time to identify)
resource "aws_api_gateway_rest_api_policy" "policy" {
  rest_api_id = aws_api_gateway_rest_api.papigw.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = "*"
        Action = "execute-api:Invoke"
        Resource = "${aws_api_gateway_rest_api.papigw.execution_arn}/*"
        Condition = {
          StringEquals = {
            "aws:SourceVpce" = var.vpc_endpoint_id
          }
        }
      }
    ]
  })
}

# Deploys the API configuration after integrations and policies are in place
resource "aws_api_gateway_deployment" "apigwdeploy" {
  rest_api_id = aws_api_gateway_rest_api.papigw.id
  depends_on  = [aws_api_gateway_integration.lambda, aws_api_gateway_rest_api_policy.policy]
}

# Grants API Gateway permission to invoke the specified Lambda function.
# I decided to add this resource policy during API Gateway creation, so I no longer confuse resource invocations with outputs.
resource "aws_lambda_permission" "apigwallow" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.papigw.execution_arn}/*/*"
}

output "api_id" { 
  description = "Exposes the API Gateway REST API ID as a outputn"
  value = aws_api_gateway_rest_api.papigw.id 
}