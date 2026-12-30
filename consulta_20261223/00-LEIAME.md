# Diagnóstico — SAFX3007 / SAFX3008 não estão gerando IBS, CBS e CST

**Data:** 23/12/2026 · **Branch:** `pgr_mastersaf_scj` · **Banco:** Oracle · **Sufixo de tabela:** `100`
**Nota de exemplo:** `000038889` / série `101` / **saída** (`FT_TIPOMOV = 'S'`) / `F2D_TABELA = 'SD2'`
**Fontes analisados:** pacote `__Pablo Regis/Mastersaf_DW_v3/` (versão de 18/12/2026, mais nova que a de `PROTHEUS/`)

> ⚠️ **Correção de 23/12 — leia antes de concluir qualquer coisa.** A primeira versão das consultas 04, 09 e 10 lia as siglas direto do SX6. Se `ZZ_TRIBSUF/SMU/CBS` **não existirem** no SX6, `MAX(X6_CONTEUD)` devolve `NULL`, a comparação `TRIB = NULL` é sempre desconhecida e **tudo sai zero por artefato da consulta**, não por defeito da rotina — que nesse caso usaria o default compilado no `safxrtc.ch`.
>
> Se você rodou a consulta consolidada antes desta correção e viu tudo zerado, **rode de novo**: comece por `10a`.

> 📌 **Os arquivos `.sql` são SQL puro: um `SELECT` por arquivo, sem nenhum comentário e sem `WITH ... AS`.** Toda a explicação vive aqui, neste LEIAME. Não há `--` em lugar nenhum (nem como cabeçalho), não há `;` dentro de texto e não há mais de um comando por arquivo — é colar e rodar. Subconsultas e tabelas derivadas no `FROM` continuam sendo usadas.
>
> Por isso as siglas entram como **literal** (`'IBSEST'`, `'IBSMUN'`, `'CBSFED'`) em vez de serem lidas do SX6. Tem um ganho: você **vê** contra o que a comparação está sendo feita, em vez de depender de um valor invisível.

---

## 1. Ordem de execução

Comece pelo grupo **11** e pelo **10a**. Os demais detalham a hipótese que acusar.

| Arquivo | O que responde | Nota? |
|---|---|---|
| **`11a-parametros-existem`** | **Comece aqui.** Os parâmetros `ZZ_TRIB*` existem no SX6, estão vazios ou ausentes? | não |
| **`11b-dump-f2d-nota`** | Dump cru da F2D da nota: `F2D_TRIB` entre colchetes, base, valor, tamanho gravado vs. conteúdo, e as 3 resoluções de sigla (vigente / qualquer / sem filtro de filial) | sim |
| **`11c-f2d-por-sigla`** | A F2D da nota agrupada pela sigla resolvida, **sem literal nenhum**. É a tabela que o arquivo deveria refletir | sim |
| `11d-f2d-sem-filtro` | Se a 11b não achou F2D: procura pelo `IDREL` sem filtro de filial, tabela nem exclusão, e diz qual filtro derrubou | sim |
| `11e-sd1-ou-sd2` | A nota está gravada na F2D como `SD1` em vez de `SD2`? | sim |
| **`18-prova-do-cclasstrib`** | `CJ3_CST`, `CJ3_CCT` e o `cClassTrib` composto de 6 dígitos por item — prova da correção de 30/12 (H5) | sim |
| **`19a-sft-x-sd2-idtrib`** | **H12.** Saídas do período em que `FT_IDTRIB` (SFT) ≠ `D2_IDTRIB` (SD2) ou o produto do item não bate — lista as notas com tributo trocado entre itens | não |
| **`19b-sft-x-sd1-idtrib`** | O mesmo para as entradas (`SD1`) | não |
| **`20-nota-item-a-item-x-tributo`** | Item a item de uma nota: `FT_ITEM`, produto, `FT_IDTRIB`, `D2_IDTRIB` e o que a rotina exporta (CST, cClassTrib, base, valores). **Trocar `'999999999'` / `'999'` pelo número e série da nota** (3 ocorrências) | sim |
| **`21-linhas-da-f2d-por-item`** | **H13.** As linhas da F2D **com o número do item**: sigla, base, alíquota, valor, `CJ3_CST`, `CJ3_CCT` e qual nível de `colApurado()` elegeria cada uma, na regra de 24/12 e na de 30/12. É a prova do CST invertido. **Trocar `'999999999'` / `'999'`** | sim |
| **`10a-sigla-em-uso`** | Qual sigla a rotina usa de verdade (reproduz o `GetNewPar()`). A coluna `SIGLA_EM_USO` é a resposta | não |
| **`10b-veredito`** | As 11 hipóteses, uma linha cada, com veredito automático | não |
| `10c-valor-descartado` | H7 — quanto de tributo a F2D tem que o arquivo não exporta | não |
| `10d-nota-resumo` | A nota em uma linha: itens, itens sem `FT_IDTRIB`, linhas de F2D, valor total | sim |
| `01a-parametros-sx6` | Conteúdo dos parâmetros, com o veredito de cada um | não |
| `01b-parametros-ausentes` | Quais parâmetros **não existem** no SX6 (vale o default compilado) | não |
| `02a-f2b-panorama-por-sigla` | Siglas × regras × `F2B_ALTERA` na F2B | não |
| `02b-f2b-regras-da-reforma` | As regras de `IBSEST`, `IBSMUN` e `CBSFED`, marcando `TR0001/2/3` | não |
| `02c-f2b-regra-com-varias-siglas` | Regra com mais de uma sigla — causa de classificação no tributo errado | não |
| `02d-f2b-veredito-do-parametro` | O conteúdo do parâmetro casa com sigla, com regra, ou com nada | não |
| `03a-f2d-nota-linha-a-linha` | Linha a linha da F2D da nota, com a sigla e **qual nível** do `COALESCE` resolveu | sim |
| `03b-f2d-nota-por-sigla` | O mesmo, agregado por sigla | sim |
| `04a-filtro-de-entrada` | Em que etapa o filtro da SFT perde a nota (5 contagens) | sim |
| `04b-simula-tabela-derivada` | Reproduz o `qryTribItens()` exato. Se der zero aqui, dá zero no arquivo | sim |
| `05a-cj3-cobertura` | Quantas linhas da F2D têm CJ3, e quantas têm CJ3 sem CST | não |
| `05b-cst-distribuicao` | Distribuição dos CST, com o **efeito de cada um** no arquivo | não |
| `05c-cst-divergente` | Itens cujo CST diverge entre as siglas (fazem o campo sair em branco) | não |
| `05d-cj3-ligacao-idf2d` | A ligação `CJ3_IDF2D = F2D_ID` vale mesmo nesta base? | não |
| `05e-cst-da-nota` | CST item a item da nota, com o efeito de cada um | sim |
| `06a-sft-panorama-periodo` | Itens do período com e sem `FT_IDTRIB`, com e sem F2D | não |
| `06b-f2d-tabela` | Valores de `F2D_TABELA` — o que a rotina lê e o que ela ignora | não |
| `06c-f2d-dtexcl` | Linhas vigentes vs. excluídas logicamente no Configurador | não |
| `06d-itens-sem-idtrib` | Lista dos itens sem `FT_IDTRIB` no período | não |
| `06e-nota-idtrib` | Os itens da nota têm `FT_IDTRIB`? Têm F2D? | sim |
| `07a-sx3-campos-cj3` | Todos os campos da CJ3, marcando os candidatos a `ZZ_SFXCCLT` | não |
| `07b-sx3-busca-classtrib` | Busca `cClassTrib` em qualquer tabela, caso não esteja na CJ3 | não |
| `07c-sx3-campos-ibs-cbs` | Campos de IBS/CBS criados na SD1/SD2/SFT e no Configurador | não |
| `07d-tamanho-dos-campos` | Tamanho declarado vs. gravado de `F2B_TRIB` e `F2D_TRIB` | não |
| `07e-comparacao-exata` | A comparação exata casa, ou só com `TRIM`? Prova o espaço à direita | não |
| `08a-sx2-modo-acesso` | Modo de acesso (`X2_MODO`) das tabelas e o efeito no `xFilial()` | não |
| `08b-filial-gravada` | Conteúdo real da coluna de filial em F2D, F2B, SFT e SF3 | não |
| `08c-f2d-x-f2b-filial` | F2D e F2B conversam na mesma filial? | não |
| **`09a-siglas-da-f2d`** | **Todas** as siglas que a F2D produz, com o valor de cada uma e se entra no arquivo. Não depende de literal nem de período | não |
| `09b-docs-do-periodo` | Documentos do período com e sem IBS/CBS | não |

### Ajustes

Nota, série, tipo e `F2D_TABELA` já estão preenchidos. **A filial não está fixada** — as consultas a descobrem pela nota e a exibem na saída. Restam dois:

- **Período** — em `06a`, `06d` e `09b`: troque as datas `'20261201'` e `'20261231'`.
- **Sigla** — em `04b`, `09b`, `10b` e `10c`: os literais `'IBSEST'`, `'IBSMUN'` e `'CBSFED'` (defaults do `safxrtc.ch` v3). Se o `10a` mostrar outra coisa em `SIGLA_EM_USO`, substitua todas as ocorrências. Se o `.ch` compilado for o antigo de 53 linhas, use `'TR0002'`, `'TR0003'` e `'TR0001'`.

As consultas `09a`, `11b` e `11c` **não usam literal de sigla** — servem de controle quando houver dúvida sobre qual sigla usar.

Dialeto: Oracle (`NVL`, `COALESCE`, `LISTAGG`, `FETCH FIRST`). O `LISTAGG` está sempre fora de um `DISTINCT` interno, para rodar também em 12c (`LISTAGG(DISTINCT ...)` só existe a partir do 19c). `FETCH FIRST n ROWS ONLY` aparece em `05c` e `06d` e exige 12c — em versão anterior, troque por `ROWNUM <= n`. **Todas são somente leitura.**

---

## 2. Como interpretar o cruzamento das consultas

| `11c` (sem sigla fixa) | `04b` (com sigla literal) | Diagnóstico |
|---|---|---|
| valor > 0 | zerado | **H1 ou H3** — a comparação com a sigla não casa. É cadastro/compilação, não dado. Compare o `SIGLA_USADA` da `11c` com o literal da `04b` |
| valor > 0 | valor > 0 | O dado e a camada RTC estão certos → o zero vem da **zeragem por CST** (H4) ou da gravação do leiaute |
| zerado | zerado | **A F2D não tem tributo para a nota** → apuração do Configurador não rodou (veja `11d`, `11e`, `10d`) |
| sem linha alguma | sem linha | O elo quebrou antes → `FT_IDTRIB`, filial, `F2D_TABELA` ou `F2D_DTEXCL` (`11d`, `11e`, `06e`, `04a`) |

---

## 3. O que pode ser — hipóteses em ordem de probabilidade

### 🔴 H1 — Os parâmetros `ZZ_TRIBSUF / ZZ_TRIBSMU / ZZ_TRIBCBS` guardam **código de regra**, não sigla

O `qryTribItens()` traduz `F2D_TRIB` em **sigla** do tributo (via `F2B_REGRA` → `F2B_TRIB`) — conceito importado do `ERBFIS01.prw`, em [DHLSafxRtc.prw:229-241](../__Pablo%20Regis/Mastersaf_DW_v3/fontes/DHLSafxRtc.prw#L229-L241). Mas a comparação do nível externo continua sendo contra o **conteúdo do parâmetro** ([DHLSafxRtc.prw:210-225](../__Pablo%20Regis/Mastersaf_DW_v3/fontes/DHLSafxRtc.prw#L210-L225)):

```sql
MAX(CASE WHEN RTCX.TRIB = '<conteúdo de ZZ_TRIBSUF>' THEN RTCX.BASE ELSE 0 END)
```

Se o SX6 tiver `TR0002 / TR0003 / TR0001` — default do `.ch` antigo, e o que o [DHLIdManager.prw:261-263](../PROTHEUS/Producao/Controle_de_ID_Good-Bad/DHLIdManager.prw#L261-L263) usa em produção — a comparação vira `'IBSEST' = 'TR0002'` e **nunca casa**: base, alíquota, valor e CST de IBS-UF, IBS-MUN e CBS saem zero em 100% dos itens, sem erro e sem log de falha.

Três situações diferentes no `GetNewPar()`, que a consulta `11a` separa:

| Situação | Comportamento |
|---|---|
| parâmetro **não existe** no SX6 | vale o **default compilado** no `safxrtc.ch` |
| parâmetro existe com conteúdo | vale o conteúdo, qualquer que seja |
| parâmetro existe **vazio** | vale o vazio — e **nada casa** |

**Confirmar:** `10a` (ou `11a`) → `10b` (H1–H3) → `01a` e `02d`
**Corrigir:** `ZZ_TRIBSUF = IBSEST`, `ZZ_TRIBSMU = IBSMUN`, `ZZ_TRIBCBS = CBSFED`

---

### 🔴 H2 — Está compilada a versão de 15/12, não a correção de 18/12 — ou os includes são de outra árvore

Quatro árvores divergentes dos mesmos cinco fontes:

| Árvore | `DHLSafxRtc` | `SAFX3007MSDW` | `ProcMsaDW` integrado? | `safxrtc.ch` |
|---|---|---|---|---|
| `PROTHEUS/Producao/Mastersaf_DW/` | 276 | 647 | ❌ sem `S3007` | 53 linhas, `TR0002/TR0003/TR0001` |
| `Projeto_Reforma_Trib_Jonatas/` | 276 | 647 | — | 53 linhas, `TR0002/...` |
| **`Projeto_Reforma_Trib_Jonatas_V3/`** (15/12) | **313** | **647** | ✅ **sim** (`S3007 = 14`) | 53 linhas, `TR0002/...` |
| **`__Pablo Regis/Mastersaf_DW_v3/`** (18/12) | **503** | **1045** | ❌ não tem o fonte | **149 linhas, `IBSEST/IBSMUN/CBSFED`** ✅ |

O problema está na combinação: **a única árvore com a integração no `ProcMsaDW` (Jonatas_V3, de 15/12) é a que carrega os fontes e os includes antigos.** O pacote de 18/12 vive isolado em `__Pablo Regis/Mastersaf_DW_v3/` e não tem `ProcMsaDW.prw` nem `safx.ch`.

Defines que **só** existem no `safxrtc.ch` de 149 linhas: `RTC_F2B_VIGENTE`, `RTC_CST_SEM_BASE`, `RTC_CST_OUTRO_GRP`, `RTC_FLD_CSTXML`, `RTC_COL_CSTXML`, `RTC_COL_UMCOM`, `RTC_COL_UMNFE`, `RTC_COL_SEGUM`, `RTC_COL_FORMUL`, `RTC_COL_CHVREF`, `RTC_PAR_TOTNOTA`. (O `__Pablo Regis/Include/safxrtc.ch`, de 77 linhas, é intermediário: já tem os defaults em sigla e o `RTC_TRIB_NAOCFG`, mas **nenhum** dos defines de CST nem as colunas auxiliares.)

Consequência prática:

- fonte de 18/12 + include de 53 ou 77 linhas → **não compila** (define inexistente);
- fontes de 15/12 → volta o comportamento da validação de 15/12 (base dobrada, CST `@`), não o zero;
- misturar fontes de uma árvore com includes de outra → imprevisível.

**Confirmar:**

1. qual diretório de includes o TOTVS Language Server usa (`.vscode/`), e se o `safxrtc.ch` de lá tem 149 linhas;
2. qual árvore de `.prw` foi compilada por último;
3. **o log de abertura** `[SAFX3007] Siglas de tributo (F2D_TRIB via F2B_REGRA): IBS-UF=... IBS-MUN=... CBS=...` — imprime exatamente o que a rotina resolveu. É a prova mais rápida de H1 **e** H2 juntas.

> **Processo:** pela regra de espelho do projeto, `PROTHEUS/` é a origem e `__Pablo Regis/` o espelho — aqui está invertido, com o espelho 227 linhas à frente. Antes de compilar, consolidar: fontes de `__Pablo Regis/Mastersaf_DW_v3/fontes/` + `ProcMsaDW.prw` e `safx.ch` de `Projeto_Reforma_Trib_Jonatas_V3/` + includes de `__Pablo Regis/Mastersaf_DW_v3/includes/`, tudo para `PROTHEUS/`, e só então replicar. Ordem de compilação no `LEIAME.md` do pacote v3, §1.

---

### 🟠 H3 — Espaço à direita em `F2B_TRIB` (comparação contra literal)

O fonte compara `RTCX.TRIB = 'IBSEST'` sem `TRIM` nos dois lados. Em Oracle, coluna `VARCHAR2` contra literal usa comparação **não-preenchida**: se o Protheus gravou `'IBSEST    '`, a igualdade com `'IBSEST'` é **falsa**.

O `ERBFIS01.prw` faz a mesma comparação e funciona em produção, o que sugere `F2B_TRIB` de tamanho 6 — mas isso precisa ser medido, não presumido.

**Confirmar:** `10b` (H4), `07d` e `07e`; a coluna `TAM_GRAVADO` vs. `TAM_CONTEUDO` da `11b`
**Corrigir, se confirmado:** `TRIM()` na subconsulta da F2B e na comparação externa do `qryTribItens()`.

---

### 🟠 H4 — O CST está zerando valores legítimos (`cstSemBase`)

A correção de 18/12 passou a **zerar base, alíquota e valor de IBS/CBS** quando o CST dispensa o grupo `gIBSCBS` — CST **400, 410 e 820** (`RTC_CST_SEM_BASE`, [DHLSafxRtc.prw:419-431](../__Pablo%20Regis/Mastersaf_DW_v3/fontes/DHLSafxRtc.prw#L419-L431)). Correto pela NT 2025.002.

**Mas se o CST que chega estiver errado, a rotina zera tributo que existe.** É o cenário clássico de "parou de gerar": antes saía valor (errado), depois sai zero. Três origens:

1. `CJ3_CST` gravado como 410 em item tributado;
2. CJ3 sem registro para a linha da F2D → `cstEfetivo()` cai no fallback `D1_ZZCSTIB` — **que só existe na entrada**. Nesta nota, que é **saída**, não há fallback: o CST sai em branco;
3. CST **divergindo entre as siglas** do mesmo item → `cstEfetivo()` devolve **vazio de propósito**, e o campo 37 do cabeçalho sai em branco.

CST **620, 800, 810 e 811** (`RTC_CST_OUTRO_GRP`) **não são exportados** por decisão de projeto (PEND-16 / PEND-23) — o item só vai para o log de conferência.

**Confirmar:** `05e` (item a item da nota, com o efeito de cada CST), `05b` e `05c`

---

### ✅ H5 — `cClassTrib` em branco — **CONFIRMADA E CORRIGIDA em 30/12/2026**

Posições 28 (SAFX3008) e 38 (SAFX3007) saíam em branco em **toda** nota, cancelada ou não. A causa não era parametrização esquecida: **o campo que o parâmetro `ZZ_SFXCCLT` pedia não existe.**

O `cClassTrib` tem **seis dígitos** e a CJ3 o guarda em **dois campos**:

| Campo | Conteúdo | Tipo |
|---|---|---|
| `CJ3_CST` | os **3 primeiros** dígitos — que são o próprio CST | C(3) |
| `CJ3_CCT` | "CCT IBS/CBS", os **3 últimos** dígitos | C(3) |

O código inteiro só existe no cadastro do Configurador (`CJ2_CSTCCT`, FISA170); os gatilhos da escrituração o quebram nos dois campos do item. Como nenhum campo da CJ3 tem os seis, o parâmetro nunca foi preenchido, `hasClassTrib()` devolvia `.F.` e a coluna `CLSTRIB` da tabela derivada saía com `' '` — em 100% dos documentos, independentemente de cancelamento, CST, filial ou sigla de tributo.

**Correção:** `DHLSafxRtc` passou a **compor** os seis dígitos (`colClasTrib()`), com os dois pedaços vindos do **mesmo** registro da CJ3. `ZZ_SFXCCLT` continua valendo como *override*: campo com 6 posições ou mais sai sozinho; com menos, é tratado como os três últimos e concatenado ao `CJ3_CST`.

> No **cabeçalho** (3007 posição 38) o preenchimento ainda depende da concordância entre os itens, pela mesma regra do CST em `totRtc()`: itens com classificações diferentes deixam o campo em branco de propósito, porque a informação correta é a do item (3008 posição 28).

**Conferir:** `18-prova-do-cclasstrib` (traz `CST_CJ3`, `CCT_CJ3` e o código composto por item) e o log de abertura, que agora imprime `cClassTrib=CJ3_CST+CJ3_CCT`.

---

### ✅ H13 — CST **invertido** entre item tributado e item imune — CORRIGIDA em 30/12/2026

Sintoma: o `CST_IBS_CBS` do SAFX sai ao contrário do CST do XML — o item tributado exporta `410` (e, por tabela, base e valores zerados por `cstSemBase()`) e o item imune exporta `000`.

**Causa confirmada pela `21` em 30/12/2026: o binário em produção é o de 18/12.** A F2D da nota tem, no item tributado, três linhas com valor (CST `000`, cClassTrib `000001`) e três **totalmente zeradas** (CST `410`, `410999`):

```text
TRIB=CBSFED  ALIQ=10,40  VALOR=56,55  CST=000  CCT=001   <- apurou
TRIB=CBSFED  ALIQ= 0,00  VALOR= 0,00  CST=410  CCT=999   <- parcela nao tributada
```

Com `MAX` puro — a regra **anterior** a 24/12 — o CST do item vira `410`, porque `'410' > '000'` em ordem de texto, e o `cstSemBase()` zera base, alíquota e valor de um item que apurou. Com a regra de 24/12 esse item já sairia `000`: as linhas zeradas ficam de fora do nível 1. **Logo o arquivo foi gerado com o binário de 18/12 — a correção de 24/12 nunca foi compilada.**

Confirmação independente: na planilha de conferência a `BC_IBS_CBS` do SAFX saiu `0,00` em **todos** os itens, inclusive nos imunes, cuja F2D tem base informativa de 83.000 e 2.200. Base zerada só ocorre com CST sem base — o arquivo exportou `410` em todos.

**Endurecimento de 30/12 (não muda o resultado dessa nota).** A regra de 24/12 ainda decidia por `MAX` *dentro* do nível 1, e o nível 1 aceitava `ALIQ <> 0`. Onde a parcela não tributada carrega a **alíquota de referência** — configuração que existe, embora não seja a desta nota — as duas linhas voltam a disputar o `MAX` e o `410` ganha de novo. Por isso a alíquota saiu do critério (ter alíquota diz qual *seria* a conta; só o valor diz que a conta foi feita) e entrou o desempate pelo grupo do CST:

| Nível | Critério | Por quê |
|---|---|---|
| 1 | apurou **valor** e o CST **tem** grupo gIBSCBS | se apurou valor, o CST não pode ser 400/410/820 — por definição eles não têm valor a informar |
| 2 | apurou valor, qualquer CST | |
| 3 | qualquer linha da sigla | sem valor nenhum, o CST sem base vence pelo `MAX` e está **correto** |
| 4 | branco | |

A lista de CST sem base vem do mesmo `RTC_CST_SEM_BASE` que o `cstSemBase()` consulta (`cstSemBaseSql()`), para que "qual CST vale" e "zerar ou não" nunca divirjam.

**Conferir:** `21-linhas-da-f2d-por-item` — mostra as linhas da F2D **com o número do item** e qual nível elegeria cada uma, na regra antiga e na nova.

### ⚪ H12 — CST e valores **trocados entre itens** — DESCARTADA na nota de 30/12/2026

A `21` mostrou que a F2D ligada a cada `FT_IDTRIB` corresponde ao item certo: os tributados têm linha com valor e CST `000`, os imunes só têm `410`, exatamente como o XML. **Não há tributo de um item exportado em outro nesta nota** — a causa foi a H13. A análise abaixo fica registrada porque as consultas `19a`/`19b` continuam valendo para o dia em que a chave divergir de fato.

Sintoma: na planilha de conferência, o `CST_IBS_CBS` do SAFX sai exatamente **ao contrário** do CST do XML — os itens tributados saem com o CST dos imunes e vice-versa, e por tabela a base e os valores saem zerados (`cstSemBase()` zera quem recebeu 400/410/820).

**O que os fontes descartam.** Analisados `SAFX3007MSDW:openIten()`, `totRtc()`, `SAFX3008MSDW` e `DHLSafx3008:addLine()`:

- a linha do item é montada **de uma única linha do cursor** — produto, CST, base e valores saem todos de `::getIten()` sobre o mesmo registro, então não há como o produto ser de um item e o tributo de outro *dentro* da rotina;
- o laço do 3008 é `goTop()` → `addLine()` → `skip()`, sem reposicionamento no meio; `totRtc()` devolve o cursor ao topo antes de sair;
- o `LEFT JOIN` é por igualdade exata de GUID (`RTC.IDREL = SFT.FT_IDTRIB`) e a tabela derivada é `GROUP BY IDREL` — junção por chave exata não permuta nada;
- a ordem do arquivo é `ORDER BY SFT.FT_ITEM`, e o número do item exportado (posição 15) é o próprio `FT_ITEM`.

**Portanto a troca não nasce no código: nasce na chave.** São duas origens possíveis, e as consultas `19a`/`19b` separam as duas:

| Resultado da `19a`/`19b` | Significado |
|---|---|
| `IDTRIB DIVERGE` | o `FT_IDTRIB` da SFT aponta o tributo de outro item. O XML é montado a partir do `D2_IDTRIB`/`D1_IDTRIB` da SD2/SD1 (`nfesefaz.prw:3503` → `aProd[57]` → `cDocItemId`), e a SAFX3007/3008 usa o `FT_IDTRIB` da SFT — duas chaves para a mesma coisa |
| `PRODUTO DIVERGE` | a numeração do item na SFT não corresponde à da SD1/SD2; aí a comparação por número de item com o XML é que está desalinhada, e as colunas auxiliares (unidade, CST do XML) também estariam erradas |
| nenhuma linha | as chaves batem, e a divergência é entre o que o **Configurador apurou** e o que o **XML transmitiu** — nota retributada/reprocessada depois da emissão. Aí o conserto é fiscal, não de exportação |

> Nenhuma das consultas anteriores enxergava isso: da `03a` à `18`, **todas** são chaveadas por `IDREL` (GUID) e nenhuma traz o `FT_ITEM`. Por isso o alinhamento item ↔ tributo nunca apareceu no diagnóstico de 23/12.

**Se a `19a`/`19b` acusar `IDTRIB DIVERGE`**, a correção no fonte é trocar a chave da junção pelo `D1_IDTRIB`/`D2_IDTRIB` do item (a mesma que o XML usa), mantendo `FT_IDTRIB` como *fallback* para documento sem SD1/SD2 — não é remendo: é passar a ler o tributo da mesma origem que a NF-e leu.

### 🟡 H6 — `FT_IDTRIB` em branco no item

Todo o bloco da Reforma entra por `LEFT JOIN ... ON RTC.IDREL = SFT.FT_IDTRIB` ([SAFX3007MSDW.prw:735-736](../__Pablo%20Regis/Mastersaf_DW_v3/fontes/SAFX3007MSDW.prw#L735-L736)). Item sem `FT_IDTRIB` não casa, o `COALESCE` do `colTribSelect()` devolve `0`/`' '` e **o item sai inteiro zerado sem nenhum erro** — nem aparece no log de conferência como falha.

**Confirmar:** `06e` (a nota), `06a` e `06d`; `10b` (H11)

---

### 🟡 H7 — `F2D_TABELA` ou `F2D_DTEXCL` matando o filtro

A rotina filtra `F2D_TABELA = 'SD2'` na saída e `F2D_DTEXCL = ' '`. Se a apuração foi refeita e as linhas antigas ficaram com data de exclusão sem que novas fossem gravadas, o resultado é zero no arquivo. A `11e` ainda checa se a nota está gravada como `SD1` em vez de `SD2`.

**Confirmar:** `11d`, `11e`, `06b` e `06c`

---

### 🟡 H8 — `F2B_ALTERA = '2'` não existe nesta base

O nível 1 do `COALESCE` filtra `F2B_ALTERA = '2'` (registro vigente, `RTC_F2B_VIGENTE`, critério do `ERBFIS01`). Sem essa marcação, o nível 1 nunca resolve e a tradução cai no nível 2 — **sem filtro de vigência**, que escolhe a maior sigla em ordem alfabética (`IBSMUN > IBSEST > CBSFED`) e produzia a base dobrada de 15/12/2026.

Não zera o arquivo: classifica no tributo errado — base dobrada em um, zerada em outro.

**Confirmar:** `02a`, `02c`, coluna `NIVEL` da `03a`, colunas `SIGLA_*` da `11b`; `10b` (H5)

---

### 🟢 H9 — `xFilial()` divergindo do que está gravado

`F2D`, `F2B` e `SFT` são filtradas por `xFilial()`, que devolve **branco** para tabela compartilhada (`X2_MODO = 'C'`) e a filial corrente para exclusiva (`'E'`). Divergência entre o modo do SX2 e o conteúdo gravado zera o filtro silenciosamente.

`F2D` e `F2B` usam `xFilial()` **separados** (`cFilF2D` e `cFilF2B`, [DHLSafxRtc.prw:186-187](../__Pablo%20Regis/Mastersaf_DW_v3/fontes/DHLSafxRtc.prw#L186-L187)) — se os modos divergirem, a tradução regra→sigla não acha nada. A coluna `SIGLA_SEM_FILIAL` da `11b` isola exatamente isso: se ela trouxer a sigla e `SIGLA_QUALQUER` vier nula, o problema **é** a filial.

**Confirmar:** grupo `08`, em especial `08c`

---

### 🟢 H10 — Imposto Seletivo: comportamento esperado, não defeito

`ZZ_TRIBSEL` vazio faz `::cTribIS` virar a sentinela `<NAOCFG>` ([DHLSafxRtc.prw:95-99](../__Pablo%20Regis/Mastersaf_DW_v3/fontes/DHLSafxRtc.prw#L95-L99)), e os campos de IS saem **zerados de propósito**. Isso corrigiu o achado ACH-02 (com parâmetro vazio, `TRIB = ''` capturaria toda linha da F2D com tributo em branco como IS). **Não mexer** enquanto a sigla do IS não for confirmada pelo fiscal.

---

## 4. O que já estava em aberto por projeto (não é defeito)

Registrado em `plan/conformidade-leiaute-safx3007-3008-1.md` e no `LEIAME.md` do pacote v3:

- Redução de base, diferimento e crédito presumido de IBS-UF/IBS-MUN/CBS — **18 posições zeradas** por falta de campo confirmado no dicionário (PEND-01, `notFieldRequired()`);
- Blocos sem origem na F2D: tributação regular, monofasia, compras governamentais, estorno, antecipação, cashback e ALC/ZFM;
- Posição 130 (`VLR_TOT_NF_IBS_CBS_IS`) — decisão fiscal pendente sobre `ZZ_SFX3TOT` (PEND-18);
- ACH-01 do plano (`U_SAFX3007MSDW()` inalcançável) **já foi resolvido** — a integração existe em `Projeto_Reforma_Trib_Jonatas_V3/.../ProcMsaDW.prw` (checkbox na linha 139, `S3007 = 14` no `safx.ch`, chamada na linha 377), mas **ainda não foi replicada** para `PROTHEUS/Producao/Mastersaf_DW/ProcMsaDW.prw`, que continua com 13 interfaces. Ver H2.
