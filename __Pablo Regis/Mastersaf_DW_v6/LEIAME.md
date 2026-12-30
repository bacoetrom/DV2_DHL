# Mastersaf_DW_v6 — SAFX3007 / SAFX3008 · pacote de compilação

**Data:** 30/12/2026 · **Branch:** `pgr_mastersaf_scj`

> **É só isto que precisa ser compilado.** Oito arquivos: 3 includes e 5 fontes. Nada fora desta pasta.

O pacote substitui o `Mastersaf_DW_v3`: traz os mesmos cinco fontes, já com as correções de 24/12 e 30/12 que **nunca chegaram ao RPO**. O `Mastersaf_DW_v4` é outro escopo (SAFX07/08/112/116 da unidade MUL), não usa nenhum include da Reforma e **não precisa ser recompilado**.

---

## 1. O que está no RPO hoje, e o que muda

O binário em produção é o de **18/12/2026** — comprovado pela consulta `21`: o item tributado está saindo com CST `410`, o que só acontece com a regra de escolha de CST anterior a 24/12.

| Correção | O que estava saindo | O que passa a sair |
|---|---|---|
| **CST do item** (`colApurado`, 24/12) | item tributado com CST `410` e base, alíquota e valor **zerados** — o `cstSemBase()` zerava um tributo que foi apurado | CST da linha que apurou valor: `000` no tributado, `410` no imune |
| **cClassTrib** (`colClasTrib`, 30/12) | `@` (branco) em 100% das notas, posições 28 da 3008 e 38 da 3007 | código de 6 dígitos composto de `CJ3_CST` + `CJ3_CCT` — `000001`, `410999` |
| **Desempate do CST** (`colApurado`, 30/12) | — | alíquota saiu do critério e entrou o desempate pelo grupo do CST; defesa para a configuração em que a parcela não tributada carrega alíquota de referência |

Efeito esperado numa nota com dois itens tributados e dois imunes:

| Item | CST | cClassTrib | BC_IBS_CBS |
|---|---|---|---|
| tributado | `000` | `000001` | base cheia |
| imune | `410` | `410999` | `0` |

No **cabeçalho** da 3007 (posições 37 e 38) o campo sai **em branco de propósito** quando os itens divergem entre si — a informação correta é a do item, na 3008.

---

## 2. Destino de cada arquivo

| Arquivo | Destino |
|---|---|
| `includes/safxrtc.ch` | diretório de includes do compilador |
| `includes/safx3007.ch` | diretório de includes do compilador |
| `includes/safx3008.ch` | diretório de includes do compilador |
| `fontes/DHLSafxRtc.prw` | `PROTHEUS\Producao\Mastersaf_DW\` |
| `fontes/DHLSafx3007.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3007\` |
| `fontes/SAFX3007MSDW.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3007\` |
| `fontes/DHLSafx3008.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3008\` |
| `fontes/SAFX3008MSDW.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3008\` |

> ⚠️ **Os includes primeiro, sempre.** Existem cópias divergentes de `safxrtc.ch` no workspace (`PROTHEUS\Includes` tem a de 53 linhas, antiga). Se a compilação pegar a cópia velha, os defines novos não existem e o `DHLSafxRtc.prw` **não compila**.
>
> ⚠️ Depois de implantar em `PROTHEUS\`, replicar para `__Pablo Regis\` conforme a regra de espelho do projeto.

---

## 3. Ordem de compilação

```text
1. safxrtc.ch, safx3007.ch, safx3008.ch   (copiar para o diretório de includes)
2. DHLSafxRtc.prw
3. DHLSafx3007.prw
4. DHLSafx3008.prw
5. SAFX3007MSDW.prw
6. SAFX3008MSDW.prw
```

Os cinco fontes são recompilados mesmo que a mudança esteja só no `DHLSafxRtc.prw`: os `.ch` mudaram e são incluídos por todos.

---

## 4. Parâmetros (SX6)

| Parâmetro | Situação |
|---|---|
| `ZZ_SFXCCLT` | **Não precisa ser preenchido.** Era para apontar "o campo da CJ3 com o cClassTrib" — campo que não existe. A rotina compõe `CJ3_CST` + `CJ3_CCT`. O parâmetro segue valendo só como *override* |
| `ZZ_TRIBSUF` / `ZZ_TRIBSMU` / `ZZ_TRIBCBS` | Conferir: têm de conter a **sigla** (`IBSEST`, `IBSMUN`, `CBSFED`), não o código da regra |
| `ZZ_TRIBSEL` | Sem definição fiscal; vazio mantém os campos de Imposto Seletivo zerados |
| `ZZ_SFX3TOT` | Opcional. `"1"` (default) soma IBS+CBS+IS ao `F3_VALCONT` na posição 130; `"2"` exporta o valor contábil sem somar |

---

## 5. Como validar depois de compilar

1. **Log de abertura** da execução — é a prova de que o binário novo está rodando:

   ```text
   [SAFX3007] Siglas de tributo (F2D_TRIB via F2B_REGRA): IBS-UF=IBSEST IBS-MUN=IBSMUN CBS=CBSFED cClassTrib=CJ3_CST+CJ3_CCT CST-XML=D1_ZZCSTIB
   ```

   Se vier `cClassTrib=<CJ3_CCT inexistente no SX3 ...>`, o campo não existe nesta base e as posições 28/38 continuam em branco — avisar antes de analisar o arquivo.

2. `consultas/21-linhas-da-f2d-por-item.sql` — as linhas da F2D com o número do item e qual nível elege cada CST. Trocar `'999999999'` / `'999'` pelo número e série da nota.
3. `consultas/18-prova-do-cclasstrib.sql` — `CJ3_CST`, `CJ3_CCT` e o `cClassTrib` composto por item.
4. Conferir a **conciliação com a SAFX08**: as posições 1 a 18 da SAFX3008 têm de sair idênticas às dela para o mesmo item, em especial a unidade (posição 17).
5. Conferir o log `Conferencia da Exportacao SAFX3008`: itens sem CST e itens com CST 620/800/810/811 aparecem ali como **alerta**, não como falha — a linha é gravada normalmente.

---

## 6. O que continua em aberto (por projeto, não é defeito)

- **18 posições zeradas** por falta de origem na F2D: redução de base, diferimento, crédito presumido, tributação regular, monofasia (ad rem e ad valorem), compras governamentais, estorno, antecipação, cashback e ALC/ZFM.
- **Posição 130** (`VLR_TOT_NF_IBS_CBS_IS`) — decisão fiscal pendente sobre `ZZ_SFX3TOT`.
- **Imposto Seletivo** — sigla não confirmada pelo fiscal; campos saem zerados de propósito.
- **Cabeçalho da 3007, posições 37 e 38** — em branco quando os itens divergem. Se o Tax One exigir conteúdo, é decisão fiscal de qual CST eleger.
