-- Chaves estrangeiras de Dim_Cliente e Dim_Fornecedor para Dim_Zona.
-- Fica na pasta Data Mart: corre depois de todos os CreateDim* e CreateFact* (ordem alfabetica) e antes de
-- InsertUnknownMembers.sql. Nao e apagada na carga (so as FK do facto de vendas o sao). Idempotente.
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Cliente_Zona' AND parent_object_id = OBJECT_ID('dbo.Dim_Cliente'))
	ALTER TABLE [dbo].[Dim_Cliente] ADD CONSTRAINT [FK_Cliente_Zona] FOREIGN KEY ([SK_Zona]) REFERENCES [dbo].[Dim_Zona] ([SK_Zona])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fornecedor_Zona' AND parent_object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	ALTER TABLE [dbo].[Dim_Fornecedor] ADD CONSTRAINT [FK_Fornecedor_Zona] FOREIGN KEY ([SK_Zona]) REFERENCES [dbo].[Dim_Zona] ([SK_Zona])
