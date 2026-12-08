# Guia de skills e agentes para a Parte 2

Escrito a 08/12/2026 (D8 do plano). Serve para decidir, **antes de cada implementação**, que skill ou agente vale a pena usar e quando. Não substitui o `PLANO_PARTE2.md`: o plano diz *o quê*, este ficheiro diz *com que apoio*.

## 1. Estado a 08/12 face ao plano

| Área | Feito (no `main`) | Em ramo, sem fundir | Por fazer |
|---|---|---|---|
| Infraestrutura (Patrick) | P01 a P09: esqueleto, 20 scripts do staging, `Criar_SA`, `Extrair_Origem` completo (12 tabelas, incremental, lote fechado), `Project.params` fora do git | `Main.dtsx` completo, **local e por commitar** (P19) | P10 |
| Patrick, SSIS | G2 e G3 cumpridos (`Main` corre 2 vezes, contagens iguais à origem) | | **P11 a P18** (duplicados, `Dim_Cliente`, facto), P19, P20 |
| Leonor | L01 a L06: modelo, 9 tabelas do DM, `Criar_DM`, testes (PR #6 fundido) | `l-dim-data` (L07), `l-fact-taxa-cambio` (L08), sem PR aberto | L09 a L31 (dimensões, testes, volume, implantação) |
| Power BI | | | 20 análises (P21 a P25, L19 a L24) |
| Relatório e entrega | `relatorio/` da Parte 1 | | P26 a P31, L25 a L31 |

**Leitura honesta:** o plano previa as dimensões a carregar em 06/12 e o facto em 07/12. Hoje (D8) o último commit do Patrick no `main` é de 03/12. Faltam cerca de 60 h do Patrick para 4 dias úteis até ao congelamento (sex 11/12). O prazo (13/12 23h59, 20% por dia) não mexe. Por isso a regra deste guia é: **skills só quando poupam tempo ou apanham erros caros**. Nada de cerimónia.

## 2. O que as skills não cobrem

- Não há nenhuma skill de **SSIS, SQL Server ou Power BI**. As skills ECC de bases de dados são sobretudo PostgreSQL (`postgres-patterns`, `database-migrations`, `jpa-patterns`): ignorar. O `ecc:database-reviewer` serve só para princípios gerais (índices, constraints, chaves).
- Eu não abro o Visual Studio nem o Power BI Desktop. **O Patrick faz o build (Ctrl+Shift+B) e constrói os visuais.** Eu gero/edito o XML dos `.dtsx` (via gerador em Python), escrevo as queries `AN*.sql`, corro DTExec e `sqlcmd` e verifico resultados.
- Um `.dtsx` grande (o `Extrair_Origem.dtsx` tem 583 KB) **nunca se lê inteiro**. Edita-se o gerador e verifica-se por execução.

## 3. O ciclo por implementação

| Passo | O que fazer | Skill / ferramenta | Quando saltar |
|---|---|---|---|
| 1. Antes | Reler a linha do plano (tarefa + verificação) e as regras R01 a R11 | `PLANO_PARTE2.md`, `mappings/` | nunca |
| 2. Pesquisar | Ver se o laboratório (`Data Mart.zip`, tutoriais Ex.4, 6, 8) já resolve o padrão | `ecc:search-first` | tarefa trivial |
| 3. Planear | Plano curto para tarefas com mais de 2 h (`Fact_Vendas`, `Dim_Cliente`, duplicados) | `ecc:plan` | tarefas até 1 h |
| 4. Teste primeiro | Escrever o teste SQL (resultado esperado) antes do pacote: contagens, frete, 3 pares de duplicados | `ecc:tdd-workflow`, adaptado a T-SQL (padrão de `mappings/06_testes_staging.sql`) | doc, relatório |
| 5. Implementar | Gerador Python, query em `SQL Scripts\Queries`, pacote. Sem abstrações extra | modo `ponytail` (ativo) | |
| 6. Verificar | Build no VS, `DTExec` 2 vezes, `sqlcmd` aos testes, comparar com a origem | `ecc:verification-loop` | nunca |
| 7. Rever | Ler o diff: regras de negócio, rejeições a ir para DQP, nada de `C:\` | `/code-review` (diff local) ou `ponytail:ponytail-review`; `ecc:silent-failure-hunter` nas cargas | mudanças de uma linha |
| 8. Documentar | Atualizar `mappings/`, `ESTADO_PATRICK_PARTE2.md`, secção do relatório | `ecc:update-docs` | |
| 9. Commit | Uma alteração lógica por commit, `.dtsx` sozinho, prefixo do plano (`SSIS:`, `Testes:`, `Docs:`...) | `ecc:conventional-commit-review` só para verificar a mensagem | |

**Commits:** só o Patrick decide quando, e eu só os faço a pedido dele. Os prefixos do plano (`SSIS:`, `Modelo:`, ...) **prevalecem** sobre o formato `feat:`/`fix:` do ECC. Antes de commitar: `git pull --rebase`, build sem erros e o teste da coluna "Verificação" do plano.

## 4. Tarefa a tarefa (o que falta ao Patrick)

| Tarefa | Risco | Apoio recomendado |
|---|---|---|
| P10 `source-to-staging.md` | baixo | `ecc:update-docs`; colunas geradas a partir de `INFORMATION_SCHEMA` e não escritas à mão |
| P11/P12 Duplicados (Fuzzy Lookup/Grouping) | **alto** | `ecc:search-first` (Ex.8 do laboratório); `ecc:plan`; teste primeiro: `ssis/tests/duplicados_esperados.sql` com os 3 pares (10/18, 8/22, 5/26) e nenhum falso positivo. Se não calibrar, aplicar o plano B do §12 do plano |
| P13/P14 `Dim_Cliente` (SCD, DQP) | alto | `ecc:plan`; teste do SCD (mudar cidade, esperar 2 versões); `ecc:silent-failure-hunter` nas rejeições R02/R03 (nada de rejeitado entra no DM) |
| P15 Frete alocado | médio (erro financeiro) | `ecc:tdd-workflow`: `ssis/tests/frete_soma.sql` primeiro (soma por fatura = `shipping_cost`, diferença 0,000000, caso soma 0, resíduo na última linha); depois a query |
| P16 a P18 `Carregar_Fact_Vendas` | **alto** | `ecc:plan`; `ecc:database-reviewer` (PK composta, índices, FK criadas depois da carga); `ecc:verification-loop` (82 carregadas, 11 rejeitadas, 2.ª execução 0/0); `ecc:silent-failure-hunter` |
| P19/P20 `Main` e evidências | médio | `ecc:verification-loop`: apagar as 2 BD, `Main` do zero, repetir; contagens e tempos dos logs reais; `headroom` para os logs enormes do DTExec |
| P21 a P25 Power BI | médio | Eu escrevo as consultas `AN*.sql` e a lógica das medidas DAX; o Patrick constrói os visuais. A skill `dataviz` ajuda a escolher o visual e a paleta (matriz, treemap, drill down). Regra do plano: valor do visual = valor da consulta |
| P26 a P29 Relatório | médio | `relatorio/build_relatorio.py`; `ecc:docs-governance` para consistência; `ecc:architecture-decision-records` para D1 a D6 ("justificação das opções" exigida no enunciado) |
| P30/P31 ZIP | médio (20% por dia) | `ecc:verification-loop` em pasta nova; `ecc:security-review` limitado a: sem `C:\`, sem palavras-passe, sem `bin`/`obj`/`.vs` |

## 5. Quando usar agentes

Os agentes gastam mais tokens e começam do zero. **Só os lanço se o Patrick pedir.** Úteis neste projeto:

- `Explore`: pesquisas largas no repositório (por exemplo, todos os `C:\` nos pacotes).
- `ecc:planner` / `ecc:architect`: desenho de `Fact_Vendas` e dos Lookups, se quiseres uma segunda opinião.
- `ecc:silent-failure-hunter`: erros engolidos em fluxos de carga e lotes que ficam em `RUNNING` (já há lotes antigos nessa situação).
- `ecc:performance-optimizer`: se o componente SCD for lento (tarefa L17, volume).
- `ecc:pr-test-analyzer`: rever se os testes da Leonor cobrem o que importa antes de fundir um PR.

Ignorar os agentes de linguagens que não usamos (Go, Rust, Java, Kotlin, Swift, PHP, React, ...).

## 6. Cuidados específicos

1. **Humanizer e IA:** pode ser usado para limpar o estilo do relatório. A secção `11_ia.md` (utilização de ferramentas de IA) é obrigatória e tem de dizer a verdade. A humanização não se usa para a esconder.
2. **Factos antes de texto:** no relatório, números e capturas vêm dos logs reais (P20), nunca do plano.
3. **Hooks do ECC:** o primeiro `PowerShell`/`Bash` da sessão e os comandos destrutivos pedem uma frase de contexto. É normal, não é erro.
4. **Conta `gh`:** o `gh` está autenticado como `Patrick-Costa1605` e não consegue fundir PR no repositório `PatrickCosta1`. Fundir pela página do GitHub ou com `git merge` local e push.
5. **Contexto:** sessões longas perdem detalhe. Guardar o estado em `ESTADO_PATRICK_PARTE2.md` no fim de cada bloco de trabalho (`ecc:strategic-compact` quando o contexto encher).
6. **Memória do claude-mem:** a captura pode pausar por quota. Não depender dela para decisões; ficam no plano e no estado.

## 7. Se o tempo não chegar (para decidir hoje)

Ordem de valor para a nota e para o requisito obrigatório do enunciado, do mais para o menos crítico:

1. `Main` corre do zero 2 vezes (P19), com `Carregar_Fact_Vendas` carregado e idempotente (P16 a P18).
2. `Dim_Cliente` com SCD e DQP (P13, P14); duplicados com Fuzzy (P11, P12).
3. 20 análises em Power BI, com consulta e captura.
4. Relatório final em PDF e ZIP verificado em pasta nova.
5. Melhorias opcionais (L17 volume, avaliações extra).

Sugestão: pedir à Leonor, hoje, o estado das dimensões dela (L10, L11, L13) e a fusão dos ramos `l-dim-data` e `l-fact-taxa-cambio`, porque o facto do Patrick depende de todas as dimensões carregadas.
