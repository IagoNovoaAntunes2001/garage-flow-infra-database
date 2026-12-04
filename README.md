# garage-flow-infra-database

Infraestrutura de banco de dados PostgreSQL/RDS do Garage Flow em Terraform.

## Status

Skeleton inicial da fase 3. O repositório ainda **não provisiona recursos**: o diretório `terraform/` contém somente estrutura, variáveis, tags e outputs de apoio para validação local. O provisionamento será greenfield e exige checkpoint explícito de backend, projeto/região/plano/spend limit, custo e aprovação.

Branches: `develop` = homologação, `main` = produção.

## Estrutura

- `terraform/` — configuração Terraform deste repositório;
- `terraform/backend.example.hcl` — exemplo não utilizável de backend, pendente da decisão final de chaves;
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

O plan local é apenas uma validação estática do skeleton. Ele não usa credenciais, não acessa backend remoto e não representa plano autorizado de criação.

Contratos entre repositórios: `garage-flow:docs/architecture/phase-3-repo-contracts.md`.
