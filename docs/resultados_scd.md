# Resultados dos testes de SCD

Bases descartáveis (tmp_*) criadas por `Criar_SA`, `Criar_DM` e `Extrair_Origem`, com as dimensões carregadas pelos pacotes `Carregar_Dim_*`. Os testes alteram linhas da Staging, correm os scripts de carga e verificam o Data Mart (tipo 1: atualiza sem nova versão; tipo 2: fecha a versão corrente e abre outra; repetir sem alterações não mexe em nada). Executados em 08/12/2026.

## scd_funcionario_fornecedor.sql (Dim_Funcionario e Dim_Fornecedor)

```
Id Resultado Teste
-- --------- -----
1 OK F1 6 funcionarios carregados, todos com 1 versao corrente
2 OK F2 email invalido (dois @) passa a NULL nos funcionarios 2 e 5 (R02)
3 OK F3 tipo 1 (nome): sem nova versao, nome atualizado
4 OK F4 tipo 2 (departamento): 2 versoes, anterior fechada, 1 corrente
5 OK F5 repetir sem alteracoes: nenhuma linha nova
6 OK F6 nome do chefe atualizado em todas as versoes dos subordinados
7 OK F7 todos os funcionarios com exatamente 1 versao corrente e vigencia coerente
8 OK S1 12 fornecedores carregados; 3 e 13 (sem zona) rejeitados em dqp_suplliers (R03)
9 OK S2 email vazio passa a NULL e cidade vazia a Desconhecida (R02)
10 OK S3 tipo 1 (email, telefone): sem nova versao, valores atualizados
11 OK S4 tipo 2 (cidade): 2 versoes, anterior fechada, 1 corrente
12 OK S5 tipo 2 (zona): nova versao aponta para a nova SK_Zona
13 OK S6 repetir sem alteracoes: nenhuma linha nova e dqp_suplliers sem duplicados
14 OK S7 fornecedor 3 com zona carrega na dimensao
15 OK S8 todos os fornecedores com exatamente 1 versao corrente e vigencia coerente
Total
-----
15 de 15 testes OK
```

## scd_produto.sql (Dim_Produto)

```
Id Resultado Teste
-- --------- -----
1 OK P1 65 produtos carregados (67 menos Z001 e CORSR), todos com 1 versao corrente
2 OK P2 Z001 e CORSR rejeitados em dqp_products (R04) e ausentes da dimensao
3 OK P3 tipo 1 (designacao): sem nova versao, designacao atualizada
4 OK P4 tipo 2 (taxa de IVA): 2 versoes, anterior fechada com 23, corrente com 6
5 OK P5 repetir sem alteracoes (produtos sem datas incluidos): nenhuma linha nova e dqp_products sem duplicados
6 OK P6 familia renomeada: todos os produtos da familia ganham nova versao com o nome novo
7 OK P7 categoria renomeada: os produtos da categoria ganham nova versao
8 OK P8 todos os produtos com exatamente 1 versao corrente e vigencia coerente
Total
-----
8 de 8 testes OK
```

Total: 23 de 23 testes OK.
