# Azure Hub-and-Spoke Multisite Lab (AZ-104)

Refatoração de uma topologia Hub-and-Spoke multisite (`brazilsouth`, `rg-multisite-lab`) para uma arquitetura v2 resiliente, com foco em **AZ-104** e respeitando o limite regional de **4 vCPUs**.

![Architecture v2](docs/architecture-v2.jpg)

## Architecture v2 — ADR (Architecture Decision Records)
- **Alta Disponibilidade (NVA):** Substituição da VM única por `vm-hub-nva-01` (Zone 1) e `vm-hub-nva-02` (Zone 2) atrás de um **Internal Load Balancer (`ilb-hub-nva`, `10.10.0.10`)** Standard SKU com HA Ports.
- **Roteamento (UDR):** `rt-sitea` e `rt-sitec` direcionando tráfego entre spokes para `10.10.0.10`. A subnet `snet-nva` permanece **sem UDR** para evitar loop de roteamento.
- **Segurança (NSG):** `nsg-siteb` associado apenas à subnet `snet-vendor` com a regra `Deny-To-Internal` (`Outbound`, `Deny`, `VirtualNetwork`, prioridade `100`), sem regras duplicadas em NIC.
- **Backup e Governança:** Recovery Services Vault (`rsv-multisite-lab`, LRS, Soft Delete de 14 dias) protegendo a `vm-hub-nva-01`, além de grupos RBAC no Entra ID (`grp-backup-operators` como `Backup Operator` no Vault; `grp-netops-readers` como `Reader` no RG).
- **IaC:** Template base em [`infra/network-v2.bicep`](infra/network-v2.bicep).
