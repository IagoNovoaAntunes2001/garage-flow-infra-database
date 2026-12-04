# Inventário planejado de Terraform state — banco

**Data**: 2026-12-04
**Natureza**: reprovisionamento greenfield. Não há state antigo aproveitável; este inventário é documental e deriva dos arquivos do monorepo, não de recursos ativos.

## Endereços planejados para este repositório

| Origem no monorepo | Endereço planejado | Observação de extração |
| --- | --- | --- |
| `infra/main.tf` | `aws_db_instance.database` | RDS PostgreSQL privado, menor classe compatível, backup/retention conscientes |
| `infra/main.tf` | `aws_db_subnet_group.database` | depende de subnets privadas exportadas pela plataforma |
| `infra/main.tf` | `aws_security_group.database` | depende de VPC/SG dos nodes; regras cruzadas precisam evitar dependência circular |
| novo desenho | recursos `aws_secretsmanager_secret*` de banco | o monorepo usava secrets pré-existentes via data sources; no greenfield este repo deve criar os contêineres de segredos de banco sem gravar valores em plaintext |
| novo desenho | guardrails/validações de plano de banco | portar o equivalente de `infra/scripts/check_database_plan.py` sem duplicar propriedade de recursos |

## Dependências consumidas

- `vpc_id`, `private_subnet_ids` e `node_security_group_id` exportados por `garage-flow-infra-kubernetes` via `terraform_remote_state` read-only ou data source controlado.
- Nenhum recurso de VPC/EKS/gateway/runner será criado aqui.

## Outputs previstos

- `database_endpoint`, `database_port`, `database_name`
- `database_security_group_id`
- `database_master_secret_arn`
- `app_credentials_secret_arn`
- `readonly_credentials_secret_arn`

## Regras de segurança

- Este arquivo não é inventário de recursos ativos.
- Nenhum apply está autorizado por este documento.
- Antes do primeiro apply, confirmar backend, projeto/região/plano/spend limit, estimativa de custo e janela de operação.
