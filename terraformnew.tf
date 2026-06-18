terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = "eu-central-1"
}

# Create a VPC-01
resource "aws_vpc" "VPC-01" {
  cidr_block       = "192.168.0.0/16"
  instance_tenancy = "default"

  tags = {
    Name = "VPC-01"
  }
}

# Create a VPC01-IGW
resource "aws_internet_gateway" "VPC01-IGW" {
  vpc_id = aws_vpc.VPC-01.id

  tags = {
    Name = "VPC01-IGW"
  }
}

# Create a Public Subnet
resource "aws_subnet" "VPC01-Public-SN" {
  vpc_id     = aws_vpc.VPC-01.id
  cidr_block = "192.168.1.0/24"

  tags = {
    Name = "VPC01-Public-SN"
  }
}

# Create a Private Subnet
resource "aws_subnet" "VPC01-Private-SN" {
  vpc_id     = aws_vpc.VPC-01.id
  cidr_block = "192.168.3.0/24"

  tags = {
    Name = "VPC01-Private-SN"
  }
}

# Create a public route table
resource "aws_route_table" "VPC01-Public-RT" {
  vpc_id = aws_vpc.VPC-01.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.VPC01-IGW.id
  }

  tags = {
    Name = "VPC01-Public-RT"
  }
}

resource "aws_route_table_association" "VPC01-Public-RT-Association" {
  subnet_id      = aws_subnet.VPC01-Public-SN.id
  route_table_id = aws_route_table.VPC01-Public-RT.id
}

# Create a EIP
resource "aws_eip" "NAT-EIP" {
  domain   = "vpc"
}

# Create a Nat Gateway
resource "aws_nat_gateway" "VPC01-Nat_gateway" {
  allocation_id = aws_eip.NAT-EIP.id
  subnet_id     = aws_subnet.VPC01-Public-SN.id

  tags = {
    Name = "VPC01-Nat_gateway"
  }
}

# Create a Private route table
resource "aws_route_table" "VPC01-Private-RT" {
  vpc_id = aws_vpc.VPC-01.id

  route {
    cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.VPC01-Nat_gateway.id
  }

  tags = {
    Name = "VPC01-Private-RT"
  }
}

resource "aws_route_table_association" "VPC01-Private-RT-Association" {
  subnet_id      = aws_subnet.VPC01-Private-SN.id
  route_table_id = aws_route_table.VPC01-Private-RT.id
}

# Create a security group
resource "aws_security_group" "VPC01-VM-NSG" {
  name        = "allow_tls"
  description = "Allow SSH inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.VPC-01.id

  tags = {
    Name = "VPC01-VM-NSG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_ipv4" {
  security_group_id = aws_security_group.VPC01-VM-NSG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.VPC01-VM-NSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

# Create a Public Instance
resource "aws_instance" "Linux_WebServer" {
  ami                     = "ami-096a4fdbcf530d8e0"
  instance_type           = "t3.micro"
  key_name                = "Terraform_Server_NewKeyPair"
  subnet_id               = aws_subnet.VPC01-Public-SN.id
  vpc_security_group_ids  = [aws_security_group.VPC01-VM-NSG.id]
  associate_public_ip_address 	=  true

  tags = {
    Name = "Linux_WebServer"
  }
}

# Create a Private Instance
resource "aws_instance" "Linux_DB_Server" {
  ami                     = "ami-096a4fdbcf530d8e0"
  instance_type           = "t3.micro"
  key_name                = "Terraform_Server_NewKeyPair"
  subnet_id               = aws_subnet.VPC01-Private-SN.id
  vpc_security_group_ids  = [aws_security_group.VPC01-VM-NSG.id]

  tags = {
    Name = "Linux_DB_Server"
  }
}
