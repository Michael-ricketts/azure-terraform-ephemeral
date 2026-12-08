#!/usr/bin/env bash
set -euo pipefail

GITHUB_OWNER="${1:?Usage: bash scripts/bootstrap-oidc.sh <github-owner>}"
REPO_NAME="azure-terraform-ephemeral"
RESOURCE_GROUP="rg-terraform-oidc-lab"
LOCATION="centralus"
PLAN_IDENTITY="id-tf-plan"
APPLY_IDENTITY="id-tf-apply"
SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
TENANT_ID="$(az account show --query tenantId --output tsv)"
SCOPE="/subscriptions/${SUBSCRIPTION_ID}/resourceGroups/${RESOURCE_GROUP}"
az group create --location "${LOCATION}" --name "${RESOURCE_GROUP}" --output none
az identity create --name "${PLAN_IDENTITY}" --resource-group "${RESOURCE_GROUP}" --location "${LOCATION}" --output none
az identity create --name "${APPLY_IDENTITY}" --resource-group "${RESOURCE_GROUP}" --location "${LOCATION}" --output none

PLAN_CLIENT_ID="$(az identity show --name "${PLAN_IDENTITY}" --resource-group "${RESOURCE_GROUP}" --query clientId --output tsv)"
PLAN_PRINCIPAL_ID="$(az identity show --name "${PLAN_IDENTITY}" --resource-group "${RESOURCE_GROUP}" --query principalId --output tsv)"
APPLY_CLIENT_ID="$(az identity show --name "${APPLY_IDENTITY}" --resource-group "${RESOURCE_GROUP}" --query clientId --output tsv)"
APPLY_PRINCIPAL_ID="$(az identity show --name "${APPLY_IDENTITY}" --resource-group "${RESOURCE_GROUP}" --query principalId --output tsv)"
az role assignment create --assignee-object-id "${PLAN_PRINCIPAL_ID}" --assignee-principal-type ServicePrincipal --role Reader --scope "${SCOPE}" --output none
az role assignment create --assignee-object-id "${APPLY_PRINCIPAL_ID}" --assignee-principal-type ServicePrincipal --role Contributor --scope "${SCOPE}" --output none

az identity federated-credential create \
  --identity-name "${PLAN_IDENTITY}" \
  --resource-group "${RESOURCE_GROUP}" \
  --name github-plan-pr \
  --issuer https://token.actions.githubusercontent.com \
  --subject "repo:${GITHUB_OWNER}/${REPO_NAME}:pull_request" \
  --audiences api://AzureADTokenExchange \
  --output none

az identity federated-credential create \
  --identity-name "${APPLY_IDENTITY}" \
  --resource-group "${RESOURCE_GROUP}" \
  --name github-apply-main \
  --issuer https://token.actions.githubusercontent.com \
  --subject "repo:${GITHUB_OWNER}/${REPO_NAME}:ref:refs/heads/main" \
  --audiences api://AzureADTokenExchange \
  --output none
  gh secret set AZURE_PLAN_CLIENT_ID --body "${PLAN_CLIENT_ID}"
gh secret set AZURE_APPLY_CLIENT_ID --body "${APPLY_CLIENT_ID}"
gh secret set AZURE_TENANT_ID --body "${TENANT_ID}"
gh secret set AZURE_SUBSCRIPTION_ID --body "${SUBSCRIPTION_ID}"

echo "OIDC bootstrap complete for ${GITHUB_OWNER}/${REPO_NAME}."
echo "Plan identity: ${PLAN_IDENTITY}"
echo "Apply identity: ${APPLY_IDENTITY}"
