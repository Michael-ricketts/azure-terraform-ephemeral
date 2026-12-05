terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "= 5.16.0"
    }
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}

resource "azurerm_user_assigned_identity" "ephemeral_demo" {
  name                = "id-ephemeral-demo"
  location            = "centralus"
  resource_group_name = "rg-terraform-oidc-lab"

  tags = {
    project   = "terraform-oidc-lab"
    lifecycle = "ephemeral"
  }
}

output "ephemeral_identity_id" {
  description = "Azure resource ID created during the ephemeral delivery run."
  value       = azurerm_user_assigned_identity.ephemeral_demo.id
}
