# TechUStart: servidor web en Azure con Terraform

Crea una máquina virtual Ubuntu en Azure que instala Apache sola al encenderse y queda visible por HTTP.

## Recursos

| Recurso | Función |
|---|---|
| `azurerm_resource_group` | Agrupa todos los recursos |
| `azurerm_virtual_network`, `azurerm_subnet` | Red `10.0.0.0/16` y subred `10.0.1.0/24` |
| `azurerm_public_ip` | IP pública estática |
| `azurerm_network_security_group` | Abre solo el puerto 80 entrante |
| `azurerm_network_interface` | Une la VM con la subred y la IP pública |
| `azurerm_network_interface_security_group_association` | Aplica el grupo de seguridad a la VM |
| `azurerm_linux_virtual_machine` | Ubuntu Server 24.04 LTS con Apache |

## Variables

| Variable | Tipo | Valor por defecto |
|---|---|---|
| `azure_region` | `string` | `eastus` |
| `tamano_vm` | `string` | `Standard_B1s` |

## Uso

Requiere Terraform 1.5 o superior y Azure CLI con sesión iniciada. Comandos para Bash:

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/techustart_key -N ""
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

terraform init
terraform validate
terraform plan
terraform apply
```

Al terminar se muestra `ip_publica_vm`. Apache tarda un par de minutos más en instalarse; luego se abre `http://<ip_publica_vm>`.

Si la región o el tamaño no están disponibles en la suscripción:

```bash
terraform apply -var="azure_region=REGION" -var="tamano_vm=Standard_B2ats_v2"
```

Para eliminar todo:

```bash
terraform destroy
```

## Decisiones de diseño

- **Versiones bloqueadas:** `~> 4.0` acepta versiones 4.x del proveedor, pero nunca la 5.0, que podría romper el código. El archivo `.terraform.lock.hcl` fija además la versión exacta.
- **SSH:** la VM usa una llave SSH en lugar de contraseña. El puerto 22 está cerrado desde internet porque el requisito es abrir únicamente el 80.
- **Secretos:** las llaves y el estado de Terraform están excluidos en `.gitignore`.
