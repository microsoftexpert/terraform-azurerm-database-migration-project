# SCOPE — terraform-azurerm-database-migration-project

## Design intent

An Azure Database Migration project: the declaration of what is being migrated — from what kind of source, to
what kind of Azure target — on a given migration service. A service normally carries several projects, one
per database or per migration wave.

Separate from `terraform-azurerm-database-migration-service` because a project references the service **by
name** rather than by ID, and because projects come and go within the life of one service.

Authored after the `.tf` files already existed, describing what they do.

## In scope

- `azurerm_database_migration_project` — a single resource named `this`.

## Out of scope / consumed by name

- **The migration service.** A separate module, consumed by **name** plus `resource_group_name` — not by ID.
- **The resource group.** A reference.
- **The source database.** Usually not an Azure resource, and not managed by this suite. This project records
  only its *platform type*.
- **The target database.** A separate module. This project records only its *platform type*.
- **The migration itself**, and the credentials it needs. Both live outside Terraform.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `name` | `string` | caller — force-new |
| `service_name` | `string` | `terraform-azurerm-database-migration-service` → **`name`** |
| `resource_group_name` / `location` | `string` | the service module's outputs, so both match |
| `source_platform` | `string` | caller — five values, force-new |
| `target_platform` | `string` | caller — six values, force-new |
| `tags` | `map(string)` | caller — the only in-place edit |
| `timeouts` | `object(...)` | caller — all four operations exist |

## 🔑 Required Azure RBAC Roles / Permissions

| Operation | Role | Scope |
|---|---|---|
| Creating, updating or deleting the project | **Contributor** | the resource group, or the migration service |
| Reading it | **Reader** | the same scope |

> ℹ️ **No credentials, and no permissions on the source or target databases.** A project records platform
> types only — the credentials that actually reach those databases are supplied when the migration is
> started, outside Terraform.

## Azure Prerequisites

- **The migration service exists**, in the same region and resource group.
- **A decision about the source and target platforms**, and a check that Azure supports that pairing — which
  no plan can make.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | The Resource ID. | review, imports |
| `name` / `service_name` / `resource_group_name` / `location` | Identity. All force-new. | review |
| `source_platform` / `target_platform` | The platforms. Force-new. | review |
| `migration_path` | The pair as one readable string. | **migration review** |
| `has_unknown_platform` | Derived — **assert `false`**. | review |
| `performs_no_migration_itself` | Always `true`. | review |

> No secret is accepted and none is emitted.

## Provider gotchas

- ⚠️ **`service_name` takes a NAME, not a Resource ID.** This module rejects a value that looks like a
  Resource ID, which is the likely mistake.
- ⚠️ **Every argument is force-new except `tags`.**
- ⚠️ **`location` must match the service's**, and nothing here can check it.
- ℹ️ **`Unknown` is a legal value for both platforms**, and is almost never what you want.
- ⚠️ **The platform pairing is not validated.** The provider publishes no compatibility matrix.
- ℹ️ **The ARM type is `Microsoft.DataMigration/services/projects`.**
- **`lifecycle` is not valid inside a `module` block**, so a caller cannot add `prevent_destroy`.

## Design decisions

- Per this module suite's single-primary-resource convention, the resource is named `this`.
- **`service_name` gets a second validation rejecting anything that starts `/subscriptions/`.** A name is
  free-form, so no check can confirm it is right — but the specific wrong thing a caller is likely to pass is
  a Resource ID, and that *is* detectable. Catching the probable mistake beats catching nothing.
- **The platform pairing is deliberately NOT validated.** Each value is checked against its own documented
  list; the compatibility of a given pair is not, because the provider publishes no matrix and inventing one
  would risk rejecting a migration the service supports. `migration_path` surfaces the pair instead, so the
  judgement is made by a reader rather than faked by a check.
- **`Unknown` is accepted and reported.** The provider documents it as legal, so rejecting it would refuse
  valid input; `has_unknown_platform` makes an incomplete project visible in a state review.
- **`migration_path` is emitted as a formatted string** rather than leaving two separate outputs, because
  `SQL -> SQLMI` is what a review reads and two fields invite reading each alone.
- **`performs_no_migration_itself` is a constant `true`**, matching the service module. The most likely
  misunderstanding of this pair is that applying it migrates something.
