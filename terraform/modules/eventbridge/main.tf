# Custom Event Bus for the application
resource "aws_cloudwatch_event_bus" "this" {
  name = var.name

  tags = var.tags
}

# Archive all events for debugging/replay (optional but useful)
resource "aws_cloudwatch_event_archive" "this" {
  name             = "${var.name}-archive"
  event_source_arn = aws_cloudwatch_event_bus.this.arn
  retention_days   = 7
}

# CloudWatch Log Group for event logging (useful for debugging)
resource "aws_cloudwatch_log_group" "events" {
  name              = "/aws/events/${var.name}"
  retention_in_days = 14

  tags = var.tags
}

# Rule to log all events (useful for debugging in dev)
resource "aws_cloudwatch_event_rule" "log_all" {
  name           = "${var.name}-log-all"
  event_bus_name = aws_cloudwatch_event_bus.this.name
  description    = "Log all events for debugging"

  event_pattern = jsonencode({
    source = [{ prefix = "breja-api" }]
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "log_all" {
  rule           = aws_cloudwatch_event_rule.log_all.name
  event_bus_name = aws_cloudwatch_event_bus.this.name
  target_id      = "cloudwatch-logs"
  arn            = aws_cloudwatch_log_group.events.arn
}

# Permission for EventBridge to write to CloudWatch Logs
resource "aws_cloudwatch_log_resource_policy" "events" {
  policy_name = "${var.name}-events-log-policy"

  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "events.amazonaws.com"
        }
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.events.arn}:*"
      }
    ]
  })
}
