# Azure-Terraform-GithubActions

Deploy Azure infrastructure using Terraform and GitHub Actions (`workflow_dispatch`).

## Prerequisites & Setup

### 1. Create Azure Storage for Terraform State

Create the remote state storage resources in Azure before running the workflow:

* **Storage Account:** `stellarstate1776163513`
* **Container:** `tfstate`

### Change in main.tf
* `resource_group_name`

### Change secret/env
* `AZURE_CLIENT_ID`
* `AZURE_CLIENT_SECRET`
* `AZURE_PASSWORD`
* `AZURE_SUBSCRIPTION_ID`
* `AZURE_TENANT_ID`
* `AZURE_USERNAME`


