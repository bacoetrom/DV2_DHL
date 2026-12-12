---
goal: Conformidade dos includes safx3007.ch / safx3008.ch com o leiaute oficial recebido (CSV do manual)
version: 2.0
date_created: 2026-12-11
last_updated: 2026-12-11
owner: DHL - Equipe Protheus / Fiscal (DV2)
status: 'Leiaute corrigido nas 2 arvores — pendencias de origem de dado em aberto'
tags: [conformidade, leiaute, safx3007, safx3008, reforma-tributaria, ibs-cbs, imposto-seletivo, mastersaf-dw]
planos_relacionados:
  - plan/plano-safx3007-3008-rtc-1.md
  - plan/achados-pasta-pablo-regis-sft-sf3-1.md
fonte_oficial: "__Pablo Regis/Mastersaf_DW/SAFX - 3007 e 3008.csv"
---

# Conformidade de leiaute — SAFX3007 / SAFX3008

![Status: Leiaute corrigido](https://img.shields.io/badge/leiaute-corrigido-brightgreen)
![Origem de dado: pendente](https://img.shields.io/badge/origem%20de%20dado-pendente-yellow)

> O manual oficial chegou (`SAFX - 3007 e 3008.csv`, 218 campos) e encerrou a pendência
> BLOQUEANTE de [plano-safx3007-3008-rtc-1.md](plano-safx3007-3008-rtc-1.md). A versão 1.0
> deste documento reprovou o leiaute preliminar; **os includes e as classes foram reescritos
> em 11/12/2026** e esta versão registra o estado posterior ao ajuste.

Conferência automática de 100% dos campos: nome técnico, ordem, tamanho e decimais.

## Veredito

| | SAFX3007 | SAFX3008 |
|---|---:|---:|
| Campos no manual oficial | 130 | 88 |
| Posições no include | **130** | **88** |
| Nome, ordem, tamanho e decimais conformes | **130 (100%)** | **88 (100%)** |
| Posições com dado de origem real | **33** | **29** |
| Posições em zero/branco por falta de origem | 97 | 59 |

Antes do ajuste eram 2 de 130 e 11 de 88 conformes — ver o histórico na seção
"Achados estruturais", que descreve o que estava errado e segue valendo como registro da
decisão. O que mudou está em "O que foi implementado".

### SAFX3007 — cobertura por bloco

| Posições | Bloco | Campos | Com dado | Zero/branco |
|---|---|---:|---:|---:|
| 1–11 | Chave de ligacao com a SAFX07 | 11 | 10 | 1 |
| 12–27 | Atributos da operacao | 16 | 2 | 14 |
| 28–28 | Compra governamental | 1 | 0 | 1 |
| 29–36 | Imposto Seletivo | 8 | 5 | 3 |
| 37–40 | IBS/CBS - base e CST comuns | 4 | 3 | 1 |
| 41–47 | IBS UF | 7 | 2 | 5 |
| 48–55 | IBS Municipio | 8 | 2 | 6 |
| 56–63 | CBS | 8 | 2 | 6 |
| 64–71 | Tributacao regular | 8 | 0 | 8 |
| 72–81 | Credito presumido | 10 | 0 | 10 |
| 82–100 | Monofasia | 19 | 0 | 19 |
| 101–106 | Compras governamentais | 6 | 0 | 6 |
| 107–107 | DF-e referenciado | 1 | 0 | 1 |
| 108–130 | Totais do documento | 23 | 7 | 16 |

### SAFX3008 — cobertura por bloco

| Posições | Bloco | Campos | Com dado | Zero/branco |
|---|---|---:|---:|---:|
| 1–18 | Chave de ligacao com a SAFX08 | 18 | 15 | 3 |
| 19–26 | Imposto Seletivo | 8 | 5 | 3 |
| 27–30 | IBS/CBS - base e CST comuns | 4 | 3 | 1 |
| 31–37 | IBS UF | 7 | 2 | 5 |
| 38–45 | CBS | 8 | 2 | 6 |
| 46–51 | Tributacao regular | 6 | 0 | 6 |
| 52–61 | Credito presumido | 10 | 0 | 10 |
| 62–80 | Monofasia | 19 | 0 | 19 |
| 81–86 | Compras governamentais | 6 | 0 | 6 |
| 87–87 | Valor do item | 1 | 1 | 0 |
| 88–88 | Item do doc. referenciado | 1 | 1 | 0 |

## O que foi implementado

### Includes reescritos a partir do CSV

`safx3007.ch` e `safx3008.ch` foram **gerados do manual**, não transcritos: ordem, tamanho e
decimais saem direto da planilha. A convenção `NNNVNN` do manual é "inteiros V decimais" e
coincide com a do projeto — `003V004` → `{pos,7,4}`, `015V002` → `{pos,17,2}`,
`011V004` → `{pos,15,4}`.

As listas de obrigatórios (`VLD_3007_FIELD`, `VLD_3008_FIELD`) seguem a marca `(*)` do
manual. Duas exceções, documentadas no próprio include: `COD_BEM` (3008 pos. 15) e
`COD_INC_BEM` (16) são marcados obrigatórios, mas o manual determina, na descrição do campo
12, que **não sejam preenchidos** quando `IND_BEM_PATR = "N"` — que é o caso desta interface,
que exporta produto e não bem do ativo. Exigi-los reprovaria toda linha. A SAFX08 já resolve
assim (`DHLSafx08.prw:472-473`).

### Chave alinhada

`DATA_FISCAL` entrou na posição 3 e passou a ser calculada pela regra do manual, que é a que
a SAFX08 já usa (`DHLSafx08.prw:222`): **entrada → `F3_ENTRADA`, saída → `F3_EMISSAO`**. Ela
é resolvida uma única vez no cabeçalho (`DHLSafx3007:getDtFiscal()`) e chega ao item pelo
contexto, para que as duas interfaces não divirjam na chave.

`MOVTO_E_S` usa `SAFX_DOCUMENTO_ENTRADA`/`SAFX_DOCUMENTO_SAIDA` (`"1"`/`"9"`), que já estavam
certos frente ao domínio oficial, e `IDENT_FIS_JUR` virou `IND_FIS_JUR`.

### Campos novos que ganharam origem

| Campo | Posição | Origem |
|---|---:|---|
| `TIPO_CHAVE_DFE` | 3007 · 13 | `"2"` (NF-e). Obrigatório; a interface trata modelo 55 |
| `FINALIDADE_EMISSAO_NFE` | 3007 · 15 | `F3_TIPO`: `D`/`B` → 4 devolução, `5` → crédito, `6` → débito, resto → 1 normal |
| `CST_IBS_CBS` | 3007 · 37 · 3008 · 27 | CST único resolvido das três siglas; divergindo entre elas sai em branco |
| `CCLASS_IBS_CBS` | 3007 · 38 · 3008 · 28 | `cClassTrib` da CJ3, agregado só para IBS/CBS |
| `CCLASS_IS` | 3007 · 30 · 3008 · 20 | `cClassTrib` da CJ3, agregado só para o IS |
| `BC_IBS_CBS` | 3007 · 39 · 3008 · 29 | base única: as bases por competência **não somam** |
| `IND_BEM_PATR` | 3008 · 12 | `"N"` — a interface exporta produto (SAFX2013), não bem (SAFX13) |
| `COD_UND_PADRAO` | 3008 · 17 | `B1_UM`. Resolve a PEND-05: o manual pede a unidade de controle de estoque, não a da linha |
| `VLR_TOT_ITEM` | 3008 · 87 | `FT_TOTAL` |
| `NUM_ITEM_DOC_REFER` | 3008 · 88 | `FT_ITEMORI`; com documento de origem e sem item, `"1"`, como o manual determina |
| `VLR_TOT_NF_IBS_CBS_IS` | 3007 · 130 | `F3_VALCONT` + IBS + CBS + IS — **PEND-18**, ver abaixo |

### Agregação de tributos

`DHLSafxRtc` passou a devolver o `cClassTrib` em **duas** colunas (`RTCCLSIC` para IBS/CBS e
`RTCCLSIS` para o IS), porque o leiaute os separa. Era uma coluna só, com `MAX` sobre todas as
siglas — o que misturaria a classificação do IS com a do IBS/CBS.

Também entrou uma blindagem no Imposto Seletivo: com `ZZ_TRIBSEL` vazio a comparação era
`TRIB = ''` e, em banco que não equipara string vazia a nulo, **todo registro da F2D com
tributo em branco entraria como Imposto Seletivo**. Agora o parâmetro vazio vira a sentinela
`RTC_TRIB_NAOCFG`, que não casa com nada, e `hasTribIS()` continua reportando "não
configurado" no log.

### Campos que saíram

As 41 posições da 3007 e as 35 da 3008 que o leiaute preliminar tinha e o oficial não tem
foram removidas — eram dado do próprio documento, que continua saindo pela SAFX07/08. Com
elas saiu também o que as alimentava: `totRtc()` não totaliza mais mercadoria, contábil,
desconto, frete, seguro e outras despesas; o cursor de itens não seleciona mais descrição,
NBM, CFOP, natureza, quantidade, preço unitário nem os valores de rateio; e o cursor de
cabeçalho não traz mais inscrição, tipo, UF e município do participante.

O `GROUP BY` da `qryCab()` **não foi tocado**: `F3_ESTADO`, `F3_EMINFE`, `F3_CODRET`,
`F3_ESPECIE`, `F3_DTCANC` e `F3_CHVNFE` seguem selecionados porque definem a granularidade da
agregação — removê-los mudaria a contagem de documentos do arquivo, o que não é efeito de
ajuste de leiaute.

### Verificação executada

| Checagem | Resultado |
|---|---|
| Posições 1–130 e 1–88 preenchidas exatamente uma vez | ✅ nas 2 árvores |
| `#define` por interface = posições do manual | ✅ 130 e 88 |
| Nome, ordem, tamanho e decimais × CSV | ✅ 218 de 218 |
| Referência órfã a define removido | ✅ nenhuma |
| Coluna selecionada e não consumida | ✅ nenhuma (fora do `GROUP BY`) |
| Encoding CP-1252 e CRLF, sem BOM | ✅ 7 arquivos por árvore |

Não foi possível **compilar**: o include path configurado
(`.vscode/settings.json` → `D:\TDS\Workspace_Protheus_Prd\PROTHEUS\Includes`) não existe
nesta máquina. A verificação acima é estática.

## Pendências de origem de dado

Nenhum valor é estimado: campo de valor e de percentual sai **zero**, campo de código e de
indicador sai com o marcador de nulo. A F2D entrega base, alíquota, valor, CST e
classificação tributária — e nada mais.

| Pendência | Campos | O que falta |
|---|---|---|
| PEND-01 | diferimento, tributo devolvido, redução de alíquota, alíquota efetiva, valor bruto (3007: 43–47, 50–55, 58–63, 110–111, 113–114 · 3008: 33–37, 40–45) | campo correspondente na F2D |
| PEND-02 | `CHAVE_DFE_REF` (3007 · 107) | a SF3 não guarda a chave do referenciado; quem resolve hoje é a família DHLSafx116 |
| PEND-03 | `SUB_SERIE_DOCFIS` | a SAFX07/08 também exporta em branco |
| PEND-06 | `COD_MUN_FT_GER_IBS_CBS` (3007 · 12) | depende de `indPres`, que a SF3 não tem |
| PEND-07/08 | `DESC_CHAVE_DFE`, `FINALIDADE_EMISSAO_NFSE` | só se aplicam a tipo de chave 9 e a NFS-e |
| PEND-09 | `TIPO_NF_DEBITO`, `TIPO_NF_CREDITO` | domínio sem correspondência cadastrada; definição fiscal |
| PEND-10 | indicadores da operação (3007 · 19–27) | nenhum tem origem na SF3 |
| PEND-11 | compras governamentais (3007 · 28, 101–106 · 3008 · 81–86) | sem origem |
| PEND-12 | IS *ad rem*: alíquota específica, unidade tributável, quantidade | sem origem |
| PEND-13 | `VLR_MON_DOCREF_N_INC_IBS_CBS` | sem origem |
| PEND-14 | tributação regular (3007 · 64–71 · 3008 · 46–51) | a F2D grava o tributo apurado, não o contrafactual |
| PEND-15 | crédito presumido (3007 · 72–81, 117–122 · 3008 · 52–61) | sem campo na F2D |
| PEND-16 | monofasia (3007 · 82–100, 124–129 · 3008 · 62–80) | sem origem |
| PEND-17 | `COD_BEM`, `COD_INC_BEM` (3008 · 15–16) | em branco por determinação do manual — não é falta de origem |
| PEND-18 | `VLR_TOT_NF_IBS_CBS_IS` (3007 · 130) | o manual não diz se o total já vem com os tributos embutidos. Hoje sai `F3_VALCONT` + IBS + CBS + IS. **Confirmar com o fiscal** |

Pendências encerradas pelo manual: **PEND-04** (zero × marcador de nulo — o leiaute define o
tipo de cada campo) e **PEND-05** (unidade de medida — o manual pede a de controle de
estoque, `B1_UM`).

## Achados estruturais

Registro do que a versão 1.0 encontrou. Mantido porque sustenta as decisões aplicadas e porque
dois itens seguem abertos fora do desenvolvimento (EST-02 e EST-04).

### EST-01 — ✅ corrigido · a chave do SAFX3007 segue o padrão da SAFX08

O oficial põe `DATA_FISCAL` na posição 3. O include preliminar copiou a chave da SAFX07, que
**não tem** esse campo ([safx07.ch:11-20](../PROTHEUS/Includes/safx07.ch#L11-L20)), e por isso
tudo de 3 a 11 andava uma casa — o arquivo saía desalinhado da terceira coluna em diante.
O nome também mudou: o oficial usa `IND_FIS_JUR`, como a SAFX08, não `IDENT_FIS_JUR`.

A chave da SAFX3008 (1 a 18) é idêntica à da SAFX08
([safx08.ch:4-21](../PROTHEUS/Includes/safx08.ch#L4-L21)), inclusive na ordem — mas
`COD_PRODUTO` passou de 35 para 60 e `COD_BEM` de 30 para 60.

### EST-02 — ⚠️ aberto (Fiscal) · a SAFX3007/3008 é complemento da SAFX07/08, não substituta

A descrição do campo 3 do manual é explícita: *"Informar a data fiscal contida na SAFX07 […]
(campo 20 da SAFX07)"*. O leiaute oficial **não tem** nenhum campo de dado do documento em si:
sem valor da nota, CFOP, chave da NF-e, situação, cancelamento, UF, município de origem/destino,
frete, seguro ou desconto. Ele traz a chave de ligação e, dali em diante, só Reforma Tributária.

Isso explica o sintoma que originou a análise ("os arquivos saíram iguais aos da SAFX07/08"):
o include preliminar levava para a 3007 **27 colunas que pertencem à SAFX07**. Foram removidas.

Reflexo no CON-001
([achados-pasta-pablo-regis-sft-sf3-1.md:237](achados-pasta-pablo-regis-sft-sf3-1.md#L237)):
a decisão de que "a SAFX3007/3008 substitui o DW legado" **não se sustenta no leiaute oficial**.
As duas interfaces convivem por construção. **O CON-001 precisa ser reaberto com a área fiscal.**

### EST-03 — ✅ corrigido · IBS e CBS compartilham base, CST e classificação tributária

O oficial tem **um** `BC_IBS_CBS`, **um** `CST_IBS_CBS` e **um** `CCLASS_IBS_CBS`, e depois
alíquota e valor **por competência** (IBS UF, IBS Município, CBS). O include modelava base e CST
separados por competência. Corrigido no include, na agregação da `DHLSafxRtc` e nos métodos
`cstComum()` / `baseComum()` das duas classes — as bases por competência **não somam**, incidem
sobre a mesma base.

### EST-04 — ⚠️ aberto (Fiscal / Thomson Reuters) · a SAFX3008 não detalha IBS municipal por item

No item, o municipal só aparece em compras governamentais (83 e 84). Não há `ALIQ_IBS_MUN`,
`VLR_IBS_MUN`, diferimento nem tributação regular municipal na SAFX3008 — todos existem apenas
na SAFX3007 (48–55 e 68–69). O include foi feito conforme o manual, mas **se for omissão do
manual, o impacto no arquivo de itens é grande**. Confirmar.

### EST-05 — ✅ corrigido · tamanhos e convenção numérica

A convenção `NNNVNN` bate com a do projeto; nenhum ajuste foi necessário. Os dois tamanhos que
cresceram (`COD_PRODUTO` e `COD_BEM`, para 60) foram aplicados.

### EST-06 — ⚪ encerrado por decisão · a origem do dado

Os nomes dos blocos ausentes na F2D (tributação regular, crédito presumido, monofasia *ad rem*,
compras governamentais) coincidem com os grupos do XML da NF-e que o `ProcMsaNFe.prw` já lê —
`gIBSCBS`, `gCBS`, `gMono`, `gIBSUF`, `gTribRegular`, `gIBSMun`, `gTribCompraGov`,
`gIBSCredPres`, `gCBSCredPres`, `pAliqEfet`, `adRemIBS`, entre outros.

**Decisão de 11/12/2026: não vincular a geração da SAFX3007/3008 ao XML.** A origem permanece
F2D/CJ3 e os campos sem correspondência saem zerados, conforme as pendências acima. O
levantamento fica registrado aqui caso a decisão seja revista.

## Impacto nos fontes — aplicado

| Fonte | O que mudou |
|---|---|
| `Include/safx3007.ch` | reescrito — 130 posições geradas do CSV |
| `Include/safx3008.ch` | reescrito — 88 posições geradas do CSV |
| `Include/safxrtc.ch` | `RTC_COL_CLSTRIB` virou `RTC_COL_CLS_IC` + `RTC_COL_CLS_IS`; nova sentinela `RTC_TRIB_NAOCFG` |
| `Mastersaf_DW/DHLSafxRtc.prw` | agrega `cClassTrib` por grupo de tributo; blindagem do IS não configurado |
| `SAFX3007/DHLSafx3007.prw` | `addLine()` reescrito; novos `cstComum()`, `baseComum()`, `finalidade()`, `getDtFiscal()` |
| `SAFX3008/DHLSafx3008.prw` | `addLine()` reescrito; novos `cstComum()`, `baseComum()`, `itemRef()` |
| `SAFX3007/SAFX3007MSDW.prw` | `totRtc()` sem valores do documento; `ctxCab()` com data fiscal; cursores enxugados |

Aplicado nas **duas árvores** (`PROTHEUS/` e `__Pablo Regis/`). Na mesma passagem foi encerrado
o item 7 pendente em
[achados-pasta-pablo-regis-sft-sf3-1.md:354](achados-pasta-pablo-regis-sft-sf3-1.md#L354):
o patch do ACH-01 — sigla do tributo resolvida pela `F2B`, em vez de comparar `F2D_TRIB` com
`TR0002`/`TR0003`/`TR0001` — existia só na pasta de compilação e agora está nas duas. Era o
defeito que zerava IBS e CBS em silêncio na árvore `PROTHEUS/`. O ACH-07 também foi fechado:
`SAFX3007MSDW.prw` e `SAFX3008MSDW.prw` da árvore `PROTHEUS/` deixaram de usar `protheus.ch`.

As duas árvores passaram a ser **idênticas nos 7 fontes, com uma única divergência deliberada**:
a trava `lLib` em
[SAFX3007MSDW.prw:91](../__Pablo%20Regis/Mastersaf_DW/SAFX3007/SAFX3007MSDW.prw#L91), forçada em
`.T.` na pasta de compilação e mantida em `GetNewPar("ZZ_SFX3007", .F.)` em `PROTHEUS/`.

## Próximos passos

| # | Ação | Dono |
|---|---|---|
| 1 | ~~Reescrever os includes a partir do CSV~~ | ✅ feito |
| 2 | ~~Reescrever as classes e ajustar a agregação~~ | ✅ feito |
| 3 | **Compilar** as 2 árvores e validar que os 7 fontes sobem sem erro | Desenvolvimento |
| 4 | Confirmar EST-04 — IBS municipal por item — com a Thomson Reuters | Fiscal |
| 5 | Reabrir o CON-001 à luz do EST-02 — as duas interfaces convivem | Fiscal |
| 6 | Confirmar a PEND-18 — composição do valor total da nota | Fiscal |
| 7 | Gerar um arquivo de amostra e conferir o alinhamento posicional no importador | Fiscal + Desenvolvimento |
| 8 | Decidir o destino das demais pendências de origem (PEND-01, 09 a 16) | Fiscal |


## Anexo — SAFX3007 campo a campo

`Leiaute`: conformidade de nome, ordem, tamanho e decimais com o manual.
`Dado`: 🟢 origem real · ⚪ zero ou branco por pendência.

| # | Campo oficial | Tam. | Dec. | Tipo | Obr. | Leiaute | Dado |
|---:|---|---:|---:|:-:|:-:|:-:|:-:|
| 1 | `COD_EMPRESA` | 3 | 0 | A | (*) | ✅ | 🟢 |
| 2 | `COD_ESTAB` | 6 | 0 | A | (*) | ✅ | 🟢 |
| 3 | `DATA_FISCAL` | 8 | 0 | N | (*) | ✅ | 🟢 |
| 4 | `MOVTO_E_S` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 5 | `NORM_DEV` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 6 | `COD_DOCTO` | 5 | 0 | A | (*) | ✅ | 🟢 |
| 7 | `IND_FIS_JUR` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 8 | `COD_FIS_JUR` | 14 | 0 | A | (*) | ✅ | 🟢 |
| 9 | `NUM_DOCFIS` | 12 | 0 | A | (*) | ✅ | 🟢 |
| 10 | `SERIE_DOCFIS` | 3 | 0 | A |  | ✅ | 🟢 |
| 11 | `SUB_SERIE_DOCFIS` | 2 | 0 | A |  | ✅ | ⚪ |
| 12 | `COD_MUN_FT_GER_IBS_CBS` | 7 | 0 | N |  | ✅ | ⚪ |
| 13 | `TIPO_CHAVE_DFE` | 1 | 0 | N | (*) | ✅ | 🟢 |
| 14 | `DESC_CHAVE_DFE` | 255 | 0 | A |  | ✅ | ⚪ |
| 15 | `FINALIDADE_EMISSAO_NFE` | 1 | 0 | N |  | ✅ | 🟢 |
| 16 | `FINALIDADE_EMISSAO_NFSE` | 1 | 0 | N |  | ✅ | ⚪ |
| 17 | `TIPO_NF_DEBITO` | 2 | 0 | A |  | ✅ | ⚪ |
| 18 | `TIPO_NF_CREDITO` | 2 | 0 | A |  | ✅ | ⚪ |
| 19 | `IND_OPER_FINAL` | 1 | 0 | N |  | ✅ | ⚪ |
| 20 | `IND_OPER_USO_CONS_PESSOAL` | 1 | 0 | N |  | ✅ | ⚪ |
| 21 | `IND_OPER_FORNECIMENTO` | 10 | 0 | A |  | ✅ | ⚪ |
| 22 | `IND_DESTINATARIO_SERVICO` | 1 | 0 | N |  | ✅ | ⚪ |
| 23 | `IND_COMPRA_MOMENTO_OPER` | 1 | 0 | N |  | ✅ | ⚪ |
| 24 | `IND_INTERM` | 1 | 0 | N |  | ✅ | ⚪ |
| 25 | `IND_COMPRA_GOVERN` | 1 | 0 | N |  | ✅ | ⚪ |
| 26 | `TIPO_OPERACAO` | 1 | 0 | N |  | ✅ | ⚪ |
| 27 | `TIPO_ENTE_GOVERN` | 1 | 0 | N |  | ✅ | ⚪ |
| 28 | `PERC_RED_ALIQ_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 29 | `CST_IS` | 3 | 0 | A |  | ✅ | 🟢 |
| 30 | `CCLASS_IS` | 6 | 0 | A |  | ✅ | 🟢 |
| 31 | `BC_IS` | 17 | 2 | N |  | ✅ | 🟢 |
| 32 | `ALIQ_IS` | 7 | 4 | N |  | ✅ | 🟢 |
| 33 | `ALIQ_ESP_UNID_MED_APR_IS` | 7 | 4 | N |  | ✅ | ⚪ |
| 34 | `VLR_IS` | 17 | 2 | N |  | ✅ | 🟢 |
| 35 | `UNID_MED_TRIBUT_IS` | 6 | 0 | A |  | ✅ | ⚪ |
| 36 | `QTD_TRIB_IS` | 15 | 4 | N |  | ✅ | ⚪ |
| 37 | `CST_IBS_CBS` | 3 | 0 | A |  | ✅ | 🟢 |
| 38 | `CCLASS_IBS_CBS` | 6 | 0 | A |  | ✅ | 🟢 |
| 39 | `BC_IBS_CBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 40 | `VLR_MON_DOCREF_N_INC_IBS_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 41 | `ALIQ_IBS_UF` | 7 | 4 | N |  | ✅ | 🟢 |
| 42 | `VLR_IBS_UF` | 17 | 2 | N |  | ✅ | 🟢 |
| 43 | `PERC_DIF_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 44 | `VLR_DIF_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 45 | `VLR_TRIB_DEV_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 46 | `PERC_RED_ALIQ_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 47 | `ALIQ_EFET_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 48 | `ALIQ_IBS_MUN` | 7 | 4 | N |  | ✅ | 🟢 |
| 49 | `VLR_IBS_MUN` | 17 | 2 | N |  | ✅ | 🟢 |
| 50 | `PERC_DIF_IBS_MUN` | 7 | 4 | N |  | ✅ | ⚪ |
| 51 | `VLR_DIF_IBS_MUN` | 17 | 2 | N |  | ✅ | ⚪ |
| 52 | `VLR_BRUTO_IBS_MUN` | 17 | 2 | N |  | ✅ | ⚪ |
| 53 | `VLR_TRIB_DEV_IBS_MUN` | 17 | 2 | N |  | ✅ | ⚪ |
| 54 | `PERC_RED_ALIQ_IBS_MUN` | 7 | 4 | N |  | ✅ | ⚪ |
| 55 | `ALIQ_EFET_IBS_MUN` | 7 | 4 | N |  | ✅ | ⚪ |
| 56 | `ALIQ_CBS` | 7 | 4 | N |  | ✅ | 🟢 |
| 57 | `VLR_CBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 58 | `PERC_DIF_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 59 | `VLR_DIF_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 60 | `VLR_BRUTO_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 61 | `VLR_TRIB_DEV_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 62 | `PERC_RED_ALIQ_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 63 | `ALIQ_EFET_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 64 | `CST_TRIB_REG_IBS_CBS` | 3 | 0 | A |  | ✅ | ⚪ |
| 65 | `CCLASS_TRIB_REG_IBS_CBS` | 6 | 0 | A |  | ✅ | ⚪ |
| 66 | `ALIQ_IBS_TRIB_REG_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 67 | `VLR_TRIB_REG_TRIB_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 68 | `ALIQ_TRIB_REG_IBS_MUN` | 7 | 4 | N |  | ✅ | ⚪ |
| 69 | `VLR_TRIB_REG_TRIB_IBS_MUN` | 17 | 2 | N |  | ✅ | ⚪ |
| 70 | `ALIQ_TRIB_REG_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 71 | `VLR_TRIB_REG_TRIB_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 72 | `CCLASS_CRED_PRES_IBS` | 3 | 0 | A |  | ✅ | ⚪ |
| 73 | `PERC_CRED_PRES_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 74 | `ALIQ_CRED_PRES_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 75 | `VLR_CRED_PRES_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 76 | `VLR_CRED_PRES_C_SUS_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 77 | `CCLASS_CRED_PRES_CBS` | 3 | 0 | A |  | ✅ | ⚪ |
| 78 | `PERC_CRED_PRES_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 79 | `ALIQ_CRED_PRES_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 80 | `VLR_CRED_PRES_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 81 | `VLR_CRED_PRES_C_SUS_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 82 | `QTD_TRIB_MONO_IBS_CBS` | 15 | 4 | N |  | ✅ | ⚪ |
| 83 | `ALIQ_AD_REM_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 84 | `ALIQ_AD_REM_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 85 | `VLR_MONO_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 86 | `VLR_MONO_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 87 | `QTD_TRIB_RET_MONO_IBS_CBS` | 15 | 4 | N |  | ✅ | ⚪ |
| 88 | `ALIQ_AD_REM_RET_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 89 | `VLR_MONO_RET_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 90 | `ALIQ_AD_REM_RET_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 91 | `VLR_MONO_RET_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 92 | `QTD_TRIB_RET_ANT_IBS_CBS` | 15 | 4 | N |  | ✅ | ⚪ |
| 93 | `ALIQ_AD_REM_RET_ANT_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 94 | `VLR_RET_ANT_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 95 | `ALIQ_AD_REM_RET_ANT_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 96 | `VLR_RET_ANT_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 97 | `PERC_DIF_MONO_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 98 | `VLR_MONO_DIF_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 99 | `PERC_DIF_MONO_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 100 | `VLR_MONO_DIF_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 101 | `ALIQ_IBS_UF_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 102 | `VLR_IBS_UF_COMPRA_GOVERN` | 17 | 2 | N |  | ✅ | ⚪ |
| 103 | `ALIQ_IBS_MUN_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 104 | `VLR_IBS_MUN_COMPRA_GOVERN` | 17 | 2 | N |  | ✅ | ⚪ |
| 105 | `ALIQ_CBS_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 106 | `VLR_CBS_COMPRA_GOVERN` | 17 | 2 | N |  | ✅ | ⚪ |
| 107 | `CHAVE_DFE_REF` | 44 | 0 | N |  | ✅ | ⚪ |
| 108 | `VLR_TOT_IS` | 17 | 2 | N |  | ✅ | 🟢 |
| 109 | `VLR_TOT_BC_IBS_CBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 110 | `VLR_TOT_DIF_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 111 | `VLR_TOT_DEV_TRIB_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 112 | `VLR_TOT_IBS_UF` | 17 | 2 | N |  | ✅ | 🟢 |
| 113 | `VLR_TOT_DIF_IBS_MUN` | 17 | 2 | N |  | ✅ | ⚪ |
| 114 | `VLR_TOT_DEV_TRIB_IBS_MUN` | 17 | 2 | N |  | ✅ | ⚪ |
| 115 | `VLR_TOT_IBS_MUN` | 17 | 2 | N |  | ✅ | 🟢 |
| 116 | `VLR_TOT_IBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 117 | `VLR_TOT_CRED_PRES_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 118 | `VLR_TOT_CRED_PRES_C_SUS_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 119 | `VLR_TOT_CRED_PRES_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 120 | `VLR_TOT_CRED_PRES_C_SUS_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 121 | `VLR_TOT_DIF_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 122 | `VLR_TOT_DEV_TRIB_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 123 | `VLR_TOT_CBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 124 | `TOT_MONO_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 125 | `TOT_MONO_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 126 | `TOT_MONO_RET_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 127 | `TOT_MONO_RET_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 128 | `TOT_MONO_RET_ANT_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 129 | `TOT_MONO_RET_ANT_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 130 | `VLR_TOT_NF_IBS_CBS_IS` | 17 | 2 | N |  | ✅ | 🟢 |


## Anexo — SAFX3008 campo a campo

`Leiaute`: conformidade de nome, ordem, tamanho e decimais com o manual.
`Dado`: 🟢 origem real · ⚪ zero ou branco por pendência.

| # | Campo oficial | Tam. | Dec. | Tipo | Obr. | Leiaute | Dado |
|---:|---|---:|---:|:-:|:-:|:-:|:-:|
| 1 | `COD_EMPRESA` | 3 | 0 | A | (*) | ✅ | 🟢 |
| 2 | `COD_ESTAB` | 6 | 0 | A | (*) | ✅ | 🟢 |
| 3 | `DATA_FISCAL` | 8 | 0 | N | (*) | ✅ | 🟢 |
| 4 | `MOVTO_E_S` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 5 | `NORM_DEV` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 6 | `COD_DOCTO` | 5 | 0 | A | (*) | ✅ | 🟢 |
| 7 | `IND_FIS_JUR` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 8 | `COD_FIS_JUR` | 14 | 0 | A | (*) | ✅ | 🟢 |
| 9 | `NUM_DOCFIS` | 12 | 0 | A | (*) | ✅ | 🟢 |
| 10 | `SERIE_DOCFIS` | 3 | 0 | A |  | ✅ | 🟢 |
| 11 | `SUB_SERIE_DOCFIS` | 2 | 0 | A |  | ✅ | ⚪ |
| 12 | `IND_BEM_PATR` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 13 | `IND_PRODUTO` | 1 | 0 | A | (*) | ✅ | 🟢 |
| 14 | `COD_PRODUTO` | 60 | 0 | A | (*) | ✅ | 🟢 |
| 15 | `COD_BEM` | 60 | 0 | A | (*) | ✅ | ⚪ |
| 16 | `COD_INC_BEM` | 6 | 0 | A | (*) | ✅ | ⚪ |
| 17 | `COD_UND_PADRAO` | 8 | 0 | A | (*) | ✅ | 🟢 |
| 18 | `NUM_ITEM` | 5 | 0 | N | (*) | ✅ | 🟢 |
| 19 | `CST_IS` | 3 | 0 | A |  | ✅ | 🟢 |
| 20 | `CCLASS_IS` | 6 | 0 | A |  | ✅ | 🟢 |
| 21 | `BC_IS` | 17 | 2 | N |  | ✅ | 🟢 |
| 22 | `ALIQ_IS` | 7 | 4 | N |  | ✅ | 🟢 |
| 23 | `ALIQ_ESP_UNID_MED_APR_IS` | 7 | 4 | N |  | ✅ | ⚪ |
| 24 | `VLR_IS` | 17 | 2 | N |  | ✅ | 🟢 |
| 25 | `UNID_MED_TRIBUT_IS` | 6 | 0 | A |  | ✅ | ⚪ |
| 26 | `QTD_TRIB_IS` | 15 | 4 | N |  | ✅ | ⚪ |
| 27 | `CST_IBS_CBS` | 3 | 0 | A |  | ✅ | 🟢 |
| 28 | `CCLASS_IBS_CBS` | 6 | 0 | A |  | ✅ | 🟢 |
| 29 | `BC_IBS_CBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 30 | `VLR_MON_DOCREF_N_INC_IBS_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 31 | `ALIQ_IBS_UF` | 7 | 4 | N |  | ✅ | 🟢 |
| 32 | `VLR_IBS_UF` | 17 | 2 | N |  | ✅ | 🟢 |
| 33 | `PERC_DIF_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 34 | `VLR_DIF_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 35 | `VLR_TRIB_DEV_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 36 | `PERC_RED_ALIQ_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 37 | `ALIQ_EFET_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 38 | `ALIQ_CBS` | 7 | 4 | N |  | ✅ | 🟢 |
| 39 | `VLR_CBS` | 17 | 2 | N |  | ✅ | 🟢 |
| 40 | `PERC_DIF_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 41 | `VLR_DIF_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 42 | `VLR_BRUTO_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 43 | `VLR_TRIB_DEV_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 44 | `PERC_RED_ALIQ_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 45 | `ALIQ_EFET_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 46 | `CST_TRIB_REG_IBS_CBS` | 3 | 0 | A |  | ✅ | ⚪ |
| 47 | `CCLASS_TRIB_REG_IBS_CBS` | 6 | 0 | A |  | ✅ | ⚪ |
| 48 | `ALIQ_TRIB_REG_IBS_UF` | 7 | 4 | N |  | ✅ | ⚪ |
| 49 | `VLR_TRIB_REG_TRIB_IBS_UF` | 17 | 2 | N |  | ✅ | ⚪ |
| 50 | `ALIQ_TRIB_REG_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 51 | `VLR_TRIB_REG_TRIB_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 52 | `CCLASS_CRED_PRES_IBS` | 3 | 0 | A |  | ✅ | ⚪ |
| 53 | `PERC_CRED_PRES_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 54 | `ALIQ_CRED_PRES_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 55 | `VLR_CRED_PRES_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 56 | `VLR_CRED_PRES_C_SUS_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 57 | `CCLASS_CRED_PRES_CBS` | 3 | 0 | A |  | ✅ | ⚪ |
| 58 | `PERC_CRED_PRES_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 59 | `ALIQ_CRED_PRES_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 60 | `VLR_CRED_PRES_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 61 | `VLR_CRED_PRES_C_SUS_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 62 | `QTD_TRIB_MONO_IBS_CBS` | 15 | 4 | N |  | ✅ | ⚪ |
| 63 | `ALIQ_AD_REM_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 64 | `ALIQ_AD_REM_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 65 | `VLR_MONO_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 66 | `VLR_MONO_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 67 | `QTD_TRIB_RET_MONO_IBS_CBS` | 15 | 4 | N |  | ✅ | ⚪ |
| 68 | `ALIQ_AD_REM_RET_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 69 | `VLR_MONO_RET_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 70 | `ALIQ_AD_REM_RET_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 71 | `VLR_MONO_RET_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 72 | `QTD_TRIB_RET_ANT_IBS_CBS` | 15 | 4 | N |  | ✅ | ⚪ |
| 73 | `ALIQ_AD_REM_RET_ANT_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 74 | `VLR_RET_ANT_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 75 | `ALIQ_AD_REM_RET_ANT_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 76 | `VLR_RET_ANT_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 77 | `PERC_DIF_MONO_IBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 78 | `VLR_MONO_DIF_IBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 79 | `PERC_DIF_MONO_CBS` | 7 | 4 | N |  | ✅ | ⚪ |
| 80 | `VLR_MONO_DIF_CBS` | 17 | 2 | N |  | ✅ | ⚪ |
| 81 | `ALIQ_IBS_UF_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 82 | `VLR_IBS_UF_COMPRA_GOVERN` | 17 | 2 | N |  | ✅ | ⚪ |
| 83 | `ALIQ_IBS_MUN_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 84 | `VLR_IBS_MUN_COMPRA_GOVERN` | 17 | 2 | N |  | ✅ | ⚪ |
| 85 | `ALIQ_CBS_COMPRA_GOVERN` | 7 | 4 | N |  | ✅ | ⚪ |
| 86 | `VLR_CBS_COMPRA_GOVERN` | 17 | 2 | N |  | ✅ | ⚪ |
| 87 | `VLR_TOT_ITEM` | 17 | 2 | N |  | ✅ | 🟢 |
| 88 | `NUM_ITEM_DOC_REFER` | 3 | 0 | N |  | ✅ | 🟢 |
