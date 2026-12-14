output "vpc_id" {
  value = aws_vpc.main.id
}

output "subnet_ids" {
  value = aws_subnet.public[*].id
}

output "backend_public_ip" {
  value = aws_instance.backend.public_ip
}

output "backend_private_ip" {
  value = aws_instance.backend.private_ip
}

output "frontend_public_ip" {
  value = aws_instance.frontend.public_ip
}

output "backend_url" {
  description = "Flask backend (JSON list at /api)"
  value       = "http://${aws_instance.backend.public_ip}:5000/api"
}

output "frontend_url" {
  description = "Express frontend"
  value       = "http://${aws_instance.frontend.public_ip}:3000"
}
