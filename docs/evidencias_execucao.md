# Evidências da execução ponta a ponta (P20)

Execução de 09/12/2026, no SQL Server local (`MSSQLSERVER26`), com o projeto compilado (`MoreRhythm_DW.ispac`, 0 erros, 0 avisos) e o `DTExec`. Todos os números saem dos logs e das consultas abaixo; nada foi estimado.

## 1. A `Main` corre do zero, duas vezes

Procedimento: apagar `MoreRhythm_STG` e `MoreRhythm_DM`; correr `Main.dtsx`; correr outra vez sem tocar em nada.

| Execução | Estado | Duração |
|---|---|---|
| 1.ª (bases novas) | `DTSER_SUCCESS`, exit 0 | 16 s |
| 2.ª (sem alterações) | `DTSER_SUCCESS`, exit 0 | 7 s |

Ordem da `Main`: `Criar_SA` → `Criar_DM` → `Carregar_Dim_Data` → `Carregar_Fact_Taxa_Cambio` → `Extrair_Origem` → (`Carregar_Dim_Zona` ∥ `Detetar_Duplicados_Clientes`) → `Carregar_Dim_Funcionario` ∥ `Carregar_Dim_Fornecedor` ∥ `Carregar_Dim_Produto` → `Carregar_Dim_Cliente` → `Carregar_Fact_Vendas`.

Lotes em `stg_load_control`: o lote 1 extraiu 1 057 linhas e o lote 2 extraiu 836. A diferença é a extração incremental: as tabelas de referência (sem datas de auditoria) e os registos sem datas voltam sempre; as tabelas de negócio só trazem o que mudou desde o último lote `SUCCEEDED`. Ambos terminaram em `SUCCEEDED`.

## 2. Contagens no Data Mart depois das duas execuções

| Tabela | Linhas | Nota |
|---|---|---|
| `Dim_Data` | 5 845 | inclui o membro «Sem data» (SK −1) |
| `Dim_Moeda` | 2 | EUR e GBP |
| `Fact_Taxa_Cambio` | 23 376 | |
| `Dim_Zona` | 6 | 5 zonas + membro desconhecido |
| `Dim_Cliente` | 22 | 21 clientes + membro desconhecido; 26 de origem − 3 absorvidos − 2 rejeitados (R03) |
| `Dim_Produto` | 66 | 65 produtos + membro desconhecido (67 de origem − `Z001` e `CORSR`, R04) |
| `Dim_Fornecedor` | 13 | |
| `Dim_Funcionario` | 7 | |
| `Fact_Vendas` | **82** | a 2.ª execução não inseriu nem atualizou linhas |

Rejeições (`dqp_*` na staging): `dqp_customers` 2 (R03, clientes 2 e 20), `dqp_suplliers` 2, `dqp_products` 2, `dqp_invoices` 7 faturas (R06 ×4, R07 ×1, R11 ×2) e `dqp_invoices_lines` 11 linhas. 93 linhas de origem = 82 no facto + 11 rejeitadas, o mesmo resultado do protótipo da Parte 1.

## 3. Testes executados

| Teste | Onde corre | Resultado |
|---|---|---|
| `mappings/06_testes_staging.sql` | bases reais | 23 de 23 OK |
| `ssis/tests/duplicados_esperados.sql` | bases reais | 6 de 6 OK |
| `ssis/tests/reconciliacao_facto.sql` | bases reais | 12 de 12 OK |
| `ssis/tests/frete_soma.sql` | bases reais | 30 faturas, soma do frete alocado = `shipping_cost`, diferença 0 |
| `ssis/tests/incremental_facto.sql` (fases 1 a 3) | `tmp_*` | 5 de 5 OK |
| `ssis/tests/incremental_facto.sql` (fase 4, idempotência) | `tmp_*` | 2 de 2 OK |
| `ssis/tests/scd_funcionario_fornecedor.sql` | `tmp_*` | 15 de 15 OK |
| `ssis/tests/scd_produto.sql` | `tmp_*` (bases novas) | 8 de 8 OK |

O teste 2.03 de `modelo-dimensional/06_testes_data_mart.sql` («não há taxas com GBP até `Carregar_Fact_Taxa_Cambio`») só é válido antes de a taxa ser carregada; com o Data Mart carregado falha por desenho (LP14 do plano).

## 4. Como se repete

Bases reais, a partir de `ssis\MoreRhythm_DW`:

```
DTExec.exe /Project bin\Development\MoreRhythm_DW.ispac /Package Main.dtsx
```

Bases `tmp_`: o `DTExec` não aceita `/Par` fora do SSISDB. Copia-se o `.ispac` para uma pasta temporária e trocam-se, só na cópia, os valores de `StagingAreaDBName`, `DataMartDBName` e `OrigemDBName` em `Project.params`; as bases `tmp_*` criam-se a partir da origem (`SELECT INTO` de cada tabela). O projeto e o `.ispac` originais não se alteram.

## 5. Execução no catálogo SSISDB (10/12/2026)

Catálogo `SSISDB` criado, pasta `ARMDD`, projeto implantado em `/SSISDB/ARMDD/MoreRhythm_DW` e `Main.dtsx` executado com os seis parâmetros do projeto (`PackagePath` = `C:\ARMDD\MoreRhythm_DW`). Operação 2: estado Êxito, 17:59:29 a 18:00:07 (38,792 s). Resultado: `Fact_Vendas` 82, `Dim_Cliente` 22, `Dim_Data` 5 845, `Fact_Taxa_Cambio` 23 376; lote 9 `SUCCEEDED` (836 linhas extraídas).

Capturas: `docs/img/ssis_build.png` (Rebuild All, 0 erros), `docs/img/ssis_deploy.png` (implantação) e `docs/img/ssis_execucao_ssisdb.png` (relatório da execução).

Job do SQL Agent `MoreRhythm_DW diario` (criado com `ssis/deploy/agent_job.sql`, agenda diária às 02:00): arranque manual a 10/12/2026 às 18:13:50, passo «Executar Main» com êxito em 13 s. Depois, `Fact_Vendas` 82, `Dim_Cliente` 22, lote 10 `SUCCEEDED` (836 linhas): sem alterações aos dados. Captura: `docs/img/ssis_job_agent.png`.

R05 (10/12/2026): o pacote `Extrair_Origem` tem uma tarefa Execute SQL «Rejeitar linhas de compra sem produto» no contentor das compras. Depois de duas execuções da `Main` com a tarefa, `dqp_purchases_lines` tem 12 linhas distintas com a regra R05 (sem duplicar), `Fact_Vendas` continua com 82 linhas e `Dim_Cliente` com 22, e a reconciliação passa 12 de 12.

Depois de implantar a versão com a R05 no catálogo (18:50), a `Main` executada no `SSISDB` (execução 5, 18:51:22 a 18:51:43) terminou com êxito e `dqp_purchases_lines` manteve as 12 linhas. Captura: `docs/img/ssis_r05_tarefa.png`.
