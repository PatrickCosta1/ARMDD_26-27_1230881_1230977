# Melhoramentos possíveis e limitações

## Melhoramentos

- **Partições por data no facto.** O facto tem a data da fatura em primeiro lugar na chave primária; com mais anos de vendas, partir `Fact_Vendas` por ano ou trimestre (função e esquema de partição sobre `SK_Data_Fatura`) permite carregar e arquivar por partição e eliminar partições na leitura.
- **Agregados mensais.** Uma tabela de factos agregada por mês, cliente e categoria acelera as análises de nível alto (por exemplo a análise 9) e deixa a tabela de linha de fatura para o detalhe.
- **Colunas de armazenamento (*columnstore*).** Um índice *columnstore* não agrupado sobre as medidas do facto comprime os dados e acelera agregações com muitas linhas.
- **Correção tardia de duplicados.** Se um duplicado de cliente só for detetado depois de os dois registos estarem carregados, é preciso reapontar as faturas já carregadas para o sobrevivente. Fica especificado, mas não implementado, porque nenhuma carga da amostra o exige.
- **Taxas de câmbio reais.** Hoje as taxas GBP/EUR são ilustrativas (a origem só tem euros). Basta carregar cotações reais na tabela de apoio `stg_taxa_cambio_lookup` (por exemplo as do Banco Central Europeu, uma por dia) e a `Fact_Taxa_Cambio` passa a usá-las; falta definir a regra para os dias sem cotação (fins de semana e feriados).
- **Histórico do fornecedor do produto.** A origem não guarda a relação produto-fornecedor no tempo; se passasse a guardar, poder-se-ia historiar o fornecedor numa dimensão de produto ou numa tabela de ligação.
- **Dimensão Zona com versões.** Hoje o nome da zona é tipo 1 (corrige-se). Se a empresa reorganizar as zonas, a mudança de zona de um cliente já é histórica (tipo 2 em `Dim_Cliente`), mas a redefinição de uma zona não.

## Limitações conhecidas

- **Histórico começa na primeira carga.** A origem regista datas de criação e de alteração, mas não guarda os valores antigos nem as eliminações; os registos apagados na origem não são detetados.
- **Facto não é re-apontado.** O facto liga à versão corrente da dimensão no momento da carga; uma alteração retroativa a uma dimensão não reaponta factos já carregados.
- **Família ou categoria em dimensão vazia.** Um produto novo cuja família não mudou, e sem outro produto da mesma família já no Data Mart, ficaria rejeitado por falta do nome da família na Staging (na carga inicial vêm todas as famílias, e a extração incremental só traz as que mudaram).
- **Estações do ano com datas fixas** (20/03, 21/06, 23/09 e 21/12): em 2025 só o equinócio de setembro difere, por um dia, e a análise com estações (primavera) não é afetada.
- **Taxas de câmbio ilustrativas**, não cotações reais.
- **Limiar do Fuzzy Grouping calibrado com 26 clientes** (0,70): deve ser revalidado se o volume mudar.
- **Dimensões carregadas por *scripts* SQL** e não por fluxos de dados: mais simples e rápidas, mas sem a visualização gráfica dos componentes.
