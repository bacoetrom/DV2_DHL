# Mastersaf_DW_v3 — correções SAFX3007 / SAFX3008

Pacote de implantação com as correções dos cinco achados da validação do arquivo
gerado em **15/12/2026**. Substitui a pasta `Mastersaf_DW_v2`, que continua sendo
a base do leiaute oficial v4 (151 posições no cabeçalho, 125 no item).

> **Nada do leiaute mudou.** Nenhuma posição foi incluída, removida ou
> redimensionada: as correções são de **conteúdo** das posições 17, 27, 28, 29,
> 31, 32, 37, 38, 39, 38/39 (CBS), 104, 107, 108, 109 e 130.

---

## 1. Arquivos e destino

| Arquivo | Destino | Mudou? |
|---|---|---|
| `fontes/DHLSafxRtc.prw` | `PROTHEUS\Producao\Mastersaf_DW\` | **Sim** |
| `fontes/SAFX3007MSDW.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3007\` | **Sim** |
| `fontes/DHLSafx3007.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3007\` | **Sim** |
| `fontes/SAFX3008MSDW.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3008\` | **Sim** |
| `fontes/DHLSafx3008.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX3008\` | **Sim** |
| `includes/safxrtc.ch` | diretório de includes do compilador | **Sim** |
| `includes/safx3008.ch` | diretório de includes do compilador | **Sim** (3 defines de log) |
| `includes/safx3007.ch` | diretório de includes do compilador | Não — vai junto só para garantir a versão v4 |
| `consultas/diagnostico-f2d-cj3.sql` | — | Apoio, não compila |

### Atenção com os includes

Hoje existem **três cópias divergentes** de cada include no workspace
(`PROTHEUS\Includes`, `__Pablo Regis\Include` e `Mastersaf_DW_v2\includes`), e a
cópia em `PROTHEUS\Includes` está **desatualizada** (ainda traz os antigos
defaults `TR0002 / TR0003 / TR0001` em `safxrtc.ch`, que são códigos de regra e
não siglas de tributo). Os três `.ch` deste pacote precisam substituir o que
estiver no diretório de includes que o compilador usa, **antes** de compilar os
fontes — senão a compilação pega defines antigos e os defines novos nem existem.

Depois de implantar em `PROTHEUS\`, replicar para `__Pablo Regis\` conforme a
regra de espelho do projeto.

### Ordem de compilação

1. `safxrtc.ch`, `safx3007.ch`, `safx3008.ch` (copiar para o diretório de includes)
2. `DHLSafxRtc.prw`
3. `DHLSafx3007.prw`, `DHLSafx3008.prw`
4. `SAFX3007MSDW.prw`, `SAFX3008MSDW.prw`

Todos os cinco fontes precisam ser recompilados mesmo que a mudança de um deles
seja pequena: os três `.ch` mudaram e são incluídos por todos.

---

## 2. Parâmetros (SX6)

| Parâmetro | Situação | Conteúdo |
|---|---|---|
| `ZZ_SFXCCLT` | **Não precisa mais ser preenchido** (30/12/2026) | Era para receber "o campo da CJ3 que guarda o `cClassTrib`" — campo que **não existe**: a CJ3 grava os três primeiros dígitos (que são o CST) em `CJ3_CST` e os três últimos em `CJ3_CCT`, e o código completo só existe no cadastro (`CJ2_CSTCCT`). O `DHLSafxRtc` passou a **compor os seis dígitos** a partir dos dois campos. O parâmetro continua valendo como *override*: campo com 6 posições ou mais sai sozinho; com menos, é tratado como os três últimos dígitos e concatenado ao `CJ3_CST` |
| `ZZ_SFX3TOT` | **Novo, opcional** | Composição da posição 130. `"1"` (default, comportamento atual) soma IBS+CBS+IS ao `F3_VALCONT`; `"2"` exporta o `F3_VALCONT` sem somar, para quando o valor contábil já contiver os tributos. Sem criar o parâmetro, vale `"1"` |
| `ZZ_TRIBSUF` / `ZZ_TRIBSMU` / `ZZ_TRIBCBS` | Conferir | Devem conter a **sigla** do tributo (`IBSEST`, `IBSMUN`, `CBSFED`), não o código da regra de cálculo |
| `ZZ_TRIBSEL` | Sem definição | Imposto Seletivo; vazio mantém os campos de IS zerados |

O log do início de cada execução (`DHLSafxRtc:logConfig`) imprime as siglas
resolvidas, o campo do `cClassTrib` e, agora, se o campo do CST do XML existe.
**Conferir esse log antes de analisar o arquivo gerado.**

## 3. Campo do dicionário (SX3) — opcional

`D1_ZZCSTIB` (CST do IBS/CBS do XML, gravado pelo `ProcTaxes.prw`) é usado como
*fallback* do CST nas entradas. Se o campo não existir no SX3, os fontes
compilam e rodam normalmente — apenas sem o fallback, exatamente como o
`DHLTaxes:hasCpsIBSCBS()` já trata.

---

## 4. O que muda em cada posição

| Interface / posição | Antes (15/12) | Depois |
|---|---|---|
| 3008 — 17 `COD_UND_PADRAO` | `B1_UM` sempre (UN) | Mesma regra da SAFX08: `B1_SEGUM` quando `A5_UMNFE`/`A7_UMNFE` = `2`, senão `D1_UM`/`D2_UM` (CA); `B1_UM` nas entradas sem formulário próprio |
| 3008 — 27 / 3007 — 37 `CST_IBS_CBS` | `@` no item, CST da maioria no cabeçalho | CST acordado entre as siglas, com fallback pelo XML; divergência entre itens deixa o cabeçalho em branco e o item vai para o log |
| 3008 — 28 / 3007 — 38 `CCLASS_IBS_CBS` | `@` | Código de 6 dígitos composto de `CJ3_CST` + `CJ3_CCT` (30/12/2026). No 3007 só sai preenchido quando todos os itens concordam — divergindo, fica em branco, pela mesma regra do CST |
| 3008 — 29 / 3007 — 39 e 109 `BC_IBS_CBS` | Base dobrada no item tributado e igual ao valor dos produtos nos imunes | Base não é mais somada dentro do item e é zerada no CST 400/410/820 |
| 3008 — 31, 32, 38, 39, 107, 108 | Valor da F2D | Zerados quando o CST dispensa IBS/CBS |
| 3007 — 107 / 3008 — 104 `CHAVE_DFE_REF` | `@` | Chave resolvida pelo documento de origem da SFT (`FT_NFORI`/`FT_SERORI`) |
| 3007 — 130 `VLR_TOT_NF_IBS_CBS_IS` | `F3_VALCONT` + tributos, sempre | Igual por default; condicionado a `ZZ_SFX3TOT` |

### Resultado esperado na nota da validação

| Campo | Saiu em 15/12 | Deve sair agora |
|---|---|---|
| 3008 item 01, campo 29 | `38546` | `19273` |
| 3008 itens 02–06, campo 29 | valor dos produtos | `0` |
| 3007 campos 39 e 109 | `404938` | `19273` |
| 3008 item 01, campos 27 e 28 | `@` / `@` | `000` / `000001` (o 28 agora vem de `CJ3_CST` + `CJ3_CCT`) |
| 3007 campos 37 e 38 | `410` / `@` | em branco no 37 (os itens divergem: 000 e 410) e `000001` no 38 |
| 3007 campo 107 | `@` | `35190602836056008433551020000004191100116788` |
| 3008 itens 01–03, campo 17 | `UN` | `CA` |

> **O campo 37 do cabeçalho sai em branco de propósito.** Essa nota tem CST 000
> no item 01 e 410 nos itens 02 a 06; com CSTs diferentes entre itens, o
> cabeçalho não pode afirmar nenhum deles — a informação correta está no item
> (SAFX3008 posição 27). Era justamente o `410` indevido que a correção
> eliminou. Se o Tax One exigir conteúdo nessa posição, é decisão fiscal de
> qual CST eleger, e aí muda a regra do `totRtc`.

---

## 5. Como validar depois de compilar

1. Conferir o log de abertura (`[SAFX3007] Siglas de tributo ...`): siglas,
   `cClassTrib` e `CST-XML`.
2. Rodar a consulta `consultas/diagnostico-f2d-cj3.sql` para a nota de teste e
   guardar o resultado — ele explica qualquer divergência que sobrar.
3. Gerar o período da nota de teste e comparar com a tabela da §4.
4. Conferir a **conciliação entre as duas interfaces**: as posições 1 a 18 da
   SAFX3008 têm de sair idênticas às da SAFX08 para o mesmo item — em especial
   a unidade (posição 17).
5. Conferir o log de conferência (`Conferencia da Exportacao SAFX3008`): itens
   sem CST e itens com CST 620/800/810/811 aparecem ali, com a linha gravada
   normalmente. Esses registros entram na SZ2 como **alerta**, não como falha —
   a execução não aparece como exportação com erro por causa deles.

## 6. Risco e retorno

As mudanças são todas no conteúdo de campos e no cursor de itens; nenhuma toca
`DHLSafx.prw`, `MsafDWFile.prw` nem qualquer outra interface SAFX. O retorno é a
recompilação dos cinco fontes da `Mastersaf_DW_v2` e dos includes anteriores.

Ponto de atenção da revisão: as cinco colunas novas do cursor de itens entram
como **subconsulta escalar**, não como `JOIN`, justamente para que nenhuma delas
possa multiplicar a linha do item e dobrar o arquivo.

## 7. O que continua em aberto

- **Posição 130 (PEND-18)** — a divergência real não é da SAFX3007: o `vNF` do
  XML é 3.876,89 (com os R$ 20,24 de IBS+CBS em `vOutro`) e o `F3_VALCONT` do
  livro é 3.856,65, que é o que a SAFX07 exporta. Decidir com o fiscal se o
  valor contábil deveria incluir `vOutro`; se passar a incluir, trocar
  `ZZ_SFX3TOT` para `"2"` **no mesmo dia**, senão a posição 130 conta os
  tributos duas vezes.
- ~~**`ZZ_SFXCCLT`**~~ — **resolvido em 30/12/2026.** O `cClassTrib` não depende
  mais do parâmetro: a CJ3 guarda o código em dois campos (`CJ3_CST`, os três
  primeiros dígitos, e `CJ3_CCT`, os três últimos) e o `DHLSafxRtc` compõe os
  seis. Só volta a sair em branco se `CJ3_CCT` não existir no SX3 desta base —
  o log de abertura avisa.
- **Blocos sem origem na F2D** — tributação regular, crédito presumido,
  monofasia, compras governamentais, estorno, antecipação, cashback e ALC/ZFM
  continuam zerados, como registrado em
  `plan/conformidade-leiaute-safx3007-3008-1.md`.
