# Checklist de entrega

Estado a 08/12/2026. `[x]` = verificado (com a verificação indicada); `[ ]` = por fazer ou por verificar. Só se marca o que foi verificado de facto.

- [ ] ZIP `1230881_1230977.zip` com o **relatório final (PDF)** e o **projeto Integration Services**, sem `bin`, `obj`, `.vs`, `.user`. *(Por fazer: sáb 12/12. No repositório, `git ls-files` não tem `bin/`, `obj/` nem `.user` no projeto SSIS: verificado.)*
- [ ] Repositório `ARMDD_26-27_1230881_1230977` com toda a documentação e o projeto; **docente da PL com acesso**; commits dos dois visíveis. *(Acesso do docente: por confirmar nas definições do repositório.)*
- [x] Sem caminhos absolutos em nenhum componente. *Verificado: nenhum `C:\` nem `C:/` em `.dtsx`, `.conmgr` e `.dtproj` do `main`; os caminhos vêm do parâmetro `PackagePath`. Repetir depois de fundir todos os PR.*
- [x] 6 parâmetros: `OrigemServerName`, `OrigemDBName`, `ServerName`, `StagingAreaDBName`, `DataMartDBName` e `PackagePath`. *Verificado em `Project.params.exemplo`.*
- [ ] `Main` corre **do zero** (sem as BD) e uma 2.ª vez sem erros nem duplicados. *(Depende da `Main` completa no `main` e do facto.)*
- [ ] Rejeições em tabelas DQP, **nenhum** registo com problema no DM. *(Verificado nas dimensões de Funcionário, Fornecedor e Produto em bases descartáveis: R03 e R04 ficam em `dqp_*`; falta cliente e facto.)*
- [ ] 3 duplicados de clientes consolidados pelos componentes Fuzzy. *(Patrick: `ssis/tests/duplicados_esperados.sql` 6 de 6 OK a 08/12; falta ver a consolidação na `Dim_Cliente`.)*
- [ ] Soma do frete alocado por fatura = frete da fatura; total por fatura reconcilia com `final_total`. *(Depende do facto carregado.)*
- [ ] 20 análises em Power BI, cada uma com consulta e captura no relatório. *(Consultas AN06 a AN10 e AN16 a AN20 escritas e validadas com dados sintéticos; faltam os `.pbix`, as capturas e os resultados reais.)*
- [ ] Nenhuma referência a `SK_Venda`, *hash*, `ID_Lote_ETL`, `Dim_Taxa_Cambio` no relatório nem nos *scripts*. *(Nos scripts SQL do projeto: nenhuma. No mapeamento já está corrigido no PR da L09; ainda há `BK_Cliente_Origem` em `mappings/transformacoes-limpeza.md` (linha 85), a corrigir pelo Patrick. Repetir com `grep` no congelamento.)*
- [ ] Verificado numa pasta nova (clonar, abrir no VS, *Build*, executar). *(Por fazer no congelamento.)*
- [ ] Ambos preparados para a discussão oral: cada um sabe explicar **todo** o projeto, não só a sua parte. *(Por fazer: ensaio.)*

## Verificações a repetir no congelamento (sex 11/12)

1. `git pull` do `main` com todos os PR fundidos e *Rebuild All* sem erros.
2. `python -I relatorio/gerar_anexo_scripts.py` (contagem de *scripts* igual aos ficheiros) e construção do relatório.
3. `grep` das referências proibidas e dos caminhos absolutos.
4. `Main` do zero, duas vezes; testes (`06_testes_data_mart.sql`, `scd_*.sql`, `duplicados_esperados.sql`, reconciliação e incremental do facto) todos OK.
