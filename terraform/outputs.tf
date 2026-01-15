output "event_bus_name" {
  description = "EventBridge event bus name"
  value       = module.eventbridge.event_bus_name
}

output "event_bus_arn" {
  description = "EventBridge event bus ARN"
  value       = module.eventbridge.event_bus_arn
}

output "region" {
  description = "AWS region"
  value       = var.region
}

output "environment" {
  description = "Environment name"
  value       = var.environment
}

output "stores_table_name" {
  description = "DynamoDB Stores table name"
  value       = module.dynamodb_stores.table_name
}

output "stores_table_arn" {
  description = "DynamoDB Stores table ARN"
  value       = module.dynamodb_stores.table_arn
}
