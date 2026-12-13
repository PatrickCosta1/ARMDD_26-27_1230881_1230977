-- Data Mart: dimensao Zona (Norte, Centro, Sul, Ilhas, Espanha), partilhada por clientes e fornecedores.
-- Decisao de modelacao: a zona e uma dimensao propria ligada por FK (CreateFKDimZona.sql). Sem SCD: o nome so se corrige (tipo 1).
-- Pais derivado da zona. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Zona')
	CREATE TABLE [dbo].[Dim_Zona]
	(
		[SK_Zona] int IDENTITY(1,1) NOT NULL,
		[BK_Zona] numeric(5,0) NOT NULL,              -- zones.code
		[Zona] nvarchar(50) NOT NULL,                 -- zones.zone
		[Pais] nvarchar(30) NOT NULL,                 -- Portugal / Espanha (derivado da zona)
		CONSTRAINT [PK_Dim_Zona] PRIMARY KEY CLUSTERED ([SK_Zona])
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Zona_BK' AND object_id = OBJECT_ID('dbo.Dim_Zona'))
	CREATE UNIQUE NONCLUSTERED INDEX [IX_Dim_Zona_BK] ON [dbo].[Dim_Zona] ([BK_Zona])
