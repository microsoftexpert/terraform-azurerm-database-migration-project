# ☁️ Azure ****Database Migration Project**** Terraform Module

> Declares what is being migrated — from what kind of source, to what kind of Azure target — on a given migration service (`azurerm_database_migration_project`). Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![Provider](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](https://github.com/microsoftexpert/terraform-azurerm-database-migration-project)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](https://github.com/microsoftexpert/terraform-azurerm-database-migration-project)
[![Resources](https://img.shields.io/badge/1%20resource%20%2F%207%20inputs-2E7D32)](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/database_migration_project)
[![Caveat](https://img.shields.io/badge/service_name%20is%20a%20NAME%2C%20not%20a%20Resource%20ID-B00020)](#-design-principles)


> ### ⚠️ Read this before adopting: the SQL Server scenarios of this service are RETIRED
>
> This module manages **Azure Database Migration Service (classic)** —
> `Microsoft.DataMigration/services`, with its kind fixed to `Cloud`. Microsoft:
>
> | Milestone | Date |
> |---|---|
> | New classic resources blocked for **SQL Server scenarios** | **1 August 2023** |
> | Those scenarios **retired** | **15 March 2026** |
>
> If you are migrating to Azure SQL Database, Azure SQL Managed Instance or SQL Server on a VM, this
> is not the service to use and a create is likely to be refused. The current Database Migration
> Service is a **different ARM resource type** that this provider does not expose.
>
> The MySQL, PostgreSQL and MongoDB platform values are **not** covered by that notice, which is why
> this module is not marked deprecated and why nothing here refuses a retired platform pair.
>
> 🔴 **Neither Terraform nor the provider will warn you.** The resource carries
> `deprecated = false` in the provider schema and no deprecation string in its source, so a plan for
> a retired scenario looks exactly like one that will succeed. The project module reports the pair
> through `targets_a_retired_scenario` rather than refusing it — deliberately, because a failed
> `validation {}` blocks `terraform destroy` too, and tearing these down is how you migrate off them.

## 🧩 Overview

- 📋 **A declaration of an intended migration:** a source platform type, a target platform type, and the
  service that will do the work.
- ⚠️ **`service_name` takes a NAME, not a Resource ID** — unusual in this provider. This module rejects
  anything that looks like a Resource ID, because that is the likely mistake.
- 🔴 **Creating a project migrates nothing.** It records intent; the migration is started outside
  Terraform.
- ⚠️ **Every argument is force-new except `tags`.** A project is a description, so there is nothing in it to
  edit.
- ℹ️ **`Unknown` is a legal value for both platforms** and is almost never what you want — reported, not
  rejected.
- ⚠️ **The source/target pairing is not validated.** The provider publishes no compatibility matrix.
- 🔒 **No credentials.** A project records platform *types*, not connection details.

> 💡 **Why it matters:** A project is the cheapest resource in this pair and the one that records the actual decision:
what is moving, and where to. Everything it can get wrong is a description that does not match reality, which
no plan can detect.

## ❤️ Support this project

If this module saves you time, please consider supporting its continued development:

- ⭐ **Star** the repository on GitHub.
- 🤝 Connect on **LinkedIn**: [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee**: [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  rg["terraform-azurerm-resource-group"]
  vnet["terraform-azurerm-virtual-network, supplying the subnet the service joins"]
  svc["terraform-azurerm-database-migration-service"]
  proj["terraform-azurerm-database-migration-project"]
  src["a source database, on-premises or in another cloud, that this suite does not manage"]
  tgt["a target: terraform-azurerm-mssql-database, postgresql-flexible-server, mysql-flexible-server or cosmosdb-account"]
  temporary["BOTH RESOURCES ARE MEANT TO BE TEMPORARY. A migration service is billed while it exists and does nothing once the migration is done - so the intended lifecycle ends in a destroy, which is unusual for infrastructure."]
  nowork["AND NEITHER RESOURCE PERFORMS A MIGRATION. Terraform creates the service and the project; the actual migration run is started outside Terraform and is invisible to any plan."]

  rg -->|"name, location"| svc
  vnet -->|"subnet_id"| svc
  svc -->|"name, NOT id"| proj
  src -->|"source_platform describes it"| proj
  proj -->|"target_platform describes it"| tgt
  svc -->|"lifecycle"| temporary
  proj -->|"capability"| nowork

  classDef mine fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#001f3f,color:#fff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b1b1b;
  class svc,proj mine;
  class temporary,nowork keystone;
  class rg,vnet,src,tgt sib;
```

## 🧬 What this module builds

```mermaid
flowchart TB
  parent["service_name, required and force-new - and note it is a NAME, not a Resource ID, which is unusual in this provider and easy to get wrong because a Resource ID is also a non-empty string"]
  loc["name, resource_group_name and location: also all force-new, and the location should match the service's"]
  srcp["source_platform: MongoDb, MySQL, PostgreSql, SQL or Unknown"]
  tgtp["target_platform: AzureDbForMySql, AzureDbForPostgreSql, MongoDb, SQLDB, SQLMI or Unknown"]
  unknown["AND Unknown IS A LEGAL VALUE FOR BOTH. It is validated because the provider documents it, and it is almost never what you want - so this module reports it as an incomplete migration path rather than rejecting it."]
  pairing["the two platforms also have to describe a migration Azure actually supports, and the provider publishes no compatibility matrix - so this module validates each value against its own list and declines to invent a pairing rule it cannot source"]
  everything["EVERY ARGUMENT IS FORCE-NEW EXCEPT tags. A project is a description of an intended migration, so there is nothing in it to edit: you delete it and declare a different one."]
  nowork["AND CREATING A PROJECT MIGRATES NOTHING. It records what you intend to move and from where; starting the migration happens outside Terraform entirely."]
  this["azurerm_database_migration_project.this"]
  outputs["id, name, service_name, location, source_platform, target_platform, migration_path, has_unknown_platform, performs_no_migration_itself"]

  parent -->|"parent, by name"| this
  loc -->|"identity"| this
  srcp -->|"validated"| unknown
  tgtp -->|"validated"| unknown
  unknown -->|"reported"| this
  pairing -->|"documented"| this
  everything -->|"lifecycle"| this
  nowork -->|"scope"| this
  this -->|"exports"| outputs

  classDef mine fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#001f3f,color:#fff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b1b1b;
  class this mine;
  class unknown,nowork keystone;
  class parent,loc,srcp,tgtp,pairing,everything,outputs sib;
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_database_migration_project.this` | 1 | The keystone. **Only `tags` updates in place.** |
| `timeouts` block | 0..1 | All four operations exist. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Azure resource provider | **`Microsoft.DataMigration/services/projects`** |
| Provider block | **None in this module.** The caller configures `provider "azurerm"`, including the mandatory `features {}` block, and supplies authentication. |

**Schema notes that bite** — confirmed against the live provider schema and its documentation:

- ⚠️ **`service_name` takes a NAME, not a Resource ID.** A Resource ID is also a non-empty string, so
  this module rejects anything starting `/subscriptions/` — the probable mistake.
- ⚠️ **Every argument is force-new except `tags`.**
- ⚠️ **`location` must match the migration service's**, and nothing here can check it.
- ℹ️ **`Unknown` is legal for both platforms.**
- ⚠️ **The pairing is not validated** — no published compatibility matrix.
- ℹ️ **`SQLDB` is Azure SQL Database; `SQLMI` is Azure SQL Managed Instance.**
- ℹ️ **The ARM type is `Microsoft.DataMigration/services/projects`.**
- **`lifecycle` is not valid inside a `module` block**, so a caller cannot add `prevent_destroy`.

## 🔑 Required Azure RBAC Roles / Permissions

| Operation | Role | Scope |
|---|---|---|
| Creating, updating or deleting the project | **Contributor** | the resource group, or the migration service |
| Reading it | **Reader** | the same scope |

> 🔒 **No credentials, and no permissions on the source or target databases.** A project records platform
> types only — the credentials that actually reach those databases are supplied when the migration is
> started, outside Terraform (example 2).

## Azure Prerequisites

- **The migration service exists**, in the same region and resource group (example 3).
- **A decision about the source and target platforms** — and a check that Azure supports that pairing, which
  no plan can make (example 5).

## 📁 Module Structure

```
terraform-azurerm-database-migration-project/
├── providers.tf   # required_version + the pinned azurerm provider. No provider block.
├── variables.tf   # name, service_name, resource_group_name, location,
#                  # source_platform, target_platform, tags, timeouts
├── main.tf        # a single resource
├── outputs.tf     # id first, then the resource's fields, then the derived review flags
├── README.md      # this document
├── SCOPE.md       # the cross-module contract
├── LICENSE        # MIT
└── .gitignore
```

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "proj" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-database-migration-project.git?ref=v1.0.0"

  name = "proj-crm"

  # ⚠️ A NAME, not a Resource ID. All three from the service module, so they
  # cannot drift. See examples 3 and 4.
  service_name        = module.dms.name
  resource_group_name = module.dms.resource_group_name
  location            = module.dms.location

  # SQL means SQL Server; SQLMI is Azure SQL Managed Instance. See example 5.
  source_platform = "SQL"
  target_platform = "SQLMI"

  tags = { migration = "CRM-2026Q3" }
}
```

> ℹ️ The caller configures the provider, its authentication, and the mandatory `features {}` block. This module declares none of them.

> ⚠️ Read example 3 first — `service_name` is a name, and passing a Resource ID is the mistake this module exists to catch early.

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `name` | `string` | caller — force-new |
| `service_name` | `string` | `terraform-azurerm-database-migration-service` → **`name`** |
| `resource_group_name` / `location` | `string` | the service module's outputs, so both match |
| `source_platform` | `string` | caller — five values, force-new |
| `target_platform` | `string` | caller — six values, force-new |
| `tags` | `map(string)` | caller — the only in-place edit |
| `timeouts` | `object(...)` | caller — all four operations exist |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | The Resource ID. | review, imports |
| `name` / `service_name` / `resource_group_name` / `location` | Identity. All force-new. | review |
| `source_platform` / `target_platform` | The platforms. Force-new. | review |
| `migration_path` | The pair as one readable string. | **migration review** |
| `has_unknown_platform` | Derived — **assert `false`**. | review |
| `performs_no_migration_itself` | Always `true`. | review |

> No secret is accepted and none is emitted.

## 📚 Example Library

<details><summary><strong>1 · What a project is, and what it is not</strong></summary>

```text
A project RECORDS:   the migration service that will do the work
                     what kind of database you are moving FROM
                     what kind of Azure database you are moving TO

A project DOES NOT:  connect to anything
                     hold credentials
                     migrate any data
```

> 🔴 **Creating a project migrates nothing.** It is a declaration of intent — the actual migration run is
started, monitored and completed outside Terraform, and no plan can see it.

> ℹ️ **Which explains why every argument is force-new except `tags`.** There is nothing in a description to
edit: if the description was wrong, you delete it and declare a different one.

> ✅ The module emits the fact as a constant, matching the service module:

```hcl
output "does_it_migrate" { value = module.proj.performs_no_migration_itself } # always true
```

> 💡 **A service usually carries several projects** — one per database or per migration wave — so this is
the resource you `for_each` (example 7).
</details>

<details><summary><strong>2 · 🔒 It records platform TYPES, not connections</strong></summary>

```hcl
source_platform = "SQL"   # "a SQL Server", not "this SQL Server"
target_platform = "SQLMI" # "an Azure SQL Managed Instance", not "that one"
```

> ℹ️ **Neither field names an actual database.** There is no server name, no connection string and no
credential anywhere in this module — only the *kind* of thing at each end.

> ✅ **Which is unusually clean:** nothing in this module's state is sensitive, and the credential handling
belongs entirely to whoever starts the migration.

> ⚠️ **And it means Terraform cannot verify the migration is possible.** A project can describe a perfectly
plausible `SQL -> SQLMI` migration between two databases that cannot reach each other, and everything here
will look correct.

> 💡 So read `migration_path` as a statement of intent to be checked by a human, not a validated fact
(example 5).
</details>

<details><summary><strong>3 · ⚠️ `service_name` is a NAME — and this module catches the likely mistake</strong></summary>

```hcl
# ✅ Correct.
service_name        = module.dms.name
resource_group_name = module.dms.resource_group_name
location            = module.dms.location
```

```hcl
# ❌ Rejected at plan time.
service_name = module.dms.id
```

```text
Error: Invalid value for variable

  service_name looks like an ARM Resource ID. This argument takes the service's NAME —
  use the service module's `name` output, not its `id`.
```

> ℹ️ **Most of this provider passes Resource IDs between modules**, so a name-taking argument is easy to get
wrong — and because a name is free-form, no validation can confirm a given name is *right*.

> ✅ **But the specific wrong thing a caller is likely to pass IS detectable.** So this module rejects anything
starting `/subscriptions/`. Catching the probable mistake beats catching nothing.

> ⚠️ **`location` and `resource_group_name` must also match the service's**, and nothing across modules can
check that. Wiring all three from the service module keeps them consistent and creates the dependency edge, so
Terraform provisions the service first.

> 💡 That is the whole reason the service module emits `resource_group_name` and `location` at all — they
exist to be passed here.
</details>

<details><summary><strong>4 · ⚠️ Everything is force-new except `tags`</strong></summary>

```text
Force-new:  name  service_name  resource_group_name  location
            source_platform  target_platform
Updatable:  tags
```

> ℹ️ **This is proportionate to what a project is.** A description of an intended migration has nothing worth
editing — change the description and it is a different migration.

> ⚠️ **The consequence to know is that a project is disposable and cheap.** Deleting and recreating one costs
nothing except the loss of whatever migration state the service held for it, which matters only mid-run.

> 🔴 **And a project is destroyed if its SERVICE is replaced**, because it lives under the service's Resource
ID — so changing the service's `sku_name` or `subnet_id` takes every project with it.

> 💡 **So settle the service's configuration first**, then declare projects on it. The reverse order means
re-declaring the projects.
</details>

<details><summary><strong>5 · The platform pair — validated individually, not as a pair</strong></summary>

```hcl
source_platform = "SQL"   # MongoDb | MySQL | PostgreSql | SQL | Unknown
target_platform = "SQLMI" # AzureDbForMySql | AzureDbForPostgreSql | MongoDb | SQLDB | SQLMI | Unknown
```

```text
Error: Invalid value for variable

  source_platform must be MongoDb, MySQL, PostgreSql, SQL or Unknown. Note SQL means
  SQL Server; Unknown is legal and is almost never what you want.
```

> ✅ **Each value is checked against its own documented list**, so a typo or an invented platform fails at
plan.

> ⚠️ **The PAIRING is not checked, deliberately.** The provider publishes no compatibility matrix, so a rule
here would be invented — and might reject a migration Azure actually supports. This module validates what it
can source and declines to guess the rest.

> ✅ **Instead it surfaces the pair as one readable string**, because that is what a review actually reads:

```hcl
output "path" { value = module.proj.migration_path } # "SQL -> SQLMI"
```

> ℹ️ **`SQLDB` is Azure SQL Database; `SQLMI` is Azure SQL Managed Instance.** The choice between them is
usually driven by how much of the source's surface — SQL Agent jobs, cross-database queries, CLR — the
workload depends on. That is an architecture decision, and not one a module should make.

> ℹ️ **`SQL` means SQL Server**, including an on-premises instance, and it is the source for both SQL targets.
</details>

<details><summary><strong>6 · ⚠️ `Unknown` is legal, and reported rather than rejected</strong></summary>

```hcl
source_platform = "Unknown" # legal. Almost never what you want.
```

> ℹ️ **The provider documents `Unknown` for both platforms**, so this module accepts it — rejecting a
documented value would refuse valid input, which is the same stance this suite takes elsewhere.

> ⚠️ **But a project that does not say what it is migrating from or to is an incomplete description**, and
that is worth surfacing:

```hcl
output "incomplete" { value = module.proj.has_unknown_platform } # assert false
```

> 💡 **Assert it `false` in CI.** `Unknown` in a real configuration is almost always a placeholder somebody
left behind rather than a considered choice — and because the field is force-new, correcting it means
recreating the project.

> ℹ️ The validation messages name `Unknown` explicitly as legal-but-unwanted, so a reader who hits the enum
error does not conclude it is forbidden.
</details>

<details><summary><strong>7 · Several projects on one service</strong></summary>

```hcl
locals {
  waves = {
    crm     = { source = "SQL", target = "SQLMI" }
    billing = { source = "SQL", target = "SQLMI" }
    catalog = { source = "PostgreSql", target = "AzureDbForPostgreSql" }
  }
}

module "proj" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-database-migration-project.git?ref=v1.0.0"
  for_each = local.waves

  name = "proj-${each.key}"

  service_name        = module.dms.name
  resource_group_name = module.dms.resource_group_name
  location            = module.dms.location

  source_platform = each.value.source
  target_platform = each.value.target
}
```

> ℹ️ **One project per database or per wave** is the normal shape, and a single service carries them all.

> ✅ **Mixed platforms on one service are fine** — the `catalog` wave above migrates PostgreSQL while the others
migrate SQL Server. The service is compute; the project describes the pairing.

> ✅ **A summary output is worth having**, since the pairings are what a review reads:

```hcl
output "paths" { value = { for k, m in module.proj : k => m.migration_path } }
```

> ⚠️ **Key by wave, not by index.** `for_each` keys are identity; keying by position means inserting a wave
recreates the ones after it.
</details>

<details><summary><strong>8 · Importing, and what a destroy removes</strong></summary>

```bash
terraform import 'module.proj.azurerm_database_migration_project.this' \
  "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-migration/providers/Microsoft.DataMigration/services/dms-crm-to-sqlmi-2026q3/projects/proj-crm"
```

> ℹ️ **The Resource ID contains both the service and the project**, so every force-new field except the
platforms is visible in it.

> ⚠️ **Restate both platforms exactly.** They are force-new, so a mismatch proposes recreating the project —
which is cheap unless a migration is mid-run.

**What a destroy removes**

```text
terraform destroy on this module:
  removes the project  ->  the service, other projects and both databases SURVIVE
                       ->  a migration in flight for THIS project is interrupted
                       ->  data already migrated to the target STAYS there
```

> ✅ **This is the safest destroy in the pair.** A project is a description; removing it removes nothing of
substance, and data already written to the target belongs to the target.

> ⚠️ **Unless a migration is running for it**, in which case the run is interrupted and an online migration
loses its replication position.

> 💡 To stop managing a project without deleting it, use `terraform state rm`.
</details>

<details><summary><strong>9 · What a review should assert</strong></summary>

```hcl
output "proj_review" {
  value = {
    id       = module.proj.id
    path     = module.proj.migration_path        # "SQL -> SQLMI"
    service  = module.proj.service_name
    unknown  = module.proj.has_unknown_platform  # ⚠️ assert false
    migrates = module.proj.performs_no_migration_itself # always true
  }
}
```

> ⚠️ **`unknown` is the assertion to encode.** A placeholder platform makes the project an incomplete
description, and because the field is force-new, fixing it recreates the resource (example 6).

> ✅ **`path` is the line a human should read**, because it is the one thing this module cannot validate: that
the pairing describes a migration Azure supports (example 5).

> ℹ️ **`migrates` is a constant**, matching the service module. The pair's most likely misunderstanding is
that applying it moves data.

> 💡 **What no output can tell you** is whether the migration has run or succeeded — which is also what tells
you whether the service can be deleted.
</details>

<details><summary><strong>10 · The offline proof gate</strong></summary>

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

> ✅ **What it proves:** `service_name` is not a Resource ID, both platforms are documented values, and the
identity fields are non-empty.

> 💡 **Proved by evaluating the conditions in `terraform console` inside the module**, which does fire
root-module variable validations — unlike `terraform validate` on a calling configuration. A Resource ID in
`service_name`, a `source_platform` of `Oracle` and a `target_platform` of `CosmosDb` all fire together.

> ⚠️ **What it cannot prove:** that the named service exists, that `location` matches it, that the pairing is
supported, or that any migration will work.

> ℹ️ **No cloud apply happens in this flow** — plan-only static analysis until a human applies from CI.
</details>

<details><summary><strong>11 · ⚠️ Where the real work is</strong></summary>

```text
Terraform gives you:      a project declared on a service, with a stated path

You still have to:        confirm Azure supports the pairing        (example 5)
                          supply credentials for both ends          (example 2)
                          confirm the source is reachable           (the service module)
                          start, monitor and complete the migration (example 1)
                          decide when the cutover happens
```

> ⚠️ **Everything in the second column happens after `terraform apply` and outside it.** A project is the
cheapest thing in the migration and the closest to pure documentation.

> 💡 **Which is precisely why the `migration_path` output exists.** The declaration in Terraform is the one
durable record of what somebody intended to move where, long after the migration service has been deleted and
the run logs have aged out.

> ✅ **So write the platforms deliberately, tag the project with its migration reference, and keep the
configuration** even after the service is gone — it is cheap history.

> ℹ️ The service module's example 11 covers the infrastructure-side preconditions; this one covers the
declaration side.
</details>

<details><summary><strong>12 · 🏗️ End-to-end composition</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

locals {
  common_tags = {
    migration    = "CRM-2026Q3"
    delete_after = "2026-10-31"
    owner        = "data-platform"
  }

  waves = {
    crm     = { source = "SQL", target = "SQLMI" }
    catalog = { source = "PostgreSql", target = "AzureDbForPostgreSql" }
  }
}

module "rg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-migration-2026q3"
  location = "eastus"
}

module "vnet" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-virtual-network.git?ref=v1.0.0"

  name                = "vnet-migration"
  resource_group_name = module.rg.name
  location            = module.rg.location
  address_space       = ["10.30.0.0/16"]

  subnets = {
    migration = { address_prefixes = ["10.30.9.0/27"] }
  }
}

# ── The service: temporary, and the resource that costs money ───────────
module "dms" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-database-migration-service.git?ref=v1.0.0"

  name                = "dms-crm-to-sqlmi-2026q3"
  resource_group_name = module.rg.name
  location            = module.rg.location
  subnet_id           = module.vnet.subnet_ids["migration"]
  sku_name            = "Premium_4vCores"

  tags = local.common_tags
}

# ── One project per wave. Mixed platforms are fine (example 7) ──────────
module "proj" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-database-migration-project.git?ref=v1.0.0"
  for_each = local.waves

  name = "proj-${each.key}"

  # ⚠️ NAME, not id — and all three from the service, so they cannot drift (example 3).
  service_name        = module.dms.name
  resource_group_name = module.dms.resource_group_name
  location            = module.dms.location

  source_platform = each.value.source
  target_platform = each.value.target

  # Azure does not inherit tags from a parent; a shared local keeps them consistent.
  tags = local.common_tags
}

output "migration_posture" {
  value = {
    # The durable record of what was intended to move where (example 11).
    paths = { for k, m in module.proj : k => m.migration_path }

    # ⚠️ Should be an empty list — an Unknown platform is a placeholder (example 6).
    incomplete = [for k, m in module.proj : k if m.has_unknown_platform]

    # Constants from the service, and the two lines that keep this honest.
    billed   = module.dms.billed_while_it_exists
    migrates = module.dms.performs_no_migration_itself
  }
}
```

> 🔒 What the composition gets right: all three identity fields wired from the service so they cannot drift,
a shared `locals.common_tags` because Azure inherits nothing from a parent, mixed platforms declared
explicitly per wave, `incomplete` asserted empty, and a `delete_after` tag on both resources because nothing
else records when the service should be gone.

> ⚠️ What no plan will tell you: whether Azure supports `PostgreSql -> AzureDbForPostgreSql` for your
specific versions, whether the credentials will authenticate, or whether any data has moved.

> 💡 `paths` is worth keeping in state long after the service is deleted — it is the cheapest record of what
this migration was for.
</details>


## 📥 Inputs

| Input | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — | **Required.** Force-new. |
| `service_name` | `string` | — | **Required.** Force-new. ⚠️ A **name**; a Resource ID is rejected. |
| `resource_group_name` / `location` | `string` | — | **Required.** Force-new. Must match the service's. |
| `source_platform` | `string` | — | **Required.** Five values, validated. Force-new. |
| `target_platform` | `string` | — | **Required.** Six values, validated. Force-new. |
| `tags` | `map(string)` | `{}` | Real Azure tags. **The only in-place edit.** |
| `timeouts` | `object(...)` | `null` | All four operations exist. |

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "service_name" {
  type = string
  # A name is free-form, so no check can confirm it is RIGHT — but the specific wrong thing a caller is likely
  # to pass is a Resource ID, and that IS detectable. See example 3.
  validation {
    condition     = length(trimspace(var.service_name)) > 0
    error_message = "service_name must not be empty."
  }
  validation {
    condition     = !can(regex("^/subscriptions/", var.service_name))
    error_message = "service_name looks like an ARM Resource ID. This argument takes the service's NAME — use the service module's `name` output, not its `id`."
  }
}

variable "target_platform" {
  type = string
  # Each platform is validated against its own documented list. The PAIRING is not — the provider publishes no
  # compatibility matrix, so a rule here would be invented and might reject a supported migration.
  # `migration_path` surfaces the pair instead. See example 5.
  validation {
    condition     = contains(["AzureDbForMySql", "AzureDbForPostgreSql", "MongoDb", "SQLDB", "SQLMI", "Unknown"], var.target_platform)
    error_message = "target_platform must be AzureDbForMySql, AzureDbForPostgreSql, MongoDb, SQLDB, SQLMI or Unknown. SQLDB is Azure SQL Database and SQLMI is Azure SQL Managed Instance."
  }
}
```
</details>

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `id` | The Resource ID. | no |
| `name` / `service_name` / `resource_group_name` / `location` | Identity. All force-new. | no |
| `source_platform` / `target_platform` | The platforms. | no |
| `migration_path` | The pair as one readable string. | no |
| `has_unknown_platform` | Derived — assert `false`. | no |
| `performs_no_migration_itself` | Always `true`. | no |

> No secret is accepted or emitted — a project records platform types, not connections (example 2).

## 🧠 Architecture Notes

- **`service_name` gets a second validation rejecting anything that starts `/subscriptions/`.** A name is
  free-form, so no check can confirm a given name is correct — but the specific wrong value a caller is likely
  to supply is a Resource ID, and that is detectable. Catching the probable mistake beats catching nothing,
  and it is the reason the service module emits `name`, `resource_group_name` and `location` at all.

- **The platform pairing is deliberately NOT validated.** Each value is checked against its own documented
  list; the compatibility of a pair is not, because the provider publishes no matrix and inventing one would
  risk rejecting a migration the service supports. `migration_path` surfaces the pair as one readable string
  so a human makes the judgement rather than a check faking it.

- **`Unknown` is accepted and reported.** The provider documents it as legal, so rejecting it would refuse
  valid input; `has_unknown_platform` makes an incomplete project visible in a state review, and the enum
  error messages name `Unknown` as legal-but-unwanted so a reader does not conclude it is forbidden.

- **`migration_path` is emitted as a formatted string** rather than leaving two separate outputs, because
  `SQL -> SQLMI` is what a review reads and two fields invite reading each alone.

- **`performs_no_migration_itself` is a constant `true`**, matching the service module. The pair's most likely
  misunderstanding is that applying it moves data, and it is worth contradicting in both modules.

- **The force-new-everything lifecycle is presented as proportionate rather than as a limitation.** A
  description of an intended migration has nothing worth editing, so the provider offering no in-place change
  is coherent — and the consequence worth knowing is that a project is disposable, but dies with its service.

- **No credential inputs**, and the README says so as a positive property: this module's state is not
  sensitive, and the credential handling belongs to whoever starts the migration.

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Wrong-argument-type wiring | `service_name` rejects a Resource ID — the probable mistake | — |
| Invented constraints | the platform pairing left unvalidated, with the reason stated | — |
| Incomplete declarations | `Unknown` accepted per the docs, and reported via `has_unknown_platform` | use `Unknown`, knowingly |
| False sense of progress | `performs_no_migration_itself` emitted | — |
| Credentials in state | none accepted — a project records platform types only | — |
| Unreviewable pairings | `migration_path` emitted as one readable string | — |
| Cross-module drift | the service's `name`, `resource_group_name` and `location` recommended as the source | — |

- Before wiring `service_name`: it takes a name. Use the service module's `name`, not its `id`.
- Before the first apply: confirm Azure supports your source-to-target pairing. No plan will.
- Before shipping `Unknown`: it is legal and almost always a leftover placeholder.
- Before trusting a clean apply: nothing here has migrated anything.
- Before changing the service's configuration: it destroys the projects declared on it.

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the source to a tag — `?ref=v1.0.0` — never a branch.
- Plan-only from here. A human applies from CI.
- ✅ **A project is cheap and disposable** — only `tags` updates in place, and recreating one costs little.
- 🔴 **But it dies with its service.** Changing the service's `sku_name` or `subnet_id` destroys every project on it.
- ⚠️ **A destroy interrupts a migration in flight for this project**, and an online run loses its position.
- ℹ️ **Restate both platforms after an import**, or the first apply recreates the project.
- 💡 **Keep the configuration after the service is deleted** — `migration_path` is cheap history.

## 🧪 Testing

`terraform validate` and `terraform fmt -check` are the offline gate. They confirm:

- `service_name` is non-empty and **does not look like an ARM Resource ID**;
- `name`, `resource_group_name` and `location` are non-empty;
- `source_platform` is one of the five documented values;
- `target_platform` is one of the six documented values;
- no output is sensitive, because nothing sensitive is accepted;
- the module declares no `provider` block.

> 💡 These were proved by evaluating the conditions in `terraform console` inside the module —
which **does** fire root-module variable validations, unlike `terraform validate` on a calling configuration.
A Resource ID in `service_name`, a `source_platform` of `Oracle` and a `target_platform` of `CosmosDb` all
fire together.

What only `plan` and `apply` exercise:

- whether the named migration service exists;
- whether `location` matches the service's region.

What **no** Terraform command checks at any stage:

- 🔴 **whether Azure supports the source-to-target pairing** — the provider publishes no compatibility
  matrix;
- 🔴 **whether any migration has run or succeeded**;
- **whether `service_name` names the service you meant** — a name is free-form;
- **whether `location` matches the service's**;
- **whether the databases at either end are reachable, or the credentials valid** — neither is a module
  input.

## 💬 Example Output

```text
Outputs:

has_unknown_platform         = false
id                           = "/subscriptions/00000000-.../services/dms-crm-to-sqlmi-2026q3/projects/proj-crm"
location                     = "eastus"
migration_path               = "SQL -> SQLMI"
name                         = "proj-crm"
performs_no_migration_itself = true
resource_group_name          = "rg-migration-2026q3"
service_name                 = "dms-crm-to-sqlmi-2026q3"
source_platform              = "SQL"
target_platform              = "SQLMI"
```

> ✅ **`migration_path = "SQL -> SQLMI"`** — the line a human reads, and the one thing this module cannot
validate (example 5).

> ✅ **`has_unknown_platform = false`** — both platforms stated deliberately (example 6).

> ℹ️ **`service_name` is a plain name**, not a Resource ID — which is the whole point of example 3.

> 🔴 **`performs_no_migration_itself` is a constant.** Nothing in this output means any data has moved
(example 1).

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `service_name looks like an ARM Resource ID` | The service's `id` was passed. | Use its `name` (example 3). |
| Plan rejects `source_platform` | Not one of the five values — `Oracle` is a common guess. | Check the list (example 5). |
| Plan rejects `target_platform` | Not one of the six values. | `SQLDB` and `SQLMI` are the SQL targets (example 5). |
| Apply fails: service not found | `service_name` names nothing, or the resource group is wrong. | Wire all three from the service (example 3). |
| Apply fails on region | `location` does not match the service's. | Wire it from the service (example 3). |
| The migration is not supported | The pairing is not validated here. | Check Azure's support matrix (example 5). |
| A project shows as incomplete | A platform is `Unknown`. | Set it deliberately (example 6). |
| Projects vanished | The service was replaced. | They live under its Resource ID (example 4). |
| A clean apply but no data moved | A project migrates nothing. | Start the migration outside Terraform (example 1). |
| Inserting a wave recreated other projects | `for_each` was keyed by index. | Key by wave (example 7). |
| Wanted `prevent_destroy` | `lifecycle` is not valid inside a `module` block. | Not available. |

## 🔗 Related Docs

- [`azurerm_database_migration_project`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/database_migration_project) — provider documentation.
- [Azure Database Migration Service overview](https://learn.microsoft.com/azure/dms/dms-overview) — what the service does, and the offline/online distinction.
- [Network topologies for migration](https://learn.microsoft.com/azure/dms/resource-network-topologies) — the subnet requirements no plan can check.
- Sibling modules: `terraform-azurerm-resource-group`, `terraform-azurerm-virtual-network`, `terraform-azurerm-database-migration-service`, and the target-database modules — `terraform-azurerm-mssql-database`, `terraform-azurerm-postgresql-flexible-server`, `terraform-azurerm-mysql-flexible-server`, `terraform-azurerm-cosmosdb-account`.
- This module's [`SCOPE.md`](./SCOPE.md).

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
