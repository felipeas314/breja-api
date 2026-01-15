# Backend configuration for remote state
# Uncomment after creating the S3 bucket and DynamoDB table
# You can create them manually or use the bootstrap script

# terraform {
#   backend "s3" {
#     bucket         = "breja-api-terraform-state"
#     key            = "state/terraform.tfstate"
#     region         = "us-east-1"
#     dynamodb_table = "breja-api-terraform-locks"
#     encrypt        = true
#   }
# }
