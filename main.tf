# An Azure Database Migration project: a declaration of what is being migrated, from what kind of source to
# what kind of Azure target, on a given migration service.
#
# Standalone, per this module suite's single-primary-resource convention.
#
# `service_name` takes a NAME, not a Resource ID — unusual in this provider. See variables.tf.
#
# EVERY ARGUMENT IS FORCE-NEW EXCEPT `tags`. A project is a description of an intended migration, so
# there is nothing in it to edit: you delete it and declare a different one.
#
# AND CREATING A PROJECT MIGRATES NOTHING. Starting the migration happens outside Terraform.
resource "azurerm_database_migration_project" "this" {
  name                = var.name
  service_name        = var.service_name
  resource_group_name = var.resource_group_name
  location            = var.location

  # Each validated against its own list. The PAIRING is not checked — the provider publishes no
  # compatibility matrix. See variables.tf.
  source_platform = var.source_platform
  target_platform = var.target_platform

  tags = var.tags

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
