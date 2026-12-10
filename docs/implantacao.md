# Implantação no SSISDB e execução diária (Job do SQL Agent)

Como pôr o projeto `MoreRhythm_DW` num servidor SQL Server e executá-lo todos os dias às 02:00. Segue o laboratório de implantação (catálogo `SSISDB`, pasta, *deploy*, execução com parâmetros e Job do SQL Agent).

## Estado (verificado nesta máquina de desenvolvimento)

| Passo | Estado |
|---|---|
| Projeto compila e gera `bin/Development/MoreRhythm_DW.ispac` | Feito (*Rebuild All*, 0 erros) |
| Pacotes executados com `DTExec` a partir do `.ispac` (modo projeto) | Feito, um a um |
| Script `ssis/deploy/agent_job.sql` | Sintaxe validada: o job, o passo e a agenda criam-se (dentro de uma transação desfeita no fim) |
| Catálogo `SSISDB`, pasta `ARMDD`, *deploy* e execução da `Main` com parâmetros | Feito a 10/12/2026 (Êxito, 38,8 s; capturas `ssis_build.png`, `ssis_deploy.png` e `ssis_execucao_ssisdb.png` em `docs/img/`) |
| Serviço SQL Server Agent | A correr (iniciado a 10/12/2026) |
| Job `MoreRhythm_DW diario`: criação e execução manual | Feito a 10/12/2026 (êxito em 13 s; captura `ssis_job_agent.png` em `docs/img/`) |

Os passos 1 a 6 abaixo foram executados. Nota: nesta máquina o `sqlcmd -i` falhou e o `-v` com `C:` foi mal interpretado, pelo que o `agent_job.sql` se correu com os valores já substituídos e lido por *stdin*; no SSMS em modo SQLCMD (como no passo 6) funciona como descrito.

## 1. Criar o catálogo SSISDB

No SSMS: *Integration Services Catalogs* → botão direito → *Create Catalog*. Ativar o CLR, escolher uma palavra-passe de chave (guardada fora do repositório) e criar. Fica a base de dados `SSISDB`.

## 2. Criar a pasta

Dentro do catálogo: botão direito em *SSISDB* → *Create Folder* → nome `ARMDD`.

## 3. Implantar o projeto

No Visual Studio: botão direito no projeto → *Deploy* → servidor `localhost` → caminho `/SSISDB/ARMDD/MoreRhythm_DW`. (Alternativa: o assistente `isdeploymentwizard.exe` sobre `bin/Development/MoreRhythm_DW.ispac`.) O projeto implantado traz os 6 parâmetros: `OrigemServerName`, `OrigemDBName`, `ServerName`, `StagingAreaDBName`, `DataMartDBName` e `PackagePath`.

## 4. Pasta dos scripts SQL no servidor

Os pacotes lêem os scripts de `SQL Scripts\Staging Area`, `SQL Scripts\Data Mart` e `SQL Scripts\Queries` através do parâmetro `PackagePath`. No servidor, copiar a pasta `SQL Scripts` para um caminho fixo (por exemplo `C:\ARMDD\MoreRhythm_DW\SQL Scripts`) e usar esse caminho (`C:\ARMDD\MoreRhythm_DW`) como valor de `PackagePath`. A conta do SQL Server Agent tem de ler essa pasta.

## 5. Execução manual com parâmetros

*SSISDB* → `ARMDD` → `MoreRhythm_DW` → *Packages* → `Main.dtsx` → botão direito → *Execute* → preencher os parâmetros do projeto (servidor, bases de dados e `PackagePath`) → *OK*. Ver o relatório em *Reports → All Executions*: a `Main` corre do zero (sem as bases) e uma 2.ª vez sem erros nem duplicados.

## 6. Job do SQL Agent diário às 02:00

O script [`ssis/deploy/agent_job.sql`](../ssis/deploy/agent_job.sql) cria o job `MoreRhythm_DW diario` com um passo do tipo SSIS que executa `\SSISDB\ARMDD\MoreRhythm_DW\Main.dtsx` com os 6 parâmetros e uma agenda diária às 02:00. É idempotente (apaga e recria o job). Correr em modo SQLCMD (no SSMS: *Query → SQLCMD Mode*), definindo antes as variáveis:

```
:setvar SERVIDOR "localhost"
:setvar ORIGEM_BD "MoreRhythm"
:setvar STAGING_BD "MoreRhythm_STG"
:setvar DM_BD "MoreRhythm_DM"
:setvar SCRIPTS "C:\ARMDD\MoreRhythm_DW"
:r ssis\deploy\agent_job.sql
```

Pela linha de comandos (`sqlcmd -v`) o valor de `SCRIPTS` com `C:` pode ser mal interpretado nalgumas versões do `sqlcmd`; nesse caso usar o modo SQLCMD do SSMS como acima. Depois: iniciar o serviço **SQL Server Agent**, *SQL Server Agent → Jobs → MoreRhythm_DW diario* → *Start Job at Step...* para validar uma execução, e ver o histórico (*View History*). O resultado do histórico e as capturas guardam-se em `docs/img/`.

## 7. Verificações depois de executar

- `stg_load_control` tem o lote em `SUCCEEDED`.
- Contagens do Data Mart iguais às esperadas (dimensões carregadas, 5 844 dias em `Dim_Data`, 23 376 linhas em `Fact_Taxa_Cambio`).
- Uma 2.ª execução não altera as dimensões nem o facto (ver `ssis/tests/`).
