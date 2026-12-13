# NextOps-Infra

Terraform configuration for Azure Dev, QA, and Prod environments.

## Requirements

- Terraform
- An Azure subscription
- Azure CLI authentication (`az login`)

## Environments

Each environment has its own Terraform configuration and `terraform.tfvars`:

| Environment | Directory | Region | VNet range |
| --- | --- | --- | --- |
| Dev | `environmnts/dev` | Central India | `10.0.0.0/16` |
| QA | `environmnts/qa` | Central India | `10.1.0.0/16` |
| Prod | `environmnts/prod` | Central India | `10.2.0.0/16` |

Each VNet has `frontend`, `backend`, and `database` subnets. The VM is connected
to the `frontend` subnet.

## Modules

- `Modules/azurerm_resource_group` creates resource groups.
- `Modules/azurerm_virtual_network` creates virtual networks.
- `Modules/azurerm_subnet` creates subnets.
- `Modules/azurerm_virtual_machine` creates a Linux VM, NIC, and public IP.

## Configure and run

Update the environment's `terraform.tfvars` with the required values, including
a strong VM admin password. These files are ignored by Git because they can
contain secrets.

From the repository root, run the commands for the environment you want:

```powershell
Set-Location .\environmnts\dev
terraform init
terraform plan
terraform apply
```

Use `environmnts\qa` or `environmnts\prod` instead of `environmnts\dev` for
those environments. Each directory has a separate Terraform state.

## Security

The VM currently has a public IP and password-based login, with no NSG
configured. Restrict SSH access before using this setup for production.

## GitHub Actions pipeline

The workflow is in `.github/workflows/terraform.yml`.

- The `scan` job runs formatting, TFLint, validation, tfsec, Checkov, and
  Trivy. Pull requests stop after this job and do not access Azure.
- The `scan` job must pass before `init` runs. On `main`, `init` initializes
  the selected environment and `plan` creates a plan. Pushes to `main` select
  Dev automatically.
- From the `main` branch, use **Actions → Terraform CI/CD → Run workflow** and
  select `dev`, `qa`, or `prod`. Select **Apply the plan** to pause at the
  separate manual `approval` job before the `apply` job uses the saved plan.

Before running the workflow:

1. Create GitHub Environments named `dev`, `qa`, and `prod`. Add required
   reviewers to `prod` (and any other environment that needs approval). These
   environments are used by the manual approval job.
2. Add these repository secrets:
   - `AZURE_CLIENT_ID`
   - `AZURE_TENANT_ID`
   - `AZURE_SUBSCRIPTION_ID`
   - `TERRAFORM_TFVARS_DEV`
   - `TERRAFORM_TFVARS_QA`
   - `TERRAFORM_TFVARS_PROD`

   Each `TERRAFORM_TFVARS_*` secret should contain the complete, multiline
   contents of that environment's local `terraform.tfvars`.
3. Configure an Azure federated credential for the repository's `main` branch.
   Grant its identity permissions to deploy resources and `Storage Blob Data
   Contributor` on the Terraform state storage account.
4. Create the remote state storage resources referenced by each environment's
   `provider.tf` before running `terraform init`.

The `terraform.tfvars` files are ignored by Git, so the workflow writes the
selected `TERRAFORM_TFVARS_*` secret to the runner at execution time. Since
each job has a separate runner, plan and apply initialize their own workspace.
The saved plan is passed to apply as a one-day artifact. Security scan findings
fail the workflow and block planning/applying.