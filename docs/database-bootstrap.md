# Bootstrap e recuperacao do banco compartilhado

**Estado:** procedimento planejado; nenhuma operacao em AWS/PostgreSQL executada.
Qualquer criacao de usuario, banco, segredo, snapshot ou restore exige
checkpoint especifico. Nao executar contra o projeto DossiVerde.

## Ordem apos apply aprovado

1. Confirmar no state unico de `env=shared` RDS privado, parametro
   `rds.force_ssl=1`, endpoint, SGs, backup e `deletion_protection=true`.
   Preservar snapshot/inventario antes de alterar a instancia.
2. Criar os bancos logicos `garageflow_homologacao` e
   `garageflow_producao` na instancia compartilhada. O `db_name=garageflow`
   do Terraform e so o banco inicial de manutencao. Criar separadamente
   roles de aplicacao e de autenticacao, **sem** membership entre elas ou
   permissoes de superuser. Impedir `PUBLIC` de conectar aos dois bancos;
   conceder `CONNECT` apenas as roles de cada ambiente.
3. Aplicar as migrations Flyway da aplicacao em cada banco, com credencial
   de app apropriada; somente **depois** conceder `USAGE` no schema e
   `SELECT (id, document_type, document_value, active)` na tabela
   `customers` para a
   role de leitura do mesmo ambiente. Sem `INSERT`, `UPDATE`, `DELETE`,
   `CREATE` ou grants amplos/default; revisar grants apos novas migrations.
4. Gravar os segredos de app/readonly nos containers do Secrets Manager,
   fora de Terraform/state, com acesso restrito. JSON readonly esperado:
   `username`, `password`, `host`, `port`, `dbname`. `dbname` corresponde
   ao banco logico do ambiente. Nunca imprimir valores ou persistir
   comandos contendo passwords em arquivo/historico.
5. Testar conexao TLS verificada por CA e hostname RDS, `SELECT` do
   cliente conhecido, negacao de `INSERT/UPDATE/DELETE` e negacao de
   conexao ao banco do outro ambiente usando a role readonly. Repetir
   para homologacao e producao. Registrar somente resultado, sem CPF.

O Secrets Manager endpoint e seu SG pertencem ao state de plataforma;
o SG de login e a regra 5432 de acesso da function pertencem ao state
de functions. Este state gerencia apenas ingress de nodes EKS no banco.
O RDS nao e publico. Single-AZ e single NAT sao pontos unicos de falha
deliberados para demonstracao, nao equivalem a HA.

## Recuperacao e rollback

- Falha de bootstrap SQL: manter o RDS e os segredos; corrigir grants por
  ambiente apos checkpoint, sem destruir state nem expor credenciais.
- Falha de migracao: interromper rollout do workload do ambiente afetado;
  preservar snapshot e consultar estrategia de reversao Flyway da app.
- Restore: identificar ponto de recuperacao/snapshot e destino **novo**
  aprovado, estimar custo, verificar isolamento e plano de cutover antes
  de restaurar. Nao substituir o banco ativo por `terraform destroy`.
- Antes de qualquer remocao: snapshot final, protecao contra exclusao,
  impacto nos dois ambientes, retencao de segredos/state/logs e plano de
  rollback revisados; confirmacao explicita para cada acao.

## Evidencia de provisionamento — Checkpoint D2, 2026-12-05

O RDS e os containers de secrets foram provisionados apos checkpoints separados de IAM e apply. O estado final do root `terraform/` ficou limpo: **0 add, 0 change, 0 destroy** no plano de conferencia. Nenhum valor de secret, senha ou conteudo de credencial foi escrito por Terraform.

Verificacao sanitizada do RDS:

- instancia `garage-flow-shared-postgres` `available`;
- PostgreSQL `16.16`, `db.t4g.micro`, Single-AZ;
- `publicly_accessible=false`, `storage_encrypted=true`, `multi_az=false`;
- deletion protection ativa e master secret gerenciado pelo RDS presente;
- endpoint presente e parameter group `garage-flow-shared-postgres16-tls` em `in-sync`;
- backup retention efetivo **1 dia**, nao 7 dias, porque o plano FREE do project rejeitou 7 dias com `FreeTierRestrictionError`; essa divergencia temporaria foi aprovada explicitamente para homologacao e deve ser revertida/reavaliada se o plano for upgraded ou antes de qualquer uso que exija retencao maior;
- o tfvars temporario em `/tmp` recebeu `db_backup_retention_days=1`; o default versionado do repositorio nao foi alterado para 1.

Tambem foram criados os quatro containers vazios de secrets de homologacao/producao, security group privado com ingress TCP 5432 somente do SG dos nodes EKS, subnet group e parameter group. `rds.force_ssl` permanece `1`; como PostgreSQL 16 ja usa esse valor por padrao e a instancia nasceu associada ao parameter group, `apply_method=pending-reboot` foi explicitado apenas para refletir o metadado real da AWS e eliminar diff perpetuo do provider. Nao ha evidencia de reboot pendente: a associacao esta `in-sync`.

Durante o provisionamento foram descobertas e concedidas, em checkpoints IAM separados, permissoes ocultas nao cobertas pelo Autopilot: criacao condicionada da service-linked role do RDS, leituras EC2 de rede usadas pelo RDS com credenciais do chamador e `rds:DescribeDBInstances` em `db:*` para refresh por `dbi-resource-id`. Essas permissoes devem ser revisadas no hardening pos-demo.

Isto **nao** conclui o Ponto 1: bancos logicos, roles/grants SQL, migrations, credenciais de aplicacao/readonly, escrita dos valores nos secrets e prova TLS continuam pendentes no Checkpoint D3.

## Evidencia de bootstrap logico — Checkpoint D3, 2026-12-05

O Checkpoint D3 foi executado apos aprovacao explicita e concluido com resultado `D3_BOOTSTRAP_PASS`. Nenhuma senha, valor de secret, CPF ou credencial foi impressa ou persistida em arquivo. As credenciais temporarias foram geradas em memoria e gravadas somente nos containers aprovados do Secrets Manager.

Resultado sanitizado:

- bancos logicos criados: `garageflow_homologacao` e `garageflow_producao`;
- migrations Flyway V1, V2 e V3 aplicadas nos dois bancos;
- roles separadas por ambiente para migracao, aplicacao e leitura readonly;
- roles de migracao tiveram senha desativada apos o uso (`PASSWORD NULL`) e nao foram gravadas em secrets;
- roles de aplicacao receberam somente `USAGE` no schema e DML nas tabelas de dominio/historico Flyway, sem DDL ou ownership;
- roles readonly receberam somente `USAGE` no schema e `SELECT` em nivel de coluna em `customers(id, document_type, document_value, active)`;
- os quatro containers `database-app` e `database-readonly` de homologacao/producao receberam JSON com `username`, `password`, `host`, `port` e `dbname` especifico do ambiente;
- conexoes de aplicacao e readonly foram verificadas com `sslmode=verify-full`; `pg_stat_ssl` retornou `ssl=true` e TLS 1.3;
- readonly foi negado para `INSERT` e `CREATE TABLE` nos dois ambientes;
- readonly de homologacao foi negado no banco de producao e readonly de producao foi negado no banco de homologacao;
- os pods temporarios `sql-client`/`flyway-runner` e o namespace `garage-flow-bootstrap` foram removidos ao final.

A policy temporaria `garage-flow-database-bootstrap-d3` permanece anexada a `garage-flow-database-deployer` ate um checkpoint separado de hardening/remocao. Ela permite somente leitura do master secret e leitura/escrita dos quatro containers de bootstrap. Nao houve alteracao do RDS, do parameter group, do Terraform state ou dos SGs durante D3. Ainda nao existe massa de clientes de teste; `customers` estava vazia nos dois bancos ao final da validacao.
