########################################
# Dining pivot lambdas — restaurants/*, dishes/*, visits/*, discover/*, groups/*.
# Function names are xomappetit-<service>-<name> to match the backend
# deploy workflow (functions/<service>-<name>/).
########################################

locals {
  dining_lambdas = [
    {
      service     = "restaurants"
      name        = "nearby"
      description = "Restaurants near a point; lazily loads geohash-5 tiles from S3 into DynamoDB"
      # A cold 25 mi or city search pulls up to ~300 tiles from S3 and
      # BatchWrites them inside API Gateway's 29 s; memory buys the CPU.
      memory_size = 1024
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
      service     = "dishes"
      name        = "import"
      description = "Draft dishes from a menu photo or URL (JSON-LD, else Claude)"
      # Claude call on an image or page text; must finish inside API Gateway's 29s.
      memory_size = 512
      timeout     = 29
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
    {
      service     = "groups"
      name        = "create"
      description = "Create a group of the caller's friends"
    },
    {
      service     = "groups"
      name        = "list"
      description = "Groups the caller belongs to"
    },
    {
      service     = "groups"
      name        = "get"
      description = "Group detail with members' ranked restaurants and dishes"
    },
    {
      service     = "groups"
      name        = "edit"
      description = "Owner renames a group or adds/removes members"
    },
    {
      service     = "groups"
      name        = "leave"
      description = "Leave a group; owner leaving deletes it"
    },
    {
      service     = "groups"
      name        = "delete"
      description = "Owner deletes a group"
    },
  ]

  dining_lambda_variables = merge(local.lambda_variables, {
    RESTAURANTS_TABLE_NAME   = aws_dynamodb_table.restaurants.id
    CELLS_TABLE_NAME         = aws_dynamodb_table.cells.id
    DISHES_TABLE_NAME        = aws_dynamodb_table.dishes.id
    VISITS_TABLE_NAME        = aws_dynamodb_table.visits.id
    USER_SCORES_TABLE_NAME   = aws_dynamodb_table.user_scores.id
    SCORES_TABLE_NAME        = aws_dynamodb_table.scores.id
    TILES_BUCKET             = aws_s3_bucket.tiles.id
    GROUPS_TABLE_NAME        = aws_dynamodb_table.groups.id
    GROUP_MEMBERS_TABLE_NAME = aws_dynamodb_table.group_members.id
    MENUS_FIND_FUNCTION_NAME = local.menus_find_name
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
  timeout          = lookup(each.value, "timeout", var.lambda_timeout)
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
