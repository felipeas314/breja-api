provider "aws" {
  region = var.region

  default_tags {
    tags = local.common_tags
  }
}

# EventBridge Event Bus
module "eventbridge" {
  source = "./modules/eventbridge"

  name = "${local.prefix}-events"
  tags = local.common_tags
}

# API Gateway
module "api_gateway" {
  source = "./modules/api-gateway"

  name        = "${local.prefix}-api"
  description = "Breja API - ${var.environment}"
  stage_name  = "v1"
  tags        = local.common_tags
}

# Health Check Lambda
module "lambda_health" {
  source = "./modules/lambda"

  function_name = "${local.prefix}-health"
  description   = "Health check endpoint"
  source_dir    = "${path.module}/../src/functions/health"

  environment_variables = {
    APP_VERSION    = var.app_version
    ENVIRONMENT    = var.environment
    EVENT_BUS_NAME = module.eventbridge.event_bus_name
  }

  api_gateway_id            = module.api_gateway.api_id
  api_gateway_execution_arn = module.api_gateway.execution_arn

  api_routes = [
    {
      method = "GET"
      path   = "/health"
    }
  ]

  tags = local.common_tags
}
