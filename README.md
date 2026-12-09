# garage-flow-infra-database

Infraestrutura de banco de dados PostgreSQL/RDS do Garage Flow em Terraform.

## Status

Fundacao RDS greenfield **opt-in** implementada e provisionada na
homologacao temporaria: SG privado, subnet group, PostgreSQL 16 com TLS
obrigatorio, senha mestre gerenciada pelo RDS, backup, snapshot final,
`prevent_destroy` e containers de segredos separados por ambiente. Bancos
logicos, roles/grants e valores secretos foram inicializados fora do state.
`enable_database=false` por padrao; qualquer nova mudanca exige checkpoint
de backend, project/selected Region/plano/spend limit, custo e plan.

Branches: `develop` = homologação, `main` = produção.

## Estrutura

- `terraform/` — configuração Terraform deste repositório;
- `terraform/backend.tf.example` e `backend.example.hcl` — exemplos nao ativos de backend;
- `docs/state-inventory.md` — inventário documental dos endereços planejados;
- `.github/workflows/` — validação CI e política GitFlow.

## Tags e ambientes

Convenção aprovada: `project=garage-flow`, `env=homologacao|producao|shared`, `owner=garage-flow-team`, `cost-center=fiap-soat` e `service` conforme o repositório. Detalhes centrais em `garage-flow:docs/architecture/phase-3-tagging.md`.

## Validação local

```sh
cd terraform
terraform fmt -check -recursive -diff
terraform init -input=false -backend=false
terraform validate
terraform plan -input=false -refresh=false -lock=false
```

O plan local com `enable_database=false` valida estrutura/outputs, sem
credenciais ou backend remoto: **nao** demonstra ausencia de destroy no
state real. O provider usa Region substituta apenas para o plan offline.
Backend real requer copiar `backend.tf.example` para `backend.tf` apos o
checkpoint de state. O bucket/key `shared` nao pode ser aplicado
separadamente por branch: a instancia fisica e unica.
Ao habilitar, passar `approved_project_account_id` do project escolhido
via execucao aprovada: `allowed_account_ids` rejeita outro project.

`vpc_id`, duas `private_subnet_ids` e `node_security_group_id` chegam da
plataforma por inputs verificados, sem dependencia reversa entre states.
O SG do banco so aceita nodes EKS na porta 5432; a function, em seu proprio
state, e dona da regra adicional de ingress por SG. `logical_database_names`
e contrato de bootstrap, **nao** cria os bancos logicos. A instancia inicia
com banco de manutencao `garageflow`; os bancos
`garageflow_homologacao`/`garageflow_producao`, roles/GRANTs SQL e valores
de segredos de app/read-only foram criados separadamente em bootstrap
aprovado. Terraform gerencia apenas containers vazios e ARNs: nenhum
password fica em state. SELECT por colunas, TLS verificado e negacao de
UPDATE/INSERT foram comprovados; evidencias em `docs/database-bootstrap.md`.

`db_multi_az=false` usa Single-AZ para demonstracao e **nao** garante
alta disponibilidade. Validar versao disponivel de PostgreSQL 16, classe
RDS, backup, retention e precos da selected Region antes do plan real.
TLS e exigido via `rds.force_ssl=1`; clientes devem verificar o hostname
com o CA bundle do RDS. Nenhum `terraform destroy` esta autorizado.
Procedimento de bootstrap/restore: `docs/database-bootstrap.md`.

Contratos entre repositórios: `garage-flow:docs/architecture/phase-3-repo-contracts.md`.

## Visao geral e entrega

Arquitetura: uma instancia RDS PostgreSQL 16 privada, TLS obrigatorio, senha mestre gerenciada, Single-AZ `db.t4g.micro`,
compartilhada por homologacao e producao com bancos logicos, roles e secrets separados por ambiente.

- Dependencias: consome VPC, subnets e SG dos nodes de `garage-flow-infra-kubernetes`; exporta endpoint e secrets para a
  aplicacao e para `garage-flow-auth-lambda`.
- Backup/restore: ver `docs/database-bootstrap.md`; o teste de restore ainda esta pendente (T049).
- Pipeline: `.github/workflows/cd.yml` (plan em PR, apply em `develop`, producao manual aprovada, GitHub OIDC), desligado ate
  `AWS_CICD_ENABLED=true`. `scripts/check_plan.py` bloqueia destroy/replace. Ver `garage-flow/docs/operations/cicd.md`.
- Guardrails: `prevent_destroy`, `deletion_protection`, criptografia, sem acesso publico, segredos fora do state.
- Custo: RDS e armazenamento sao recorrentes; revisar com `garage-flow/docs/operations/phase-3-temporary-demo-plan.md`.

## Guia da fase 3 (entrega)

**Propósito:** Terraform do banco gerenciado (RDS PostgreSQL 16 privado, TLS, backup, secrets e guard anti-destroy).

**Tecnologias:** Terraform, AWS RDS, Secrets Manager, GitHub Actions (OIDC), `scripts/check_plan.py` (bloqueia delete/replace).

**Execução e deploy:** PR executa fmt/validate/plan com role somente leitura; push em `develop` executa plan, `check_plan` e apply em homologação; produção é `workflow_dispatch` com aprovação. Procedimentos: `docs/database-bootstrap.md` e `docs/backup-restore.md` (restore ensaiado). **Dockerfile:** não se aplica.

**Diagrama deste repositório:**

```mermaid
flowchart LR
  EKS[Nodes EKS] -->|5432 TLS| SG[Security Group do banco]
  SG --> RDS[(RDS PostgreSQL 16 privado)]
  RDS --> BK[Backup automático / snapshots]
  SM[Secrets Manager] -.credenciais por ambiente.-> EKS
  ER[Modelo ER] -.docs.-> RDS
```

**Modelo e APIs:** [diagrama ER e modelo relacional](https://github.com/IagoNovoaAntunes2001/garage-flow/tree/main/docs/database) · [Swagger/Postman da aplicação](https://github.com/IagoNovoaAntunes2001/garage-flow/blob/main/docs/api/README.md).

### Deploys ativos (2026-12-09)

- RDS `garage-flow-shared-postgres` (PostgreSQL 16, privado, `us-east-2`) com os bancos lógicos `garageflow_homologacao` e `garageflow_producao`.
