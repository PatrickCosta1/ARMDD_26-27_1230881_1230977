# Arquitetura final

![Arquitetura final do armazém de dados](../diagrama_arquitetura_final.svg)

A arquitetura tem quatro camadas, ligadas por um processo ETL num *Integration Services Project* do Visual Studio. Em relação à 1.ª parte, a limpeza deixou de ser uma etapa própria da *staging area* e passou a fazer-se na carga das dimensões e do facto, e foi acrescentada a camada de exploração, o Power BI.

| Camada | Base de dados | Função | Justificação |
|---|---|---|---|
| Sistema operacional | `MoreRhythm` | Origem. É só lida, nunca alterada | Continua a servir a empresa; as colunas de auditoria (`create_*`, `last_update_*`) permitem extrair só o que mudou |
| Staging Area | `MoreRhythm_STG` | Guarda a cópia dos registos extraídos, os registos rejeitados e o mapa dos clientes duplicados | O enunciado manda guardar aqui o que não se corrige automaticamente; os utilizadores não lhe acedem |
| Data Mart | `MoreRhythm_DM` | Esquema em estrela com duas tabelas de factos e as dimensões | A estrela é simples de consultar; o detalhe atómico permite análises imprevistas |
| Exploração | Power BI | As 20 análises pedidas | Requisito do enunciado; só lê o *data mart* |

A *staging area* e o *data mart* estão no mesmo servidor, em duas bases de dados, como o enunciado indica. Adotou-se a arquitetura BUS de Kimball e não a *Corporate Information Factory*: o trabalho é um único *data mart*, de um só processo de negócio, e a BUS é *bottom-up*, com menos complexidade e custo iniciais, enquanto a *Corporate Information Factory* exigiria antes um armazém central normalizado. Na terminologia de Kimball, a *back room* é a *staging area* com o ETL, a área de apresentação é o *data mart* atómico, e a *front room* é o Power BI. As dimensões podem ser reutilizadas por outros processos de negócio, como as compras e os movimentos de stock, cujas tabelas a *staging area* já copia: a arquitetura BUS permite juntar mais tarde factos de compras e de stock sem refazer o que existe. Ficam fora por restrição do âmbito do enunciado e não por impossibilidade de modelação.

## Fluxo de uma execução

O pacote `Main` executa, por esta ordem, os pacotes do projeto:

1. **Criar as bases e as tabelas** (`Criar_SA`, `Criar_DM`): criam a base de dados e as tabelas que ainda não existam, sem apagar nada do que existe.
2. **Calendário e taxas de câmbio** (`Carregar_Dim_Data`, `Carregar_Fact_Taxa_Cambio`): só inserem o que ainda não existe.
3. **Extração** (`Extrair_Origem`): abre um lote em `stg_load_control`, copia as 12 tabelas de origem para a *staging area* (só o que mudou, nas tabelas de negócio) e fecha o lote.
4. **Zonas e deteção de duplicados** (`Carregar_Dim_Zona`, `Detetar_Duplicados_Clientes`): correm em paralelo; os duplicados ficam no mapa `stg_customer_duplicate_groups`.
5. **Dimensões de negócio** (`Carregar_Dim_Funcionario`, `Carregar_Dim_Fornecedor`, `Carregar_Dim_Produto`, em paralelo) e `Carregar_Dim_Cliente`, que corre assim que o funcionário (o vendedor do cliente) e a zona estão carregados, sem esperar pelo fornecedor nem pelo produto. O fornecedor também espera pela zona.
6. **Facto** (`Carregar_Fact_Vendas`): apaga as chaves estrangeiras, carrega o facto e recria-as.

Cada passo tem uma restrição de precedência de sucesso: se um pacote falha, os seguintes não correm e a `Main` termina com erro.

## Parâmetros e ligações

Nenhum pacote tem servidores, bases de dados ou caminhos fixos: tudo vem de parâmetros do projeto (`Project.params`), ligados às propriedades dos gestores de ligação por expressões.

| Parâmetro | Conteúdo |
|---|---|
| `OrigemServerName` | Servidor da base do sistema operacional |
| `OrigemDBName` | Base do sistema operacional (`MoreRhythm`) |
| `ServerName` | Servidor da *staging area* e do *data mart* (o mesmo) |
| `StagingAreaDBName` | Base da *staging area* (`MoreRhythm_STG`) |
| `DataMartDBName` | Base do *data mart* (`MoreRhythm_DM`) |
| `PackagePath` | Pasta do projeto, de onde se lêem os *scripts* SQL |

As ligações são `Origem`, `StagingArea`, `DataMart` e `master` (esta só para criar as bases). Os *scripts* de carga correm sobre a base do *data mart* e leem a *staging area* por sinónimos (`syn_stg_*` e `syn_dqp_*`), criados no início de cada pacote com o nome da base vindo do parâmetro `StagingAreaDBName`; assim nenhum *script* tem nomes de bases de dados escritos. Trocar os parâmetros das bases basta para correr o projeto sobre outras bases, o que se usou nos testes em bases descartáveis (`docs/evidencias_execucao.md`).
