# Calibração dos limiares de deteção de duplicados de clientes (P12)

Pacote: `ssis/MoreRhythm_DW/Detetar_Duplicados_Clientes.dtsx`. Teste: `ssis/tests/duplicados_esperados.sql`.

## Método

Como no Exercício 8 do laboratório, os limiares calibram-se por tentativa e erro sobre uma amostra em que os duplicados são conhecidos. A nossa amostra tem 26 clientes e 3 pares duplicados identificados na Parte 1 (data profiling): **10/18, 8/22 e 5/26**. Colunas comparadas: nome, NIF, morada e cidade, todas com *Minimum similarity* 0 (a morada e a cidade têm nulos, que o algoritmo trata como similaridade zero).

## Resultados

| Limiar do Fuzzy Grouping | Pares verdadeiros agrupados | Falsos positivos | Resultado |
|---|---|---|---|
| 0,47 (valor do laboratório) | 3 de 3 | **1** (clientes 20 e 25, similaridade 0,591) | recusado |
| **0,70** | 3 de 3 | 0 | **escolhido** |

Similaridades dos pares verdadeiros com 0,70:

| Par | Sobrevivente | Similaridade | Diferença entre os dois |
|---|---|---|---|
| 10 / 18 | 10 | 1,000 | cópia exata |
| 8 / 22 | 22 | 0,865 | `Luz e Som, lda` / `Luz e Som Lda.`, NIF com dois dígitos trocados |
| 5 / 26 | 5 | 0,808 | `Coro Nossa Senhora Assunção` / `Coro N. Senhora Assunção`, NIF e morada com pequenas diferenças |

O falso positivo era o cliente interno `MaisRitmo (interno)` (20) e `MaisRitmo - Filial Porto (interno)` (25): entidades distintas, com nome parecido e quase todos os outros campos vazios.

**Porque 0,70:** os pares verdadeiros têm no mínimo 0,808 e o falso positivo tem 0,591. Qualquer limiar entre 0,60 e 0,80 dá o resultado certo. Escolheu-se 0,70 por ficar a meio, com folga dos dois lados.

O limiar do **Fuzzy Lookup** (cliente que chega contra a `Dim_Cliente` já carregada) mantém-se em **0,77**, o valor do laboratório. Ainda não foi calibrado com dados, porque a `Dim_Cliente` estava vazia (ver `PLANO_PARTE2.md`, §13, limitação L1).

## Evidência

Mapa `stg_customer_duplicate_groups` depois de correr o pacote duas vezes seguidas sobre o lote completo:

| source_customer_number | duplicate_group_id | survivor_customer_number | similarity |
|---:|---:|---:|---:|
| 5 | 5 | 5 | 1,0000 |
| 26 | 5 | 5 | 0,8084 |
| 10 | 10 | 10 | 1,0000 |
| 18 | 10 | 10 | 1,0000 |
| 8 | 22 | 22 | 0,8655 |
| 22 | 22 | 22 | 1,0000 |

`duplicados_esperados.sql`: 6 testes, 6 OK (cada par no mesmo grupo e com sobrevivente do par, sem falsos positivos, 3 grupos, cada sobrevivente aponta para si próprio). A 2.ª execução não duplica linhas (mapa = 6).

## Limitações

- Calibrado com 26 clientes. Se o volume ou os dados mudarem, repetir este exercício.
- O mapa é persistente: uma decisão só se desfaz por revisão explícita (`review_status = 'DISMISSED'`).
