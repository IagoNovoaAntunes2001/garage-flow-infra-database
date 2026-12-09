# Backup, retenção e restauração do RDS (T049)

**Estado:** configuração e procedimento revisados; **restore não foi ensaiado**. Qualquer snapshot ou restore exige
checkpoint explícito.

## Configuração vigente (`terraform/database.tf`)

| Item | Valor |
| --- | --- |
| Engine/classe | PostgreSQL 16, `db.t4g.micro`, `gp3` 20 GB, criptografado |
| Backup automático | `backup_retention_period` = `db_backup_retention_days` (1 dia na homologação); permite restauração point-in-time dentro da janela |
| Snapshot final | `skip_final_snapshot = false`, com `final_snapshot_identifier` obrigatório |
| Proteção | `deletion_protection = true`, `prevent_destroy`, sem acesso público |
| Multi-AZ | desligado (`db_multi_az = false`) |

## Retenção e justificativa acadêmica

A retenção de 1 dia é uma escolha de custo para dados sintéticos de homologação. Para produção real ela deve subir para
7 a 35 dias, com snapshots manuais antes de mudanças de esquema e Multi-AZ avaliado em T050. A decisão atual é aceita
apenas porque o ambiente é temporário e não guarda dados reais.

## Procedimento de restauração (não executado)

1. **Nunca restaurar sobre a instância existente.** O restore cria uma instância nova.
2. Escolher o ponto: `aws rds restore-db-instance-to-point-in-time` (dentro da retenção) ou `restore-db-instance-from-db-snapshot`.
3. Criar a instância com identificador novo, mesmo subnet group, security group privado, classe mínima e TLS obrigatório.
4. Validar sem expor valores: conexão TLS, contagem de tabelas e linhas dos bancos lógicos (`garageflow_homologacao`,
   `garageflow_producao`), versão do Flyway e grants da role somente leitura (`docs/database-bootstrap.md`).
5. Para trocar o endpoint, atualizar o state por plan revisado (import da nova instância) e a configuração da aplicação; só
   remover a instância antiga com autorização explícita.
6. Registrar duração, ponto restaurado e evidência sanitizada neste arquivo.

## Pendente

- Ensaio real do restore em instância temporária descartável (custo de poucas horas de `db.t4g.micro`) com o snapshot, e
  o resultado registrado aqui. Sem ele, T049 permanece parcial.

## Ensaio real de restore — 2026-12-08

Executado na conta do projeto (`us-east-2`), sem tocar na instância `garage-flow-shared-postgres`:

1. `create-db-snapshot` manual da instância compartilhada: disponível em ~4,5 min.
2. `restore-db-instance-from-db-snapshot` para `garage-flow-restore-rehearsal` (`db.t4g.micro`, Single-AZ, mesmo subnet group e security group do banco, `--no-publicly-accessible`): disponível em ~7 min, PostgreSQL 16.16, não público.
3. Instância temporária removida (`--skip-final-snapshot`) e snapshot manual excluído; apenas `garage-flow-shared-postgres` permaneceu.

Limites do ensaio: o banco é privado, então a integridade lógica dos dados (tabelas e contagens) não foi consultada a partir da estação local; o ensaio comprova snapshot, restore e disponibilidade do motor. Custo: cerca de 15 minutos de `db.t4g.micro` mais armazenamento de snapshot por minutos, desprezível. Retenção automática atual: 1 dia (limite da conta gratuita), portanto o ponto de restauração realista é o snapshot manual/final.
