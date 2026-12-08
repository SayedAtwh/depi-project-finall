output "frontend_repository_url" {
  value = aws_ecr_repository.this["dental-store-frontend"].repository_url
}

output "backend_repository_url" {
  value = aws_ecr_repository.this["dental-store-backend"].repository_url
}

output "repository_urls" {
  value = { for name, repository in aws_ecr_repository.this : name => repository.repository_url }
}
