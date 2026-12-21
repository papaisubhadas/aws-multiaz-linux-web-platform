output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "data_subnet_ids" {
  value = aws_subnet.data[*].id
}

output "nat_gateway_ids" {
  value = aws_nat_gateway.main[*].id
}

output "test_instance_id" {
  description = "Instance ID of the SSM test instance (empty if disabled)."
  value       = one(aws_instance.test[*].id)
}

output "ssm_connect_command" {
  description = "Open a shell on the test instance without SSH."
  value       = var.enable_test_instance ? "aws ssm start-session --target ${aws_instance.test[0].id}" : "test instance disabled"
}
