# Inventário planejado de Terraform state — banco

**Data**: 2026-12-04; reconciliado em 2026-12-06
**Natureza**: reprovisionamento greenfield. Não havia state antigo aproveitável; o inventário nasceu documental a partir dos arquivos do monorepo. Na homologação temporária, o RDS privado e containers de secrets deste repositório foram provisionados no state `garage-flow-infra-database/shared/terraform.tfstate`; bancos lógicos/roles/valores foram inicializados fora do state. Esta tabela continua descrevendo ownership planejado, não um inventário vivo completo.

## Endereços planejados para este repositório

| Origem no monorepo | Endereço planejado | Observação de extração |
| --- | --- | --- |
| `infra/main.tf` | `aws_db_instance.database[0]` | opt-in, RDS privado, Single-AZ por padrao, `prevent_destroy`, backup e snapshot final |
| `infra/main.tf` | `aws_db_subnet_group.database[0]` | depende de subnets privadas exportadas pela plataforma |
| `infra/main.tf` | `aws_security_group.database[0]`, `aws_vpc_security_group_ingress_rule.database_from_nodes[0]` | somente nodes EKS; ingress da function pertence ao state de auth |
| novo desenho | `aws_db_parameter_group.database[0]` | `rds.force_ssl=1` para conexoes TLS obrigatorias |
| novo desenho | `aws_secretsmanager_secret.application` e `.customer_readonly` | containers vazios por ambiente; valor e grants SQL sao bootstrap fora do state |
| novo desenho | guardrails/validações de plano de banco | portar o equivalente de `infra/scripts/check_database_plan.py` sem duplicar propriedade de recursos |

## Dependências consumidas

- `vpc_id`, `private_subnet_ids` e `node_security_group_id` exportados por `garage-flow-infra-kubernetes` e passados como inputs verificados; este state nao le o state de plataforma automaticamente.
- Nenhum recurso de VPC/EKS/gateway/runner será criado aqui.

## Outputs previstos

- `database_endpoint`, `database_port`, `logical_database_names` (nomes de bootstrap, nao criados pelo Terraform)
- `database_security_group_id`
- `database_master_secret_arn`
- `application_secret_arns` e `customer_readonly_secret_arns` (mapas por ambiente)

## Regras de segurança

- Este arquivo não substitui inventário vivo nem evidência operacional.
- Nenhum apply está autorizado por este documento.
- Antes do primeiro apply, confirmar backend, projeto/região/plano/spend limit, estimativa de custo e janela de operação.
- `enable_database=false` por padrao; `env=shared` identifica um unico RDS fisico. Roles SQL e dados de homologação foram criados em bootstrap aprovado fora do state; produção lógica existe apenas como banco/estrutura inicial, sem workload deployado.

## Validação do CD de homologação — 2026-12-08

Apply automático ligado (`AWS_CICD_APPLY_ENABLED`). Merge desta nota em `develop` aciona `apply-homologacao`; resultado esperado: re-plan sem mudanças.
