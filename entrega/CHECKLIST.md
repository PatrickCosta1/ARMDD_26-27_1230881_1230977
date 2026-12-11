# Checklist de entrega

Estado a 10/12/2026. `[x]` = verificado (com a verificação indicada); `[ ]` = por fazer ou por verificar. Só se marca o que foi verificado de facto.

- [x] ZIP `1230881_1230977.zip` com o **relatório final (PDF)** e o **projeto Integration Services**, sem `bin`, `obj`, `.vs`, `.user`. *Gerado a 10/12 em `entrega/1230881_1230977.zip` (fora do Git, 74 ficheiros): PDF, `ssis/`, `LEIA-ME.txt` e `Project.params` genérico (valores do `.exemplo`); sem `bin`, `obj`, `.vs`, `.user`. Validado: extraído para pasta nova, `PackagePath` ajustado, *Rebuild All* OK e `Main` do zero com 82 linhas no facto. Regenerar se algo mudar.*
- [x] Repositório `ARMDD_26-27_1230881_1230977` com toda a documentação e o projeto; **docente da PL com acesso**; commits dos dois visíveis. *(Commits: Patrick 75, Leonor 53, verificado a 10/12. Colaboradores: `FRS-ISEP` e `Leonorbuefixe12`; `FRS-ISEP` confirmado como docente da PL pelo Patrick a 10/12.)*
- [x] Sem caminhos absolutos em nenhum componente. *Verificado a 10/12: nenhum caminho absoluto em `.dtsx`, `.conmgr` e `.dtproj`; os caminhos vêm do parâmetro `PackagePath`. Os de `obj/Development` são artefactos de compilação, fora do Git e do ZIP.*
- [x] 6 parâmetros: `OrigemServerName`, `OrigemDBName`, `ServerName`, `StagingAreaDBName`, `DataMartDBName` e `PackagePath`; as três ligações usam-nos por expressões. *Verificado a 10/12.*
- [x] `Main` corre **do zero** (sem as BD) e uma 2.ª vez sem erros nem duplicados. *Verificado a 09/12 (`docs/evidencias_execucao.md`) e a 10/12 no catálogo `SSISDB` e pelo Job do SQL Agent (capturas em `docs/img/ssis_*.png`).*
- [x] Rejeições em tabelas DQP, nenhum registo com problema no DM. *Reconciliação 12 de 12 OK a 10/12 (93 linhas da origem = 82 no facto + 11 rejeitadas); R05: 12 linhas de compra sem produto em `dqp_purchases_lines`.*
- [x] 3 duplicados de clientes consolidados pelos componentes Fuzzy. *Pares 10/18, 8/22 e 5/26 (`docs/duplicados_calibracao.md`).*
- [x] Soma do frete alocado por fatura = frete da fatura; total por fatura reconcilia com `final_total`. *Verificado a 10/12: 30 faturas, 0 diferenças.*
- [x] 20 análises em Power BI, cada uma com consulta e captura no relatório. *`.pbix` com as páginas AN01 a AN20; capturas em `relatorio/img/`. As análises 6 e 10 não têm linhas por falta de dados na amostra (explicado no relatório).*
- [x] Nenhuma referência a `SK_Venda`, *hash*, `ID_Lote_ETL`, `Dim_Taxa_Cambio` no relatório nem nos *scripts* de carga. *Verificado a 10/12: só aparecem em testes que verificam a sua ausência e em `mappings/source-to-staging.md`, assinalado como documento histórico da 1.ª parte.*
- [x] Verificado numa pasta nova. *10/12: clone do GitHub (`5bcdbba`), *Rebuild All* sem erros, `Main` do zero e 2.ª execução (82 linhas, 0 duplicados, lotes 1 057 e 836), reconciliação 12/12, duplicados 6/6, frete 30 faturas sem diferenças.*
- [x] PDF final gerado em LaTeX (103 páginas, 11/12), com índice e lista de figuras clicáveis e referências cruzadas. *Se o texto mudar: `relatorio/latex/LEIA-ME.md` (gerar `saida/main.pdf`) e refazer o ZIP.*
- [ ] Ambos preparados para a discussão oral: cada um sabe explicar **todo** o projeto, não só a sua parte. *(Por fazer: ensaio; incluir a justificação de carregar dimensões e facto com T-SQL em vez dos componentes SCD e Lookup dos laboratórios.)*

## Verificações a repetir no congelamento (sex 11/12)

1. `git pull` do `main` e *Rebuild All* sem erros.
2. `python -I relatorio/gerar_anexo_scripts.py` (42 *scripts*) e construção do relatório com `python -I relatorio/build_relatorio.py final`.
3. `grep` das referências proibidas e dos caminhos absolutos.
4. `Main` do zero, duas vezes; testes (`06_testes_data_mart.sql`, `scd_*.sql`, `duplicados_esperados.sql`, reconciliação, frete e incremental do facto) todos OK.
