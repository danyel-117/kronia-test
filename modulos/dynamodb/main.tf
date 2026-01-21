# Creates a DynamoDB table using on-demand (PAY_PER_REQUEST) billing with a string hash key named
resource "aws_dynamodb_table" "sreTable" {
  name         = "sre_dynamodb_table"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"


  attribute {
    name = "id"
    type = "S"
  }

  tags = {
    Name        = "sre_dynamodb_table"
    Environment = "poc"
  }
}

output "dynamotable_name" { 
  description = "Exposes the DynamoDB table name as a Terraform output for reuse in other modules or resources."
  value = aws_dynamodb_table.sreTable.name 
}