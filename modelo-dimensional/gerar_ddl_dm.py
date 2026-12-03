"""Gera modelo-dimensional/04_ddl_data_mart.sql a partir dos scripts do projeto SSIS (um por tabela).
Uso: python -I gerar_ddl_dm.py <raiz_do_repositorio>"""
import sys
from pathlib import Path

raiz = Path(sys.argv[1])
dm = raiz / "ssis" / "MoreRhythm_DW" / "SQL Scripts" / "Data Mart"
qr = raiz / "ssis" / "MoreRhythm_DW" / "SQL Scripts" / "Queries"
saida = raiz / "modelo-dimensional" / "04_ddl_data_mart.sql"

cabecalho = """/*==============================================================================
  Data Mart de Vendas - More Rhythm, SA
  DDL completo (SQL Server), GERADO a partir dos scripts do projeto SSIS:
    ssis/MoreRhythm_DW/SQL Scripts/Data Mart (um script .sql por tabela, ordem alfabetica = ordem do pacote Criar_DM)
    ssis/MoreRhythm_DW/SQL Scripts/Queries/CreateFKs.sql
  Nao editar aqui: alterar o script da tabela e voltar a gerar (modelo-dimensional/gerar_ddl_dm.py).
  Servem os testes (06_testes_data_mart.sql) e o anexo do relatorio; no projeto, o DDL e executado por Criar_DM.
  Convencao SCD2 (laboratorio): Data_Fim = NULL na versao corrente; sem hashes.
  O nome da base de dados e configuravel no projeto SSIS (parametro DataMartDBName); aqui MoreRhythm_DM.
==============================================================================*/
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
IF DB_ID(N'MoreRhythm_DM') IS NULL
    CREATE DATABASE MoreRhythm_DM;
GO
USE MoreRhythm_DM;
GO
"""

partes = [cabecalho]
for f in sorted(dm.glob("*.sql"), key=lambda p: p.name.lower()):
    partes.append(f"/*---- {f.name} ----*/\n{f.read_text(encoding='utf-8').rstrip()}\nGO\n")
partes.append(f"/*---- Queries/CreateFKs.sql (corre depois da carga do facto; aqui, no fim do DDL) ----*/\n"
              f"{(qr / 'CreateFKs.sql').read_text(encoding='utf-8').rstrip()}\nGO\n")
partes.append("""/*---- Dim_Moeda: EUR e GBP (no projeto, carregada por Carregar_Dim_Data) ----*/
IF NOT EXISTS (SELECT 1 FROM dbo.Dim_Moeda WHERE Codigo_ISO = 'EUR') INSERT INTO dbo.Dim_Moeda (Codigo_ISO, Nome, Simbolo) VALUES ('EUR', N'Euro', N'€');
IF NOT EXISTS (SELECT 1 FROM dbo.Dim_Moeda WHERE Codigo_ISO = 'GBP') INSERT INTO dbo.Dim_Moeda (Codigo_ISO, Nome, Simbolo) VALUES ('GBP', N'Libra esterlina', N'£');
GO
""")
saida.write_text("\n".join(partes), encoding="utf-8", newline="\n")
print("escrito", saida, saida.stat().st_size, "bytes")
