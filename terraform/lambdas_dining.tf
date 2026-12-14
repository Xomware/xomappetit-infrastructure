########################################
# Dining pivot lambdas — restaurants/*, dishes/*, visits/*, discover/*.
# Function names are xomappetit-<service>-<name> to match the backend
# deploy workflow (functions/<service>-<name>/).
########################################

locals {
  dining_lambdas = [
    {
      service     = "restaurants"
      name        = "nearby"
      description = "Restaurants near a point; lazily loads geohash-5 tiles from S3 into DynamoDB"
      # Cold cells pull up to 9 tiles from S3 and BatchWrite them.
      memory_size = 512
    },
    {
      service     = "restaurants"
      name        = "get"
      description = "One restaurant with scores, dishes, and visible visits"
    },
    {
      service     = "restaurants"
      name        = "add"
      description = "Add a user-created restaurant"
    },
    {
      service     = "restaurants"
      name        = "mine"
      description = "Restaurants the caller has rated, by their mean score"
    },
    {
      service     = "dishes"
      name        = "add"
      description = "Add dishes to a restaurant (exact-name dedupe)"
    },
    {
      service     = "visits"
      name        = "log"
      description = "Log a visit with ratings and dish ratings; recomputes scores"
    },
    {
      service     = "visits"
      name        = "edit"
      description = "Edit an owned visit; recomputes scores"
    },
    {
      service     = "visits"
      name        = "delete"
      description = "Delete an owned visit; recomputes scores"
    },
    {
      service     = "visits"
      name        = "list"
      description = "List the caller's visits, or another user's filtered by privacy + friendship"
    },
    {
      service     = "discover"
      name        = "nearby"
      description = "Restaurants near a point ranked by friends or everyone Bayesian score"
    },
  ]

  dining_lambda_variables = merge(local.lambda_variables, {
    RESTAURANTS_TABLE_NAME = aws_dynamodb_table.restaurants.id
    CELLS_TABLE_NAME       = aws_dynamodb_table.cells.id
    DISHES_TABLE_NAME      = aws_dynamodb_table.dishes.id
    VISITS_TABLE_NAME      = aws_dynamodb_table.visits.id
    USER_SCORES_TABLE_NAME = aws_dynamodb_table.user_scores.id
    SCORES_TABLE_NAME      = aws_dynamodb_table.scores.id
    TILES_BUCKET           = aws_s3_bucket.tiles.id
  })
}

resource "aws_lambda_function" "dining" {
  for_each         = { for l in local.dining_lambdas : "${l.service}-${l.name}" => l }
  function_name    = "${var.app_name}-${each.key}"
  description      = each.value.description
  filename         = "./templates/lambda_stub.zip"
  source_code_hash = filebase64sha256("./templates/lambda_stub.zip")
  handler          = "index.handler"
  runtime          = var.lambda_runtime
  memory_size      = lookup(each.value, "memory_size", var.lambda_memory_size)
  timeout          = var.lambda_timeout
  role             = aws_iam_role.lambda_role.arn

  environment {
    variables = local.dining_lambda_variables
  }

  tracing_config {
    mode = var.lambda_trace_mode
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-${each.key}", "lambda_type" = each.value.service }))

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
