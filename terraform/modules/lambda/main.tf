# Archive the Lambda source code
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = var.source_dir
  output_path = "${path.module}/builds/${var.function_name}.zip"
}

# IAM role for Lambda
resource "aws_iam_role" "lambda" {
  name = "${var.function_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

# Basic execution policy (CloudWatch Logs)
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Additional policies
resource "aws_iam_role_policy" "additional" {
  count = length(var.additional_policies)

  name   = "${var.function_name}-policy-${count.index}"
  role   = aws_iam_role.lambda.id
  policy = var.additional_policies[count.index]
}

# Lambda function
resource "aws_lambda_function" "this" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = var.function_name
  role             = aws_iam_role.lambda.arn
  handler          = var.handler
  runtime          = var.runtime
  memory_size      = var.memory_size
  timeout          = var.timeout
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  description      = var.description

  environment {
    variables = var.environment_variables
  }

  tags = var.tags
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = 14

  tags = var.tags
}

# API Gateway integration (if routes are provided)
resource "aws_apigatewayv2_integration" "lambda" {
  count = length(var.api_routes) > 0 ? 1 : 0

  api_id                 = var.api_gateway_id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.this.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "lambda" {
  for_each = { for idx, route in var.api_routes : "${route.method}-${route.path}" => route }

  api_id    = var.api_gateway_id
  route_key = "${each.value.method} ${each.value.path}"
  target    = "integrations/${aws_apigatewayv2_integration.lambda[0].id}"
}

# Permission for API Gateway to invoke Lambda
resource "aws_lambda_permission" "api_gateway" {
  count = var.api_gateway_execution_arn != null ? 1 : 0

  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.this.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${var.api_gateway_execution_arn}/*/*"
}

# EventBridge rules (if provided)
resource "aws_cloudwatch_event_rule" "lambda" {
  for_each = { for rule in var.eventbridge_rules : rule.name => rule }

  name           = each.value.name
  event_bus_name = each.value.event_bus_name
  event_pattern  = jsonencode(each.value.pattern)

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "lambda" {
  for_each = { for rule in var.eventbridge_rules : rule.name => rule }

  rule           = aws_cloudwatch_event_rule.lambda[each.key].name
  event_bus_name = each.value.event_bus_name
  target_id      = var.function_name
  arn            = aws_lambda_function.this.arn
}

resource "aws_lambda_permission" "eventbridge" {
  for_each = { for rule in var.eventbridge_rules : rule.name => rule }

  statement_id  = "AllowEventBridge-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.this.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.lambda[each.key].arn
}
