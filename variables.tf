variable "azure_region" {
  description = "Región de Azure donde se crean los recursos"
  type        = string
  default     = "eastus"
}

variable "tamano_vm" {
  description = "Tamaño (SKU) de la máquina virtual"
  type        = string
  default     = "Standard_B1s"
}
