# Relatório final em LaTeX

O texto vive nos ficheiros Markdown (`relatorio/relatorio_final.md` e os que ele inclui com `@@include`). Não se edita o `.tex`: edita-se o Markdown e volta-se a gerar.

| Ficheiro | Função |
|---|---|
| `md2tex.py` | Converte o Markdown em `saida/conteudo.tex`, converte os SVG em PDF vetorial (com o Edge ou o Chrome), copia os PNG, põe etiqueta em cada título e transforma as referências «secção «Título»» em ligações com número de secção e página |
| `main.tex` | Capa, índice, lista de figuras, cabeçalhos e ligações clicáveis (`hyperref`, com marcadores no PDF) |
| `check_tex.py` | Verificação estrutural do `.tex` gerado |

`saida/` e `overleaf_projeto.zip` não entram no Git.

## Gerar o PDF (cada vez que o texto mudar)

Requer Python 3.10 ou superior, o Edge ou o Chrome e o MiKTeX (ou outra distribuição com `latexmk` e `pdflatex`). A partir de `relatorio/latex`:

```bash
python -I md2tex.py
python -I check_tex.py
cd saida
latexmk -pdf -interaction=nonstopmode -halt-on-error main.tex
```

O resultado é `saida/main.pdf`. Se aparecerem referências por resolver, apagar os auxiliares (`latexmk -C main.tex`) e compilar de novo. Para usar o Overleaf, `python -I md2tex.py --zip` gera `overleaf_projeto.zip` (compilador pdfLaTeX, documento principal `main.tex`).

## Notas

- Uma referência a outra secção escreve-se `secção «Título exato»` no Markdown; se o título não existir, o conversor avisa.
- Nas legendas, o prefixo `Figura – ` é retirado (o LaTeX numera) e a 1.ª frase serve de entrada na lista de figuras.
- Os `@@include` aceitam `from="…"`, `to="…"`, `shift=N` e `drop_heading=1`.
- O PDF alternativo, sem LaTeX e sem páginas no índice, gera-se com `relatorio/build_relatorio.py`.
