# IAM role for Lambda execution

# Defines the trust policy that allows AWS Lambda to assume the execution role
data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

# Creates an IAM role used by the Lambda function at runtime.
resource "aws_iam_role" "role_lambda" {
  name               = "lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

# Attaches an inline policy granting the Lambda permissions for DynamoDB operations, EC2 access to create de interface, and CloudWatch Logs.
# The full EC2 permission was added due to the time I had to develop the configuration; this can be improved.
resource "aws_iam_role_policy" "lambda" {
  role = aws_iam_role.role_lambda.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["dynamodb:Scan", "dynamodb:DeleteItem", "ec2:*"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "*"
      }
    ]
  })
}

# Packages the Lambda source code into a ZIP file for deploy in the lambda code
data "archive_file" "lambda" {
  type        = "zip"
  source_dir  = "lambda_code"
  output_path = "aws_lambda.zip"
}

# Deploys a Python 3.9 Lambda function with VPC access and environment variables
resource "aws_lambda_function" "test" {
  function_name = "sre-maintenance"
  role          = aws_iam_role.role_lambda.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.9"
  filename      = data.archive_file.lambda.output_path

  vpc_config {
    subnet_ids         = var.private_subnets
    security_group_ids = [var.security_grp]
  }

  environment {
    variables = {
      TABLE = var.dynamodb_table
    }
  }
}

# Exposes the Lambda invoke ARN for integrations such as API Gateway
output "lambda_arn" {
  value = aws_lambda_function.test.invoke_arn
}

# Exposes the Lambda function name for reuse in other resources or modules.
output "lambda_name" {
  value = aws_lambda_function.test.function_name
}