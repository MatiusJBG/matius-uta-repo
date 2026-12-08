#!/usr/bin/env bash
# Crea en Azure (Brasil Sur): 2 VMs iguales detras de un Load Balancer Standard con sonda de salud.
# Es repetible: los comandos "create" de az actualizan lo que ya existe. SSH: ssh -i clave_vm -p 2201 azureuser@<IP_LB> (vm1) o -p 2202 (vm2). Uso: ./01_crear_infraestructura.sh <IP_PUBLICA_PARA_SSH>
set -euo pipefail
MI_IP="${1:?Uso: $0 <ip-publica-desde-la-que-se-permite-ssh>}"
RG=rg-lab-clinico; LOC=brazilsouth; AQUI="$(cd "$(dirname "$0")" && pwd)"
SIZE=Standard_D2s_v4; IMG=Canonical:ubuntu-24_04-lts:server:latest

az group create -n $RG -l $LOC -o none
az network vnet create -g $RG -n vnet-lab --address-prefixes 10.20.0.0/16 --subnet-name sn-app --subnet-prefixes 10.20.1.0/24 -o none

# Firewall de las VMs: 80 y 443 abiertos a Internet (los atiende el balanceador); SSH solo desde la IP indicada.
az network nsg create -g $RG -n nsg-lab -o none
az network nsg rule create -g $RG --nsg-name nsg-lab -n http  --priority 100 --access Allow --protocol Tcp --destination-port-ranges 80 443 --source-address-prefixes Internet -o none
az network nsg rule create -g $RG --nsg-name nsg-lab -n ssh   --priority 110 --access Allow --protocol Tcp --destination-port-ranges 22 --source-address-prefixes "$MI_IP/32" -o none

# Balanceador Standard con IP publica fija
az network public-ip create -g $RG -n ip-lb --sku Standard --allocation-method Static -o none
az network lb create -g $RG -n lb-lab --sku Standard --public-ip-address ip-lb --frontend-ip-name fe --backend-pool-name pool -o none
az network lb probe create -g $RG --lb-name lb-lab -n sonda-salud --protocol Http --port 80 --path /health --interval 5 --probe-threshold 2 -o none
for P in 80 443; do
  az network lb rule create -g $RG --lb-name lb-lab -n regla-$P --protocol Tcp --frontend-port $P --backend-port $P \
     --frontend-ip-name fe --backend-pool-name pool --probe-name sonda-salud --idle-timeout 4 --disable-outbound-snat true -o none
done
# La suscripcion de estudiante permite solo 3 IP publicas por region: las VMs no tienen IP propia.
#  - SSH entra por el balanceador: puerto 2201 -> vm1, 2202 -> vm2
#  - Salida a Internet: todas salen por la IP del balanceador (una sola IP para permitir en Atlas, SQL y Supabase)
for N in 1 2; do
  az network lb inbound-nat-rule create -g $RG --lb-name lb-lab -n ssh-vm$N --protocol Tcp --frontend-port 220$N --backend-port 22 --frontend-ip-name fe -o none
done
az network lb outbound-rule create -g $RG --lb-name lb-lab -n salida --address-pool pool --frontend-ip-configs fe --protocol All --idle-timeout 15 --outbound-ports 10000 -o none

# Dos VMs en un conjunto de disponibilidad (no caen juntas por mantenimiento)
az vm availability-set create -g $RG -n avset-lab --platform-fault-domain-count 2 -o none
for N in 1 2; do
  az network nic create -g $RG -n nic-vm$N --vnet-name vnet-lab --subnet sn-app --network-security-group nsg-lab \
     --lb-name lb-lab --lb-address-pools pool -o none
  az network nic ip-config inbound-nat-rule add -g $RG --nic-name nic-vm$N -n ipconfig1 --lb-name lb-lab --inbound-nat-rule ssh-vm$N -o none
  az vm create -g $RG -n vm$N --size $SIZE --image $IMG --availability-set avset-lab --nics nic-vm$N \
     --admin-username azureuser --ssh-key-values "$AQUI/clave_vm.pub" --authentication-type ssh \
     --custom-data "$AQUI/cloud-init.yaml" --os-disk-size-gb 64 --storage-sku StandardSSD_LRS --no-wait -o none
done
az vm wait -g $RG --created --ids $(az vm list -g $RG --query "[].id" -o tsv)
echo "--- Listo. IPs publicas:"
az network public-ip list -g $RG --query "[].{nombre:name, ip:ipAddress}" -o table
