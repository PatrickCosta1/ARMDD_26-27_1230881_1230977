# Modelo dimensional final

Esta secção substitui a da 1.ª parte. As alterações face à primeira versão respondem aos apontamentos do docente e à decisão D1: a tabela de factos tem **chave primária composta** (a data da fatura em primeiro lugar, que ajuda a otimização das consultas por data) e deixou de ter chave substituta, *hashes*, identificador de lote e a taxa de câmbio; as medidas passam a incluir o **valor total** (líquido + IVA + frete) em moeda original e em euros; a conversão de moeda passa a ter uma tabela de factos própria, `Fact_Taxa_Cambio`; as dimensões seguem a convenção de vigência do laboratório (`Data_Fim` nula na versão corrente); e a zona é uma dimensão própria, `Dim_Zona`, partilhada por clientes e fornecedores.

@@include ../../modelo-dimensional/03_relatorio_seccao_modelo_dimensional.md shift=1

![Esquema do data mart](../../modelo-dimensional/diagrama_modelo_dimensional.svg)

## Estrutura física

O Data Mart tem 9 tabelas: `Fact_Vendas`, `Fact_Taxa_Cambio`, `Dim_Data`, `Dim_Zona`, `Dim_Cliente`, `Dim_Produto`, `Dim_Fornecedor`, `Dim_Funcionario` e `Dim_Moeda`. Cada tabela é criada por um *script* próprio em `SQL Scripts\Data Mart`, executado pelo pacote `Criar_DM` por ordem alfabética; os *scripts* são idempotentes (só criam o que não existe, nunca apagam nem esvaziam) e a 2.ª execução do pacote não perde dados. Quando o Data Mart é criado há 5 chaves estrangeiras: 3 do facto de câmbio (data e as duas moedas) e 2 da zona (cliente e fornecedor). As do facto de vendas ficam em `CreateFKs.sql` e `DropFKs.sql`, apagadas antes da carga do facto e recriadas no fim, como no laboratório. Cada dimensão de tipo 2 tem um índice não agrupado na chave de negócio, e o facto tem um índice por chave estrangeira e um índice único em `BK_Linha_Fatura`. Cada dimensão tem um membro **Desconhecido** com chave −1 (o facto usa −1 para o produto sem fornecedor e para a data de pagamento em falta).

Os testes do Data Mart (`modelo-dimensional/06_testes_data_mart.sql`) verificam o esquema, as restrições e os membros desconhecidos: **50 de 50** testes passam sobre uma base descartável criada a partir dos *scripts* do projeto.
