-- Staging: tabela de apoio das taxas de cambio (padrao "StoreName_Lookup" dos exercicios).
-- A origem so tem valores em euros, por isso as taxas GBP/EUR sao ILUSTRATIVAS (1 GBP = 1,15 EUR, constantes em
-- todos os dias) e estao documentadas em docs/taxas_cambio.md. Para usar taxas reais basta alterar estas linhas.
-- NAO e esvaziada (e uma tabela de parametros) e os dados so sao inseridos se ainda nao existirem.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_taxa_cambio_lookup')
	CREATE TABLE [dbo].[stg_taxa_cambio_lookup]
	(
		[moeda_origem] char(3) NOT NULL,
		[moeda_destino] char(3) NOT NULL,
		[taxa_cambio] decimal(18,8) NOT NULL,         -- 1 unidade da moeda de origem = X unidades da de destino
		CONSTRAINT [PK_stg_taxa_cambio_lookup] PRIMARY KEY CLUSTERED ([moeda_origem], [moeda_destino]),
		CONSTRAINT [CK_stg_taxa_cambio_positiva] CHECK ([taxa_cambio] > 0)
	)

INSERT INTO [dbo].[stg_taxa_cambio_lookup] ([moeda_origem], [moeda_destino], [taxa_cambio])
SELECT v.[moeda_origem], v.[moeda_destino], v.[taxa_cambio]
FROM (VALUES ('EUR', 'EUR', 1.0), ('GBP', 'GBP', 1.0), ('GBP', 'EUR', 1.15), ('EUR', 'GBP', 0.86956522))
	AS v ([moeda_origem], [moeda_destino], [taxa_cambio])
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[stg_taxa_cambio_lookup] t
	WHERE t.[moeda_origem] = v.[moeda_origem] AND t.[moeda_destino] = v.[moeda_destino])
