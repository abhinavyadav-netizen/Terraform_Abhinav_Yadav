output "alb_url" {
  description = "Open this in the browser (Express frontend)"
  value       = "http://${aws_lb.main.dns_name}"
}

output "backend_api_url" {
  description = "Flask /api through the ALB"
  value       = "http://${aws_lb.main.dns_name}/api"
}

output "ecr_backend_repo" {
  value = aws_ecr_repository.backend.repository_url
}

output "ecr_frontend_repo" {
  value = aws_ecr_repository.frontend.repository_url
}

output "backend_image" {
  value = local.backend_image
}

output "frontend_image" {
  value = local.frontend_image
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecs_services" {
  value = [aws_ecs_service.backend.name, aws_ecs_service.frontend.name]
}

output "vpc_id" {
  value = aws_vpc.main.id
}
