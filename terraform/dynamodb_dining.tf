########################################
# Dining pivot tables. Shapes and key names are the contract in
# xomappetit-backend docs/features/dining-pivot/PLAN.md.
########################################

# restaurants — PK restaurantId (`ov_<overtureId>` | `u_<uuid>`).
# gh5-index lists every restaurant in a geohash-5 cell for /restaurants/nearby.
resource "aws_dynamodb_table" "restaurants" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-restaurants"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "restaurantId"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "restaurantId"
    type = "S"
  }

  attribute {
    name = "gh5"
    type = "S"
  }

  global_secondary_index {
    name            = "gh5-index"
    hash_key        = "gh5"
    projection_type = "ALL"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-restaurants" }))
}

# cells — one row per geohash-5 cell loaded from the tiles bucket, so nearby
# knows whether the cell is current against tiles/latest.json.
resource "aws_dynamodb_table" "cells" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-cells"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "gh5"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "gh5"
    type = "S"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-cells" }))
}

# dishes — PK dishId (deterministic from restaurantId + nameKey).
resource "aws_dynamodb_table" "dishes" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-dishes"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "dishId"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "dishId"
    type = "S"
  }

  attribute {
    name = "restaurantId"
    type = "S"
  }

  attribute {
    name = "nameKey"
    type = "S"
  }

  global_secondary_index {
    name            = "restaurant-index"
    hash_key        = "restaurantId"
    range_key       = "nameKey"
    projection_type = "ALL"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-dishes" }))
}

# visits — PK visitId. Listed per user and per restaurant, newest by visitedAt.
resource "aws_dynamodb_table" "visits" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-visits"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "visitId"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "visitId"
    type = "S"
  }

  attribute {
    name = "userId"
    type = "S"
  }

  attribute {
    name = "restaurantId"
    type = "S"
  }

  attribute {
    name = "visitedAt"
    type = "S"
  }

  global_secondary_index {
    name            = "user-index"
    hash_key        = "userId"
    range_key       = "visitedAt"
    projection_type = "ALL"
  }

  global_secondary_index {
    name            = "restaurant-index"
    hash_key        = "restaurantId"
    range_key       = "visitedAt"
    projection_type = "ALL"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-visits" }))
}

# user-scores — per-user rollup. targetKey is `R#<restaurantId>` | `D#<dishId>`.
# target-index feeds the global rollup in `scores`.
resource "aws_dynamodb_table" "user_scores" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-user-scores"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "userId"
  range_key                   = "targetKey"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "userId"
    type = "S"
  }

  attribute {
    name = "targetKey"
    type = "S"
  }

  global_secondary_index {
    name            = "target-index"
    hash_key        = "targetKey"
    range_key       = "userId"
    projection_type = "ALL"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-user-scores" }))
}

# scores — global rollup per targetKey (mean of per-user means, bayes).
resource "aws_dynamodb_table" "scores" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-scores"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "targetKey"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "targetKey"
    type = "S"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-scores" }))
}

# groups — PK groupId. memberIds (includes owner) lives on the row; see PLAN-2.md.
resource "aws_dynamodb_table" "groups" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-groups"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "groupId"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "groupId"
    type = "S"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-groups" }))
}

# group-members — one row per membership, for "my groups".
resource "aws_dynamodb_table" "group_members" {
  deletion_protection_enabled = true
  name                        = "${var.app_name}-group-members"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "userId"
  range_key                   = "groupId"

  server_side_encryption {
    enabled = false
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "userId"
    type = "S"
  }

  attribute {
    name = "groupId"
    type = "S"
  }

  tags = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-group-members" }))
}
