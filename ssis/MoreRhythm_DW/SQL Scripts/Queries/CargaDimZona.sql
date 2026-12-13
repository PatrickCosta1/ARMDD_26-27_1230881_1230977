-- Data Mart: carga de Dim_Zona (tipo 1, sem SCD: decisao de modelacao). Corre sobre a base do Data Mart e le a staging pelo
-- sinonimo dbo.syn_stg_zones (criado por Carregar_Dim_Zona). Pais derivado: Espanha se a zona for Espanha, senao Portugal.
-- Idempotente: so insere zonas novas e corrige nome/pais; nunca apaga. O membro desconhecido (SK -1) nao e tocado.
SET NOCOUNT ON;
SET XACT_ABORT ON;

MERGE dbo.Dim_Zona AS d
USING (
	SELECT z.code AS BK_Zona,
		ISNULL(NULLIF(LTRIM(RTRIM(z.zone)), ''), N'Desconhecida') AS Zona,
		CASE WHEN LTRIM(RTRIM(z.zone)) = 'Espanha' THEN N'Espanha' ELSE N'Portugal' END AS Pais
	FROM dbo.syn_stg_zones z
) AS s ON d.BK_Zona = s.BK_Zona
WHEN MATCHED AND (d.Zona <> s.Zona OR d.Pais <> s.Pais) THEN
	UPDATE SET Zona = s.Zona, Pais = s.Pais
WHEN NOT MATCHED BY TARGET THEN
	INSERT (BK_Zona, Zona, Pais) VALUES (s.BK_Zona, s.Zona, s.Pais);
