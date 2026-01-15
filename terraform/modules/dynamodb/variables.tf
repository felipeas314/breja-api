variable "table_name" {
  description = "Name of the DynamoDB table"
  type        = string
}

variable "hash_key" {
  description = "Hash key (partition key) for the table"
  type        = string
}

variable "hash_key_type" {
  description = "Type of the hash key (S = String, N = Number)"
  type        = string
  default     = "S"
}

variable "range_key" {
  description = "Range key (sort key) for the table"
  type        = string
  default     = null
}

variable "range_key_type" {
  description = "Type of the range key (S = String, N = Number)"
  type        = string
  default     = "S"
}

variable "billing_mode" {
  description = "Billing mode for the table (PAY_PER_REQUEST or PROVISIONED)"
  type        = string
  default     = "PAY_PER_REQUEST"
}

variable "gsi" {
  description = "List of Global Secondary Indexes"
  type = list(object({
    name            = string
    hash_key        = string
    hash_key_type   = string
    range_key       = optional(string)
    range_key_type  = optional(string)
    projection_type = optional(string, "ALL")
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to the table"
  type        = map(string)
  default     = {}
}
