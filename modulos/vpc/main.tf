# Retrieves the list of available Availability Zones in the current region
data "aws_availability_zones" "available" {
  state = "available"
}

# Creates a Virtual Private Cloud (VPC) using the specified CIDR range
resource "aws_vpc" "main_vpc" {
  cidr_block = var.cidr_range

  instance_tenancy = "default"

  tags = {
    Name = "Main VPC"
  }
}

# Creates two private subnets across different Availability Zones to be used in the lambda function
resource "aws_subnet" "private_subnet" {
  count             = 2
  vpc_id            = aws_vpc.main_vpc.id
  cidr_block        = cidrsubnet(aws_vpc.main_vpc.cidr_block, 8, count.index)
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "Private Subnet ${count.index}"
  }
}

# Creates two public subnets across different Availability Zones
resource "aws_subnet" "public_subnet" {
  count             = 2
  vpc_id            = aws_vpc.main_vpc.id
  cidr_block        = cidrsubnet(aws_vpc.main_vpc.cidr_block, 8, count.index + 2)
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "Public Subnet ${count.index}"
  }
}

# Attaches an Internet Gateway to the VPC to enable outbound internet access
resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main_vpc.id

  tags = {
    Name = "GW main"
  }
}

# Create the eip to be used by the NAT Gateway
resource "aws_eip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0
}

# Creates a NAT Gateway in a public subnet to allow outbound internet access from private subnets used by the lambda function
resource "aws_nat_gateway" "ngw" {
  count         = var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public_subnet[0].id

  tags = {
    Name = "gw NAT"
  }

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.gw]
}

# Defines a route table for public subnets with a default route to the Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }
}

# Associates the public route table with the public subnets
resource "aws_route_table_association" "public" {
  count          = 2
  subnet_id      = aws_subnet.public_subnet[count.index].id
  route_table_id = aws_route_table.public.id
}

# Defines a route table for private subnets with a default route through the NAT Gateway
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = var.enable_nat_gateway ? aws_nat_gateway.ngw[0].id : null
  }
}

# Associates the private route table with the private subnets
resource "aws_route_table_association" "private" {
  count          = 2
  subnet_id      = aws_subnet.private_subnet[count.index].id
  route_table_id = aws_route_table.private.id
}

# Creates a security group allowing inbound HTTPS traffic and unrestricted outbound traffic for the lambda function
resource "aws_security_group" "lambda_sg" {
  name        = "VPC SG Endpoint"
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.main_vpc.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Creates a security group allowing HTTPS traffic only from within the VPC CIDR
resource "aws_security_group" "vpcend" {
  vpc_id = aws_vpc.main_vpc.id
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.cidr_range]
  }
}

# Creates an Interface VPC Endpoint for Amazon API Gateway (execute-api) in private subnets
resource "aws_vpc_endpoint" "execute_api" {
  vpc_id             = aws_vpc.main_vpc.id
  service_name       = "com.amazonaws.us-east-1.execute-api"
  vpc_endpoint_type  = "Interface"
  subnet_ids         = aws_subnet.private_subnet[*].id
  security_group_ids = [aws_security_group.vpcend.id]
}

# Exposes the security group ID to be used by the Lambda function
output "sg_lambda" {
  description = "SG created to be used in the lambda configuration"
  value       = aws_security_group.lambda_sg.id
}

# Exposes the private subnet IDs for Lambda configuration
output "vpc_private_subnets" {
  description = "SG created to be used in the lambda configuration"
  value       = aws_subnet.private_subnet[*].id
}

# Exposes the main VPC ID for reuse by other resources
output "vpc_main_id" {
  description = "SG created to be used in the lambda configuration"
  value       = aws_vpc.main_vpc.id
}

# Exposes the VPC Endpoint ID for integrating private API Gateway access
output "execute_api_vpc_endpoint_id" {
  description = "VPC endpoint created to be used in the lambda configuration"
  value       = aws_vpc_endpoint.execute_api.id
}