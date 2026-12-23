resource "aws_vpc" "app" {
  cidr_block           = "10.42.0.0/16"
  enable_dns_hostnames = true
}

resource "aws_internet_gateway" "app" {
  vpc_id = aws_vpc.app.id
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.app.id
  cidr_block = "10.42.1.0/24"
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.app.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.app.id
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "web" {
  vpc_id = aws_vpc.app.id
  name   = "cookustom-web"
  dynamic "ingress" {
    for_each = [80, 443]
    content {
      protocol    = "tcp"
      from_port   = ingress.value
      to_port     = ingress.value
      cidr_blocks = ["0.0.0.0/0"]
    }
  }
  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

data "aws_ami" "ubuntu" {
  owners      = ["099720109477"] # Canonical
  most_recent = true
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-arm64-server-*"]
  }
}

resource "aws_instance" "api" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t4g.small"
  monitoring             = false
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = "CookustomHost"
  user_data              = file("${path.module}/bootstrap.sh")
  tags                   = { Name = "cookustom-api" }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  credit_specification {
    cpu_credits = "standard"
  }
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 20
    iops        = 3000
    throughput  = 125
  }
  lifecycle {
    prevent_destroy = true
    # PostgreSQL lives on this host. Plan OS replacements as explicit migrations.
    ignore_changes = [ami]
  }
  depends_on = [
    aws_route_table_association.public,
    aws_s3_bucket_public_access_block.backups,
    aws_s3_bucket_lifecycle_configuration.backups,
    aws_budgets_budget.monthly,
    aws_budgets_budget.daily,
    aws_budgets_budget.after_credits,
  ]
}

resource "aws_eip" "api" {
  domain   = "vpc"
  instance = aws_instance.api.id
}

output "api_ipv4" {
  value = aws_eip.api.public_ip
}
output "instance_id" {
  value = aws_instance.api.id
}
