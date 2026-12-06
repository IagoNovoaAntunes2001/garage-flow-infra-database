output "common_tags" {
  description = "Base tags that will be applied by this repository"
  value       = local.common_tags
}

output "database_endpoint" {
  value = try(aws_db_instance.database[0].address, null)
}

output "database_port" {
  value = try(aws_db_instance.database[0].port, null)
}

output "logical_database_names" {
  description = "Names to bootstrap separately; an output does not create these databases"
  value = var.enable_database ? {
    homologacao = "garageflow_homologacao"
    producao    = "garageflow_producao"
  } : {}
}

output "database_security_group_id" {
  value = try(aws_security_group.database[0].id, null)
}

output "database_master_secret_arn" {
  description = "RDS-managed master credential; never grant this ARN to the auth function"
  value       = try(aws_db_instance.database[0].master_user_secret[0].secret_arn, null)
}

output "application_secret_arns" {
  value = { for env, secret in aws_secretsmanager_secret.application : env => secret.arn }
}

output "customer_readonly_secret_arns" {
  value = { for env, secret in aws_secretsmanager_secret.customer_readonly : env => secret.arn }
}
