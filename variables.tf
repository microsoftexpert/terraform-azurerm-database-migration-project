variable "name" {
  type        = string
  description = <<-EOT
    THE PROVIDER'S CHECK IS `validate.ProjectName`, AND IT HIDES A MINIMUM LENGTH. The regex is
    `^^[a-zA-Z0-9][a-zA-Z0-9\-_.]+$*$` - the doubled anchors and the `$*` are a mistake in the provider
    that happens to be harmless, and what remains is one leading alphanumeric followed by ONE OR MORE
    further characters. **So a one-character name is rejected, and the provider's own error message never
    says so** - it lists only the character rules, which makes a length problem read as a character
    problem. There is no maximum length at all.

    `validate.ProjectName` AND `validate.ServiceName` ARE BYTE-IDENTICAL in the provider - same regex,
    same message, two functions. So the rule above is the same one `service_name` carries, and a name
    legal for one is legal for the other.

    Force-new. A project records what is being migrated from and to; it does not hold credentials.

    The project's name. Required and force-new.

    Name it after what is being moved — `proj-crm-db` — since a single migration service usually
    carries several projects, one per database or per wave.
  EOT

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "name must not be empty."
  }

  validation {
    condition     = length(trimspace(var.name)) >= 2
    error_message = "name must be at least 2 characters. The provider's regex requires a leading alphanumeric plus one or more further characters, so a single character is refused - but ITS error message lists only the legal characters, so a one-character name reads as a character problem rather than a length one. Mirrored here to say what is actually wrong."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9._-]+$", trimspace(var.name)))
    error_message = "name must start with a letter or digit and may then contain letters, digits, underscores, dashes and periods - the provider's own rule. The provider imposes no maximum length."
  }

  validation {
    condition     = !startswith(var.name, "/subscriptions/")
    error_message = "name must be the bare NAME, not an Azure Resource ID."
  }
}

variable "service_name" {
  type        = string
  description = <<-EOT
    The NAME of the parent migration service, not its Resource ID - this resource takes a name where much
    of the provider takes an ID. Wire it from the service module's `name` output:

    ```hcl
    service_name = module.dms.name
    ```

    It is checked with `validate.ServiceName`, which is byte-identical to the project's own name
    validator and therefore carries the same undocumented two-character minimum described above.

    Force-new. A project belongs to one service for its whole life; moving it means recreating it, and
    recreating the service means recreating every project under it.

    The migration service this project belongs to. Required and force-new.

    IT TAKES A NAME, NOT A RESOURCE ID — which is unusual in this provider and easy to get wrong,
    because a Resource ID is also a non-empty string and no validation here can tell them apart. Wire it from
    the service module's `name` output:

    ```hcl
    service_name        = module.dms.name
    resource_group_name = module.dms.resource_group_name
    ```

    Reading it from the service module also creates the dependency edge, so Terraform provisions the
    service before declaring projects on it.
  EOT

  validation {
    condition     = length(trimspace(var.service_name)) > 0
    error_message = "service_name must not be empty."
  }

  # A Resource ID passed here is the likely mistake, and it IS detectable even though a name is free-form.
  validation {
    condition     = !can(regex("^/subscriptions/", var.service_name))
    error_message = "service_name looks like an ARM Resource ID. This argument takes the service's NAME — use the service module's `name` output, not its `id`."
  }
}

variable "resource_group_name" {
  type        = string
  description = <<-EOT
    It must be the group holding the migration SERVICE. A project is a child record of the service and
    cannot live anywhere else, so this argument follows the service rather than the databases being
    migrated.

    Force-new, via `commonschema.ResourceGroupName()` - the flag lives in the helper, so a `ForceNew:
    true` grep of the provider's resource file does not show it.

    The resource group. Required and force-new.

    This module does not create the resource group. Per this module suite's ownership convention a leaf
    module accepts it as a reference.
  EOT

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }

  validation {
    condition     = length(var.resource_group_name) <= 90 && !endswith(var.resource_group_name, ".")
    error_message = "resource_group_name must be at most 90 characters and may not end with a period (Azure's own rules for a resource group name)."
  }

  validation {
    condition     = !startswith(var.resource_group_name, "/subscriptions/")
    error_message = "resource_group_name must be the group's NAME, not its Resource ID."
  }
}

variable "location" {
  type        = string
  description = <<-EOT
    IT MUST MATCH THE SERVICE'S REGION. A project is a child of the migration service, and the two are
    not independently placeable, so this is really an echo of the service's own `location` rather than a
    choice. Wire it from the service module rather than typing it twice.

    Both the canonical form ("eastus2") and the display form ("East US 2") are accepted, because the
    provider normalises before comparing. Force-new.

    The Azure region. Required and force-new.

    It should match the migration service's region. Nothing here can check that — the service is a
    separate resource in a separate module — and a mismatch fails at apply.

    So wire both from the same place: `location = module.dms.location`.
  EOT

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }

  validation {
    condition     = !can(regex("/", var.location))
    error_message = "location must be a region name such as \"eastus2\" or \"East US 2\", not a Resource ID or a path. A value containing \"/\" is never a region. Both the canonical and the display form are accepted, because the provider normalises them."
  }
}

variable "source_platform" {
  type        = string
  description = <<-EOT
    THE SERVICE THIS MODULE CREATES IS AZURE DATABASE MIGRATION SERVICE (CLASSIC), AND ITS SQL SERVER
    SCENARIOS ARE ALREADY RETIRED. Microsoft: "After August 1, 2023, you can't create new Database
    Migration Service (classic) resources for SQL Server scenarios from Azure portal. The service is
    retired from March 15, 2026 for all customers." The resource is
    `Microsoft.DataMigration/services` with its kind fixed to `Cloud` - that is the classic service, not
    the current Database Migration Service, which is a different ARM type this provider does not expose.

    WHAT THAT MEANS IN PRACTICE. If you are migrating to Azure SQL Database, Azure SQL Managed Instance
    or SQL Server on a VM, this module is not the way to do it and a create is likely to be refused
    outright. The MySQL, PostgreSQL and MongoDB paths are not covered by that notice, and nothing this
    module can see tells it which case you are in.

    NEITHER TERRAFORM NOR THE PROVIDER WILL WARN YOU. The provider marks this resource `deprecated =
    false` in its schema and carries no deprecation string, so a plan looks entirely ordinary. See `targets_a_retired_scenario`, which reports the platform pair rather than
    refusing it - deliberately, because the people affected are the ones who most need `terraform
    destroy` to keep working.

    THIS ARGUMENT IS WHERE THE RETIREMENT BITES. `SQL` here, with `SQLDB` or `SQLMI` as the target, is the
    SQL Server scenario Microsoft retired on 15 March 2026 and stopped allowing new classic resources for
    on 1 August 2023. `MongoDb`, `MySQL` and `PostgreSql` are not covered by that notice.

    THIS MODULE DOES NOT REFUSE THE RETIRED PAIR, AND THAT IS DELIBERATE. Anyone holding one of these
    projects needs `terraform destroy` to keep working, because destroying it is how they finish moving
    off the classic service - and a failed `validation {}` blocks a destroy exactly as it blocks a
    create. Refusing here would strand the people the retirement affects. It is reported instead.

    `Unknown` is a real member of the provider's set and is almost never what you want; see
    `has_unknown_platform`. Force-new - a project cannot be repointed at a different platform.

    What kind of database is being migrated FROM. Required and force-new.

    One of `MongoDb`, `MySQL`, `PostgreSql`, `SQL`, `Unknown`.

    `Unknown` IS A LEGAL VALUE and is almost never what you want. It is accepted because the provider
    documents it, and this module reports it through `has_unknown_platform` rather than rejecting it — but a
    project that does not say what it is migrating from is an incomplete description of a migration.

    `SQL` means SQL Server, including an on-premises instance. It is the source for both the `SQLDB` and
    `SQLMI` targets.
  EOT

  validation {
    condition = contains([
      "MongoDb",
      "MySQL",
      "PostgreSql",
      "SQL",
      "Unknown",
    ], var.source_platform)
    error_message = "source_platform must be MongoDb, MySQL, PostgreSql, SQL or Unknown. Note SQL means SQL Server; Unknown is legal and is almost never what you want."
  }

  validation {
    condition     = var.source_platform == lower(var.source_platform) ? !contains(["sql", "mysql", "mongodb", "postgresql"], var.source_platform) : true
    error_message = "source_platform is matched case-SENSITIVELY by the provider, and the spellings are MongoDb, MySQL, PostgreSql, SQL and Unknown - note the lower-case 'b' in MongoDb and the lower-case 'ql' in PostgreSql, both of which are easy to normalise by hand into a value the provider refuses."
  }
}

variable "target_platform" {
  type        = string
  description = <<-EOT
    THE TARGET SET IS NOT THE MIRROR OF THE SOURCE SET, and reading one does not tell you the other. The
    provider accepts `AzureDbForMySql`, `AzureDbForPostgreSql`, `MongoDb`, `SQLDB`, `SQLMI` and `Unknown`
    here, against `MongoDb`, `MySQL`, `PostgreSql`, `SQL` and `Unknown` on the source. So the names differ
    on both sides of the same migration - a MySQL source targets `AzureDbForMySql`, and a SQL source
    targets `SQLDB` or `SQLMI`, neither of which is spelled `SQL`.

    `SQLDB` AND `SQLMI` ARE THE RETIRED TARGETS. Together with `SQL` as the source they form the SQL
    Server scenario Microsoft retired on 15 March 2026. Reported through `targets_a_retired_scenario`
    rather than refused, so that a destroy still works for whoever holds one.

    Force-new, and there is no cross-field check in the provider: an incoherent pair such as a MySQL
    source with a `SQLMI` target is accepted at plan and fails at the service. This module does not
    enforce a compatibility matrix either, because Microsoft's supported-scenario table changes and a
    stale matrix baked into a module is worse than a pointer to the source of truth.

    What kind of Azure database is being migrated TO. Required and force-new.

    One of `AzureDbForMySql`, `AzureDbForPostgreSql`, `MongoDb`, `SQLDB`, `SQLMI`, `Unknown`.

    `Unknown` is legal here too, with the same caveat.

    **`SQLDB` is Azure SQL Database; `SQLMI` is Azure SQL Managed Instance.** They are different targets
    with different capabilities, and the choice is usually made by how much of the source's surface — SQL
    Agent jobs, cross-database queries, CLR — the workload depends on. That is an architecture decision, not
    a Terraform one.

    **THE TWO PLATFORMS MUST DESCRIBE A MIGRATION AZURE ACTUALLY SUPPORTS, and this module does not
    check the pairing.** The provider publishes no compatibility matrix, so validating each value against its
    own list is as far as this module can honestly go — inventing a pairing rule would risk rejecting a
    combination the service accepts. `migration_path` is emitted so the pair is reviewable in one string.
  EOT

  validation {
    condition = contains([
      "AzureDbForMySql",
      "AzureDbForPostgreSql",
      "MongoDb",
      "SQLDB",
      "SQLMI",
      "Unknown",
    ], var.target_platform)
    error_message = "target_platform must be AzureDbForMySql, AzureDbForPostgreSql, MongoDb, SQLDB, SQLMI or Unknown. SQLDB is Azure SQL Database and SQLMI is Azure SQL Managed Instance."
  }

  validation {
    condition     = var.target_platform == lower(var.target_platform) ? !contains(["sqldb", "sqlmi", "mongodb", "azuredbformysql", "azuredbforpostgresql"], var.target_platform) : true
    error_message = "target_platform is matched case-SENSITIVELY, and the spellings are AzureDbForMySql, AzureDbForPostgreSql, MongoDb, SQLDB, SQLMI and Unknown. Note that SQLDB and SQLMI are fully upper-case while AzureDbForMySql is not, so there is no single convention to apply from memory."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = <<-EOT
    Tags to apply to the migration project.

    TAGS ARE THE ONLY PROPERTY OF THIS RESOURCE THAT UPDATES IN PLACE - every other argument is
    force-new, including both platforms, so a project cannot be repointed and cannot be moved.

    A PROJECT IS FREE; ITS PARENT SERVICE IS NOT. Tagging the project is still worth doing, because the
    project is what records WHAT was being migrated, and that is the context someone needs when they find
    the parent service still running and billing months later.

    Azure's own limits are checked below; the provider enforces none of them.
  EOT

  validation {
    condition     = length(var.tags) <= 50
    error_message = "tags may contain at most 50 entries - an Azure limit that the provider does not enforce, so without this check a 51st tag is accepted at plan and refused by the API."
  }

  validation {
    condition     = alltrue([for k, v in var.tags : length(k) >= 1 && length(k) <= 512 && length(v) <= 256])
    error_message = "each tag NAME must be 1 to 512 characters and each tag VALUE at most 256 - Azure's limits, which the provider does not check. The two are different numbers, which is the part people get wrong."
  }

  validation {
    condition     = alltrue([for k, v in var.tags : !can(regex("[<>%&?/]", k)) && !strcontains(k, "\\")])
    error_message = "a tag NAME may not contain any of < > % & \\ ? / - an Azure limit on names only. Tag VALUES accept any character."
  }
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<-EOT
    Optional operation timeouts as Go duration strings, for example "45m". Omit for the provider's
    defaults, which are create 30m, read 5m, update 30m and delete 30m - the same four on both resources
    in this family.

    RAISE `create` RATHER THAN LOWERING IT. A project is a metadata record and is created in seconds - unlike its parent
    service, which attaches compute to a virtual network and is one of the slower control-plane
    operations in Azure. The identical defaults on the two resources are the provider being uniform,
    not a statement about how long either takes.

    OBJECT-TYPE CONVERSION SILENTLY DISCARDS UNKNOWN KEYS. A misspelled key produces no error at
    `validate`, none at `plan`, and no trace in the value the provider receives - the provider default
    then applies as though nothing had been set.
  EOT

  validation {
    condition = var.timeouts == null ? true : length([
      for v in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      v if v != null && !can(regex("^[0-9]+(ns|us|ms|s|m|h)([0-9]+(ns|us|ms|s|m|h))*$", trimspace(v)))
    ]) == 0
    error_message = "each timeout must be a Go duration such as \"30s\", \"45m\" or \"1h30m\". Anchored at both ends: a pattern testing only the final character accepts values like \"abcm\"."
  }

  validation {
    condition = var.timeouts == null ? true : length([
      for v in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      v if v != null && can(regex("^0+(ns|us|ms|s|m|h)?$", trimspace(v)))
    ]) == 0
    error_message = "a timeout of zero aborts the operation immediately - it does not disable the limit and does not fall back to the provider default. Omit the key instead."
  }
}
