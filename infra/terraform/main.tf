terraform {
  required_version = ">= 1.8.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# This file is intentionally a scaffold rather than a full deployment.
# In a production implementation, split these concerns into dedicated modules:
# - network
# - aks
# - data
# - observability
# - security
# - ingress
#
# Suggested module layout:
#
# module "network" {
#   source = "./modules/network"
# }
#
# module "aks" {
#   source = "./modules/aks"
# }
#
# module "postgres" {
#   source = "./modules/postgres"
# }
#
# module "mysql" {
#   source = "./modules/mysql"
# }
#
# module "observability" {
#   source = "./modules/observability"
# }
#
# module "security" {
#   source = "./modules/security"
# }
#
# module "ingress" {
#   source = "./modules/ingress"
# }
