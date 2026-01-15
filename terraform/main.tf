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

# DynamoDB - Stores Table
module "dynamodb_stores" {
  source = "./modules/dynamodb"

  table_name = "${local.prefix}-stores"
  hash_key   = "PK"
  range_key  = "SK"

  # GSI para busca por geolocalização (geohash)
  gsi = [
    {
      name           = "GSI1"
      hash_key       = "GSI1PK"
      hash_key_type  = "S"
      range_key      = "GSI1SK"
      range_key_type = "S"
    }
  ]

  tags = local.common_tags
}
