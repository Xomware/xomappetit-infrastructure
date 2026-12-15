########################################
# menus-find: searches the web for a restaurant's menu and saves its dishes.
# Not behind API Gateway; restaurants-get invokes it asynchronously.
########################################

locals {
  menus_find_name = "${var.app_name}-menus-find"
}

resource "aws_lambda_function" "menus_find" {
  function_name    = local.menus_find_name
  description      = "Search the web for a restaurant's menu (Claude web search) and save the dishes"
  filename         = "./templates/lambda_stub.zip"
  source_code_hash = filebase64sha256("./templates/lambda_stub.zip")
  handler          = "index.handler"
  runtime          = var.lambda_runtime
  memory_size      = 512
  # A search on the cheap model and then Sonnet can take two minutes.
  timeout = 180
  role    = aws_iam_role.lambda_role.arn

  environment {
    variables = local.dining_lambda_variables
  }

  tracing_config {
    mode = var.lambda_trace_mode
  }

  tags = merge(local.standard_tags, tomap({ "name" = local.menus_find_name, "lambda_type" = "menus" }))

  lifecycle {
    ignore_changes = [
      description,
      filename,
      source_code_hash
    ]
  }

  depends_on = [
    aws_iam_role_policy.lambda_role_policy,
    aws_iam_role.lambda_role
  ]
}

# Each attempt is a paid web search; the handler records failures itself.
resource "aws_lambda_function_event_invoke_config" "menus_find" {
  function_name          = aws_lambda_function.menus_find.function_name
  maximum_retry_attempts = 0
}
