-- Apaga as chaves estrangeiras de Fact_Vendas ANTES da carga do facto (Execute SQL Task de Carregar_Fact_Vendas).
-- Idempotente: sem a chave, nao faz nada e nao da erro.
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Fatura' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Data_Fatura]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Pagamento' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Data_Pagamento]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Cliente' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Cliente]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Produto' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Produto]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Fornecedor' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Fornecedor]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Funcionario' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Funcionario]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Moeda' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Moeda]
