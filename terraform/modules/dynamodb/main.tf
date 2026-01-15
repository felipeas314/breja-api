locals {
  # Combine hash_key, range_key, and GSI keys into attribute definitions
  base_attributes = concat(
    [{ name = var.hash_key, type = var.hash_key_type }],
    var.range_key != null ? [{ name = var.range_key, type = var.range_key_type }] : []
  )

  gsi_attributes = flatten([
    for gsi in var.gsi : concat(
      [{ name = gsi.hash_key, type = gsi.hash_key_type }],
      gsi.range_key != null ? [{ name = gsi.range_key, type = gsi.range_key_type }] : []
    )
  ])

  # Remove duplicates by creating a map keyed by attribute name
  all_attributes_map = { for attr in concat(local.base_attributes, local.gsi_attributes) : attr.name => attr }
  all_attributes     = values(local.all_attributes_map)
}

resource "aws_dynamodb_table" "this" {
  name         = var.table_name
  billing_mode = var.billing_mode
  hash_key     = var.hash_key
  range_key    = var.range_key

  dynamic "attribute" {
    for_each = local.all_attributes
    content {
      name = attribute.value.name
      type = attribute.value.type
    }
  }

  dynamic "global_secondary_index" {
    for_each = var.gsi
    content {
      name            = global_secondary_index.value.name
      hash_key        = global_secondary_index.value.hash_key
      range_key       = global_secondary_index.value.range_key
      projection_type = global_secondary_index.value.projection_type
    }
  }

  tags = var.tags
}
