output "id" {
  value       = azurerm_database_migration_project.this.id
  description = "The project's Resource ID, under its service's path."
}

output "name" {
  value       = azurerm_database_migration_project.this.name
  description = "The project's name. Force-new."
}

output "service_name" {
  value       = azurerm_database_migration_project.this.service_name
  description = "The migration service this project belongs to, by name. Force-new."
}

output "resource_group_name" {
  value       = azurerm_database_migration_project.this.resource_group_name
  description = "The resource group. Force-new."
}

output "location" {
  value       = azurerm_database_migration_project.this.location
  description = "The region. Force-new — and it must match the migration service's, which nothing here can check."
}

output "source_platform" {
  value       = azurerm_database_migration_project.this.source_platform
  description = "What is being migrated from. Force-new."
}

output "target_platform" {
  value       = azurerm_database_migration_project.this.target_platform
  description = "What is being migrated to. Force-new. `SQLDB` is Azure SQL Database; `SQLMI` is Azure SQL Managed Instance."
}

output "migration_path" {
  value       = format("%s -> %s", azurerm_database_migration_project.this.source_platform, azurerm_database_migration_project.this.target_platform)
  description = "The source and target platforms as one readable string, for example `SQL -> SQLMI`. Emitted as a pair because that is what a review actually reads, and because this module cannot check that the pairing describes a migration Azure supports — the provider publishes no compatibility matrix, so surfacing the pair beats inventing a rule."
}

output "has_unknown_platform" {
  value       = azurerm_database_migration_project.this.source_platform == "Unknown" || azurerm_database_migration_project.this.target_platform == "Unknown"
  description = "Derived, and worth asserting `false`: whether either platform is `Unknown`. The provider documents `Unknown` as legal so this module accepts it, but a project that does not say what it is migrating from or to is an incomplete description of a migration."
}

output "performs_no_migration_itself" {
  value       = true
  description = "Always true. A project records what you intend to move; it does not move it. Starting and monitoring the migration happens outside Terraform, so a clean apply says nothing about whether any data has moved."
}

output "targets_a_retired_scenario" {
  value = (
    azurerm_database_migration_project.this.source_platform == "SQL" &&
    contains(["SQLDB", "SQLMI"], azurerm_database_migration_project.this.target_platform)
  )
  description = <<-EOT
    Derived. Whether this project's platform pair is one of the SQL Server
    scenarios Microsoft has RETIRED.

    Azure Database Migration Service (classic) stopped accepting new resources
    for SQL Server scenarios on 1 August 2023, and Microsoft retired those
    scenarios on 15 March 2026. A source of `SQL` with a target of `SQLDB` or
    `SQLMI` is exactly that combination.

    THE PROVIDER FLAGS NONE OF THIS. Both resources in this family carry
    `deprecated = false` in the schema and no deprecation string in the
    provider's source, so a plan looks entirely ordinary and a create that will
    be refused is indistinguishable from one that will succeed.

    THIS IS REPORTED RATHER THAN REFUSED, DELIBERATELY. A failed `validation {}`
    blocks `terraform destroy` as surely as it blocks a create - and the people
    holding a retired SQL project are precisely the people who need the destroy
    to work, because tearing it down is how they finish moving to the current
    Database Migration Service. Refusing here would strand them.

    False does not mean supported. The MySQL, PostgreSQL and MongoDB paths are
    not covered by the notice above, but Microsoft's supported-scenario table
    changes and this module deliberately does not restate it.
  EOT
}
