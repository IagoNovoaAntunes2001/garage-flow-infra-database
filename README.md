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
