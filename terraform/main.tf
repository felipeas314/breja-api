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
