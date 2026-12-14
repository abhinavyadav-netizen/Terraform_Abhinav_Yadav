output "instance_id" {
  value = aws_instance.app.id
}

output "public_ip" {
  value = aws_instance.app.public_ip
}

output "frontend_url" {
  description = "Express frontend"
  value       = "http://${aws_instance.app.public_ip}:3000"
}

output "backend_url" {
  description = "Flask backend (JSON list at /api)"
  value       = "http://${aws_instance.app.public_ip}:5000/api"
}
