# Azure-Terraform-GithubActions

Deploy Azure infrastructure using Terraform and GitHub Actions (`workflow_dispatch`).

## Prerequisites & Setup

### 1. Create Azure Storage for Terraform State

Create the remote state storage resources in Azure before running the workflow:

* **Storage Account:** `stellarstate1776163513`
* **Container:** `tfstate`

```bash
az group create --name <resource-group-name> --location <azure-region>

az storage account create \
  --name stellarstate1776163513 \
  --resource-group <resource-group-name> \
  --location <azure-region> \
  --sku Standard_LRS

az storage container create \
  --name tfstate \
  --account-name stellarstate1776163513 \
  --auth-mode login
