output "vpc_id" {
  value = aws_vpc.main.id
}

# The two "Public eu-central-1x" subnets, which route 0.0.0.0/0 to the internet gateway.
# RDS must use ONLY these: a subnet group that mixes in the private ones is what made the
# first instance time out.
output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}