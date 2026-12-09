"""Gera o anexo do relatório com todos os scripts SQL do projeto SSIS (e o glossário).

Uso:  python -I gerar_anexo_scripts.py
Saída: relatorio/parte2/12_anexo_scripts.md

Lê todos os .sql em ssis/MoreRhythm_DW/SQL Scripts (Staging Area, Data Mart e Queries) e escreve cada
um num bloco de código, por pasta e por ordem alfabética (a mesma ordem de execução dos pacotes Criar_*).
No fim confere que o número de scripts no anexo é igual ao número de ficheiros no projeto.
Voltar a correr depois de qualquer alteração aos scripts (e antes do congelamento).
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
SCRIPTS = os.path.join(RAIZ, "ssis", "MoreRhythm_DW", "SQL Scripts")
SAIDA = os.path.join(AQUI, "parte2", "12_anexo_scripts.md")

ORDEM_PASTAS = ["Staging Area", "Data Mart", "Queries"]
DESCRICAO = {
    "Staging Area": "Criação das tabelas da Staging (cópia da origem, tabelas de rejeição `dqp_*` e tabelas de apoio). Executados por `Criar_SA`.",
    "Data Mart": "Criação das dimensões, dos factos e dos membros desconhecidos. Executados por `Criar_DM`, sem nunca apagar dados.",
    "Queries": "Consultas e *scripts* de carga chamados pelos pacotes `Carregar_*` (carga das dimensões e do calendário, chaves estrangeiras do facto).",
}

GLOSSARIO = """# Glossário

| Termo | Significado |
|---|---|
| BK | Chave de negócio (*business key*): a chave do registo na origem |
| SK | Chave substituta (*surrogate key*) da dimensão, gerada no Data Mart; −1 é o membro «Desconhecido» |
| SCD | *Slowly Changing Dimension*: tratamento das alterações aos atributos de uma dimensão |
| Tipo 1 / tipo 2 | Tipo 1: o valor é substituído, sem histórico. Tipo 2: abre-se uma nova versão e a anterior fecha-se, com histórico |
| Versão corrente | Versão da dimensão com `Versao_Atual = 1` e `Data_Fim` nula |
| Staging | Base de dados intermédia com a cópia da origem e as rejeições, esvaziada em cada execução |
| DQP | *Data Quality Problems*: tabela `dqp_<origem>` onde ficam os registos rejeitados, com a regra e o motivo |
| R01 a R11 | Regras de qualidade de dados (R01 duplicados, R02 valores opcionais inválidos, R03 zona em falta, R04 atributos do produto em falta, R08 fatura que aponta para um registo rejeitado, R06, R07 e R11 coerência dos valores da fatura) |
| Dimensão degenerada | Atributo do facto sem dimensão própria (o número da fatura) |
| Facto de conversão de moeda | Tabela de factos com a taxa de câmbio por dia e par de moedas (`Fact_Taxa_Cambio`) |
| Drill down / roll up | Passar a um nível mais detalhado / mais agregado de uma hierarquia |
| Idempotente | Executar duas vezes dá o mesmo resultado que uma |
| Execute SQL Task | Tarefa do SSIS que executa um *script* SQL |
| Sinónimo | Nome alternativo, na base do Data Mart, para uma tabela da Staging |
"""


def main():
    if not os.path.isdir(SCRIPTS):
        sys.exit("Pasta não encontrada: " + SCRIPTS)
    por_pasta = {}
    for pasta in sorted(os.listdir(SCRIPTS)):
        caminho = os.path.join(SCRIPTS, pasta)
        if os.path.isdir(caminho):
            ficheiros = [f for f in os.listdir(caminho) if f.lower().endswith(".sql")]
            por_pasta[pasta] = sorted(ficheiros, key=str.lower)   # ordem alfabética do Windows (NTFS)
    pastas = [p for p in ORDEM_PASTAS if p in por_pasta] + [p for p in sorted(por_pasta) if p not in ORDEM_PASTAS]
    total_ficheiros = sum(len(v) for v in por_pasta.values())

    saida = ["# Anexo: scripts SQL do projeto", "",
             "Todos os *scripts* SQL do projeto Integration Services (`ssis/MoreRhythm_DW/SQL Scripts`), por pasta e pela ordem em que os pacotes os executam. "
             "Os testes e as consultas das análises estão em `ssis/tests` e `powerbi/consultas`.", ""]
    escritos = 0
    for pasta in pastas:
        saida += ["## " + pasta, "", DESCRICAO.get(pasta, ""), ""]
        for nome in por_pasta[pasta]:
            with open(os.path.join(SCRIPTS, pasta, nome), encoding="utf-8-sig") as f:
                codigo = f.read().replace("\r\n", "\n").rstrip("\n")
            saida += ["### " + nome, "", "```sql", codigo, "```", ""]
            escritos += 1
    saida += ["Total: %d *scripts* (%s)." % (escritos, ", ".join("%s: %d" % (p, len(por_pasta[p])) for p in pastas)), ""]
    saida += [GLOSSARIO]
    if escritos != total_ficheiros:
        sys.exit("Contagem diferente: %d no anexo, %d no projeto" % (escritos, total_ficheiros))
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    with open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(saida))
    print("escrito %s: %d scripts" % (SAIDA, escritos))


if __name__ == "__main__":
    main()
