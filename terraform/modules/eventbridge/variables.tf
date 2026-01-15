variable "name" {
  description = "Name of the EventBridge event bus"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
