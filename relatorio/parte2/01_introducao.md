# Introdução e âmbito

O trabalho consiste em construir um *data mart* com as vendas (faturação) da More Rhythm, SA, empresa do Porto que distribui instrumentos musicais em Portugal e, pontualmente, em Espanha. A gestão quer analisar o histórico das vendas a clientes, ao nível de detalhe mais elementar, e o enunciado pede ainda que o modelo aceite outras moedas, com o euro como moeda de uniformização. Este relatório corresponde à 2.ª parte e é a versão final: descreve a arquitetura, o modelo dimensional, a *staging area*, os mapeamentos com a estratégia SCD, os processos ETL implementados no *Integration Services Project*, as 20 análises em Power BI, os testes e a utilização de ferramentas de IA. Substitui o relatório da 1.ª parte.

Os dados são uma amostra da base `MoreRhythm`: 12 tabelas, 1 057 registos, dos quais 37 faturas e 93 linhas de fatura, emitidas entre 31/01/2025 e 01/05/2025. Como a amostra acaba em maio, as análises da primavera e do 2.º trimestre só têm dados de parte do período, e algumas análises (por exemplo as de devoluções ou de fins de semana) ficam vazias. É uma limitação da amostra e não do modelo, e cada caso está assinalado na secção das análises.

## O que mudou desde a 1.ª parte

Na 1.ª parte fizeram-se o *profiling*, o modelo, a *staging area*, os mapeamentos e as regras de limpeza, e a lógica de carga foi experimentada em T-SQL (pasta `prototipo-carga`). Nesta parte construiu-se o processo ETL real, e os comentários do docente à 1.ª parte levaram a alterar o desenho. As principais alterações foram:

- **Tabela de factos sem chave substituta.** `Fact_Vendas` tem chave primária composta (a data da fatura em primeiro lugar, que ajuda as consultas por data) e deixou de ter chave substituta, *hashes*, identificador de lote e a taxa de câmbio. A chave de negócio da linha (`BK_Linha_Fatura`) tem um índice único.
- **Conversão de moeda em tabela de factos própria.** A taxa por dia e par de moedas fica em `Fact_Taxa_Cambio`, e o facto guarda os valores em moeda original e em euros.
- **Zona como dimensão.** `Dim_Zona` é uma dimensão própria, partilhada por clientes e fornecedores. A família e a categoria ficam dentro de `Dim_Produto`.
- **Convenção de vigência do laboratório.** `Data_Fim` é nula na versão corrente, e a comparação para detetar alterações é feita atributo a atributo, sem *hashes*.
- **Staging simplificada.** Cada tabela `stg_<origem>` é uma cópia exata da origem, esvaziada em cada execução, e a limpeza passou para a carga das dimensões e do facto. Os registos rejeitados ficam em tabelas `dqp_<origem>`.
- **Camada de exploração.** O Power BI liga ao *data mart* e implementa as 20 análises, cada uma verificada contra a consulta SQL correspondente.

## Resultados em síntese

Os números abaixo são os da execução de 09/12/2026 (`docs/evidencias_execucao.md`) e repetem-se, com o detalhe, nas secções respetivas.

- O pacote `Main` corre do zero (bases novas) em 16 s e, repetido sem alterações, em 7 s, sem erros e sem alterar nenhuma linha.
- O facto tem **82 linhas** e há **11 linhas rejeitadas** (7 faturas: R06 em 4, R07 em 1 e R11 em 2), o que dá as 93 linhas da origem e é o mesmo resultado do protótipo da 1.ª parte.
- `Dim_Cliente` tem 21 clientes (mais o membro desconhecido): dos 26 de origem saíram 3 duplicados consolidados e 2 rejeitados por falta de zona.
- Os controlos de reconciliação passam (12 de 12), e a soma do frete alocado é igual ao frete da fatura nas 30 faturas carregadas.
- Os testes automáticos passam: 23 de 23 na *staging*, 6 de 6 nos duplicados, 15 de 15 e 8 de 8 nas dimensões, 5 de 5 e 2 de 2 na carga incremental do facto, e 50 de 50 no esquema do *data mart*.

## Organização do relatório e do projeto

O relatório segue a ordem do enunciado: arquitetura, modelo dimensional, *staging area*, mapeamentos e SCD, processo ETL (extração, limpeza e duplicados; dimensões; facto), análises, testes e eficiência, melhoramentos e limitações, e utilização de IA. Os anexos reúnem a matriz de requisitos, o dicionário de dados e as estratégias SCD, e todos os *scripts* SQL criados.

O projeto `MoreRhythm_DW` (Visual Studio, *Integration Services Project*) está na pasta `ssis`; os *scripts* e as consultas dos pacotes estão em `SQL Scripts`, os testes em `ssis/tests` e as 20 consultas das análises em `powerbi/consultas`. O repositório contém o histórico de *commits* de cada elemento do grupo.
