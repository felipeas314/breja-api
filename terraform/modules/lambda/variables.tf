variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
}

variable "description" {
  description = "Description of the Lambda function"
  type        = string
  default     = ""
}

variable "handler" {
  description = "Handler for the Lambda function"
  type        = string
  default     = "index.handler"
}

variable "runtime" {
  description = "Runtime for the Lambda function"
  type        = string
  default     = "nodejs20.x"
}

variable "memory_size" {
  description = "Memory size for the Lambda function in MB"
  type        = number
  default     = 256
}

variable "timeout" {
  description = "Timeout for the Lambda function in seconds"
  type        = number
  default     = 30
}

variable "source_dir" {
  description = "Directory containing the Lambda source code"
  type        = string
}

variable "environment_variables" {
  description = "Environment variables for the Lambda function"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "api_gateway_execution_arn" {
  description = "Execution ARN of the API Gateway (for permission)"
  type        = string
  default     = null
}

variable "api_gateway_id" {
  description = "ID of the API Gateway"
  type        = string
  default     = null
}

variable "api_routes" {
  description = "List of API routes that trigger this Lambda"
  type = list(object({
    method = string
    path   = string
  }))
  default = []
}

variable "eventbridge_rules" {
  description = "List of EventBridge rules that trigger this Lambda"
  type = list(object({
    name         = string
    event_bus_name = string
    pattern      = any
  }))
  default = []
}

variable "additional_policies" {
  description = "Additional IAM policy documents to attach to the Lambda role"
  type        = list(string)
  default     = []
}
