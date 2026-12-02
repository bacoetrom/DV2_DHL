---
goal: Triagem fiscal da pasta __Pablo Regis (SFT/SF3) e aplicação do conceito do ERBFIS01 na leitura dos tributos da Reforma (F2D/F2B/CJ3)
version: 1.0
date_created: 2026-11-30
last_updated: 2026-11-30
owner: DHL - Equipe Protheus / Fiscal (DV2)
status: 'Corrigido em __Pablo Regis — ACH-01 aguarda confirmação em dado'
tags: [achados, analise, fiscal, reforma-tributaria, ibs-cbs, cfgtrib, sft, sf3, f2d, f2b, mastersaf-dw]
planos_relacionados:
  - plan/plano-safx3007-3008-rtc-1.md
  - plan/impacto-fontes-mastersaf-dw-safx07-1.md
  - plan/upgrade-mastersaf-dw-safx07-ibs-cbs-1.md
referencia_conceitual: Relatorio Fiscal/ERBFIS01.prw
---

# Achados — pasta `__Pablo Regis` (SFT/SF3) frente ao conceito do ERBFIS01

![Status: Corrigido](https://img.shields.io/badge/status-Corrigido-brightgreen)

> **Correções aplicadas em `__Pablo Regis` em 30/11/2026** (ACH-01 a ACH-04, ACH-06, ACH-07).
> O **ACH-05** foi **encerrado sem trabalho** pela decisão do CON-001 (30/11/2026). A árvore `PROTHEUS/` **não** recebeu as
> alterações, por decisão de escopo — ver §2.
>
> O patch do ACH-01 não espera a query de diagnóstico: ele é correto sob qualquer um dos três
> resultados possíveis. A query continua recomendada, para **confirmar** qual convenção a base
> usa e quantas regras existem por tributo.

## 1. Escopo e método

Pergunta de origem: *quais fontes da pasta `__Pablo Regis` tratam de imposto — principalmente
pela SFT e pela SF3 — e o que muda neles quando se aplica o conceito do relatório
`ERBFIS01.prw`?*

Método: inventário dos 63 arquivos da pasta; `grep` por SFT/SF3/F2D/F2B/CJ3 em todos eles;
comparação byte-a-byte de cada arquivo contra o seu par em `PROTHEUS/`; leitura integral do
`ERBFIS01.prw` (677 linhas) e do `DHLSafxRtc.prw`; validação de dicionário de `F2B` e `F2D`
na documentação TOTVS (a pasta não traz dump de SX2/SX3).

## 2. O que a pasta é

`__Pablo Regis` é uma **cópia de compilação**, não uma linha de desenvolvimento própria.
Dos 63 arquivos, **62 são byte-a-byte idênticos** ao par em `PROTHEUS/`; apenas um diverge.

| Verificação | Resultado |
|---|---|
| Arquivos na pasta | 63 (`.prw` 60 · `.ch` 2 · `.tlpp` 1) |
| Idênticos ao par em `PROTHEUS/` | 62 |
| Divergentes | 1 — `Mastersaf_NFe/ProcMsaNFe.prw` (ver **ACH-04**) |
| Commits que tocaram a pasta | `32a3023` (criação, "pasta de Pablo para compilação") · `78bbf50` (`ProcMSANFe_20261130`) |

**⚠️ Divergência em aberto.** Por decisão de escopo, as correções foram aplicadas **somente
em `__Pablo Regis`**. As duas árvores passaram a divergir nos arquivos abaixo, e o par em
`PROTHEUS/` precisa receber o mesmo conteúdo antes que alguém compile a partir dele:

| Arquivo | `__Pablo Regis` | `PROTHEUS/` |
|---|---|---|
| `Include/safxrtc.ch` | corrigido (siglas) | **ainda com `TR0002`/`TR0003`/`TR0001`** |
| `Mastersaf_DW/DHLSafxRtc.prw` | corrigido (resolve via `F2B`) | **ainda compara código de regra** |
| `SAFX3007/DHLSafx3007.prw` · `SAFX3007MSDW.prw` | `totvs.ch` | `protheus.ch` |
| `SAFX3008/DHLSafx3008.prw` · `SAFX3008MSDW.prw` | `totvs.ch` | `protheus.ch` |
| `Mastersaf_NFe/ProcMsaNFe.prw` | idêntico ao de produção | — (era a fonte de verdade) |

## 3. Triagem fiscal — quais fontes tratam imposto

| Grupo | Fontes | Tabelas fiscais que lê | Lê F2D (IBS/CBS)? |
|---|---|---|---|
| **SAFX3007 / SAFX3008** (Reforma) | 4 (2 pares duplicados — ver **ACH-06**) | `SFT` + `F2D` + `CJ3` via `DHLSafxRtc` | **Sim** — e é o único grupo que lê |
| **SAFX07 / SAFX08** (cabeçalho e itens legados) | 26 | `SF3`, `SFT`, `SF4`, `SD1`, `SD2`, `SB1` | **Não** |
| **SAFX112** (observações) | 11 | `SF3` | Não — layout sem campo de valor |
| **SAFX116** (docs. referenciados) | 12 | `SF3` | Não — layout sem campo de valor |
| **SAFX2013 / SAFX52** | 3 | `SF3` | Não |
| **Mastersaf_NFe** | 5 | `SF3`, `SFT` + XML | Parcial — `ProcMsaNFe.prw` trata tags IBS/CBS do XML |
| **Includes** | 2 | — | `safx3007.ch` / `safx3008.ch` definem os campos de IBS/CBS/IS |

Evidência dura do "Não": **zero** ocorrências de `IDTRIB` em toda a família
SAFX07/08/112/116 da pasta.

```
grep -rn "IDTRIB" "__Pablo Regis/Mastersaf_DW/" | grep -v SAFX300  →  nenhum resultado
```

Sem `FT_IDTRIB` / `D1_IDTRIB` / `D2_IDTRIB` não existe chave para alcançar a `F2D`. Isso
confirma a causa raiz já registrada em
[impacto-fontes-mastersaf-dw-safx07-1.md:77](impacto-fontes-mastersaf-dw-safx07-1.md#L77).

## 4. O conceito do ERBFIS01 — o que exatamente se importa

O `ERBFIS01.prw` (Conciliação Livro Fiscal) parte da **SFT** e pendura nela os tributos da
Reforma por subconsulta correlacionada. O mecanismo, em quatro ligações
([ERBFIS01.prw:69-77](ERBFIS01.prw#L69-L77)):

| Ligação | Expressão | Papel |
|---|---|---|
| Item fiscal → tributo calculado | `F2D_IDREL = SFT.FT_IDTRIB` | granularidade do item |
| Sentido do movimento | `F2D_TABELA = 'SD1'` (entrada) / `'SD2'` (saída) | separa entrada de saída |
| Exclusão lógica do Configurador | `F2D_DTEXCL = ' '` | despreza tributo estornado |
| **Identificação do tributo** | `F2D_TRIB = F2B_REGRA` **e** `F2B_TRIB = 'IBSEST'` \| `'CBSFED'` \| `'IBSMUN'` | **é este o conceito a importar** |
| CST / classificação | `CJ3_IDF2D = F2D_ID` | CST de IBS e de CBS |

O ponto que interessa é o quarto: o ERBFIS01 **não** grava código de tributo no fonte. Ele
pede a **sigla** (`IBSEST`, `CBSFED`, `IBSMUN`) e deixa a `F2B` dizer quais regras de cálculo
pertencem àquela sigla. É justamente o que o `DHLSafxRtc` **não** faz.

A documentação TOTVS confirma por que isso importa: em `F2B`, *"um tributo pode ter várias
regras de cálculo, mas uma regra de cálculo só pode ter um tributo"*. A relação é **1:N** —
portanto nenhum código único de regra representa um tributo.

## 5. Achados

### ACH-01 — ✅ **CORRIGIDO** (conceito do ERBFIS01 aplicado) · duas convenções mutuamente exclusivas para ler a F2D

O projeto tem **duas** formas incompatíveis de identificar o tributo na `F2D`, e as duas
usam o mesmo campo `F2D_TRIB`:

| Convenção | Onde | Expressão | Pressupõe que `F2D_TRIB` contém |
|---|---|---|---|
| **A — código fixo** | `DHLSafxRtc.prw:139-154` (consumido pela pasta) e `DHLIdManager.prw:282,290,298` | `F2D_TRIB = 'TR0002'` / `'TR0003'` / `'TR0001'`, de `ZZ_TRIBSUF` / `ZZ_TRIBSMU` / `ZZ_TRIBCBS` ([safxrtc.ch:43-48](../PROTHEUS/Includes/safxrtc.ch#L43-L48)) | um **código de regra** |
| **B — via F2B** | `ERBFIS01.prw` (área fiscal) | `F2D_TRIB = F2B_REGRA AND F2B_TRIB = 'IBSEST'` | um **código de regra** |
| **C — dicionário** | documentação TOTVS | `F2D_TRIB` = **"Sigla do Tributo"**, `C(6)` | a **sigla** (`IBSEST`…) |

O dicionário diz **sigla**. Duas fontes independentes trazem a mesma descrição para
`F2D_TRIB`, e a `F2D` **não tem** campo de regra (`F2D_REGRA` não existe; `F2D_RFIN` é
"Regra Fin."). As siglas padrão da Reforma são `IBSEST` (Id. 000060), `IBSMUN` (000061) e
`CBSFED` (000062) — todas de 6 caracteres, exatamente o tamanho de `F2D_TRIB`.

Se o dicionário estiver certo:

- **a convenção A devolve zero em todas as linhas** — compara sigla com `'TR0002'`. Os campos
  de IBS, CBS e IS do arquivo SAFX3007/3008 sairiam **zerados, sem erro e sem log**;
- **a convenção B também não casa** — a não ser que, na base da DHL, as regras da `F2B`
  tenham sido cadastradas com a própria sigla no `F2B_REGRA`, caso em que o join funciona por
  coincidência de codificação.

**Nenhuma das duas pode ser assumida.** Isto é exatamente o "validar contra dado, não contra
fonte" já exigido em [plano-safx3007-3008-rtc-1.md:205](plano-safx3007-3008-rtc-1.md#L205).

**Atenuante de severidade:** a geração da 3007/3008 está desligada por
`ZZ_SFX3007` (default `.F.`, [SAFX3007MSDW.prw:80](../__Pablo%20Regis/Mastersaf_DW/SAFX3007/SAFX3007MSDW.prw#L80)),
então o defeito é **latente** nessa interface. No `DHLIdManager.prw`, que está ativo, **não
é latente**.

#### Query de diagnóstico — resolve o ACH-01

Ajustar o sufixo da empresa (`010`) e rodar no banco de produção. Três contagens; a que
devolver linha define a convenção correta.

```sql
-- 1) O que a F2D realmente grava em F2D_TRIB?
SELECT F2D_TRIB, COUNT(*) QTD
  FROM F2D010
 WHERE D_E_L_E_T_ = ' ' AND F2D_DTEXCL = ' '
 GROUP BY F2D_TRIB
 ORDER BY 1;

-- 2) Como as regras de IBS/CBS estao cadastradas na F2B?
SELECT F2B_FILIAL, F2B_REGRA, F2B_TRIB, F2B_ALTERA, F2B_STATUS,
       F2B_VIGINI, F2B_VIGFIM, F2B_DESC
  FROM F2B010
 WHERE D_E_L_E_T_ = ' '
   AND F2B_TRIB IN ('IBSEST','IBSMUN','CBSFED')
 ORDER BY F2B_TRIB, F2B_REGRA;

-- 3) Qual convencao devolve linha?
SELECT 'A - codigo fixo' CONVENCAO, COUNT(*) QTD
  FROM F2D010
 WHERE D_E_L_E_T_ = ' ' AND F2D_TRIB IN ('TR0001','TR0002','TR0003')
UNION ALL
SELECT 'B - via F2B', COUNT(*)
  FROM F2D010 F2D
 INNER JOIN F2B010 F2B
    ON F2D.F2D_TRIB = F2B.F2B_REGRA
   AND F2B.F2B_TRIB IN ('IBSEST','IBSMUN','CBSFED')
   AND F2B.D_E_L_E_T_ = ' '
 WHERE F2D.D_E_L_E_T_ = ' '
UNION ALL
SELECT 'C - sigla direta', COUNT(*)
  FROM F2D010
 WHERE D_E_L_E_T_ = ' ' AND F2D_TRIB IN ('IBSEST','IBSMUN','CBSFED');
```

A query **2** responde de quebra a pergunta que o ERBFIS01 não resolve: **quantas regras
existem por tributo**. Se vier mais de uma linha por `F2B_TRIB`, a convenção A perde valor
mesmo no melhor cenário — ela enxerga uma única regra por tributo.

### ACH-02 — ✅ **CORRIGIDO** · a pasta não compilava: faltavam `safxrtc.ch` e `DHLSafxRtc.prw`

Os quatro fontes 3007/3008 declaram `#include 'safxrtc.ch'` e instanciam
`DHLSafxRtc():newDHLSafxRtc()` ([SAFX3007MSDW.prw:112](../__Pablo%20Regis/Mastersaf_DW/SAFX3007/SAFX3007MSDW.prw#L112)).
Os três arquivos nasceram no **mesmo commit** `584aa0d`:

| Arquivo novo (commit `584aa0d`) | Está em `__Pablo Regis`? |
|---|---|
| `PROTHEUS/Includes/safx3007.ch` | ✅ `Include/safx3007.ch` |
| `PROTHEUS/Includes/safx3008.ch` | ✅ `Include/safx3008.ch` |
| `PROTHEUS/Includes/safxrtc.ch` | ❌ **ausente** |
| `PROTHEUS/Producao/Mastersaf_DW/DHLSafxRtc.prw` | ❌ **ausente** |

Se os dois primeiros precisaram ser embarcados na pasta por serem novos, os dois últimos
também precisam. Sem `safxrtc.ch` a compilação para no include; sem `DHLSafxRtc.prw` no RPO,
a execução cai em `Class DHLSafxRtc not found`.

Agrava: o include path configurado aponta para fora deste workspace e **não existe nesta
máquina** — `.vscode/settings.json` → `totvsLanguageServer.editor.linter.includes` =
`D:\TDS\Workspace_Protheus_Prd\PROTHEUS\Includes`. Os outros 14 includes referenciados pela
pasta (`dhl.ch`, `safx.ch`, `safx07.ch`, `safx08.ch`, `safx112.ch`, `safx116.ch`,
`safx2013.ch`, `safx52.ch` e os de produto) dependem desse caminho.

### ACH-03 — ✅ **CORRIGIDO** · `SAFX3008/` continha os fontes do 3007

```
__Pablo Regis/Mastersaf_DW/SAFX3008/DHLSafx3007.prw      ← deveria ser DHLSafx3008.prw
__Pablo Regis/Mastersaf_DW/SAFX3008/SAFX3007MSDW.prw     ← deveria ser SAFX3008MSDW.prw
```

Ambos são **idênticos** aos de `SAFX3007/`. Os fontes corretos existem em
`PROTHEUS/Producao/Mastersaf_DW/SAFX3008/` (`DHLSafx3008.prw`, `SAFX3008MSDW.prw`) e **não
foram trazidos**. Compilando a pasta, a **SAFX3008 (itens do documento) não entra no RPO** —
e o `SAFX3007MSDW` chama `U_SAFX3008MSDW()` para gravar cada item
([SAFX3007MSDW.prw:203](../__Pablo%20Regis/Mastersaf_DW/SAFX3007/SAFX3007MSDW.prw#L203)).

### ACH-04 — ✅ **CORRIGIDO** · `ProcMsaNFe.prw` da pasta estava defasado

Único arquivo divergente. O par em `PROTHEUS/Producao/Mastersaf_NFe/ProcMsaNFe.prw` é **mais
novo**: tem o bloco `gCred` (Crédito Presumido, tag 105g da NT 2019.001, datado de
30/11/2026) que **não está** na cópia da pasta — 96 linhas de diferença, incluindo a
`static function DoGCred()` inteira e o `private lGCred`.

Compilar a pasta hoje **regride** o `ProcMsaNFe` em produção, desfazendo o trabalho do
commit `78bbf50`/`147b1dd`.

### ACH-05 — ⚪ **ENCERRADO SEM TRABALHO** pela decisão do CON-001 · família SAFX07/08 sem IBS/CBS

Os **48** fontes de SAFX07/08/112/116 da pasta não têm caminho para a `F2D` (§3) — e, pela
decisão abaixo, **não terão**. O achado deixa de ser trabalho e passa a ser uma característica
conhecida da interface legada até o seu desligamento.

> ✅ **CON-001 DECIDIDO em 30/11/2026: a SAFX3007/3008 substitui o Mastersaf DW legado.** Corresponde a ALT-003/ALT-004 do plano de upgrade.
>
> Consequência: **nenhum dos 48 fontes será alterado.** Os leiautes `safx07.ch` e
> `safx08.ch` permanecem congelados em 285 e 259 posições, sem IBS/CBS, e a interface
> legada segue gerando o que gera hoje até o desligamento. Todo o IBS/CBS passa a sair
> **exclusivamente** pela SAFX3007/3008.

O inventário completo dos 48, com o papel de cada um, está no **Anexo A** — mantido como
registro da base da decisão e como insumo do plano de desligamento.

**O dado que sustentou a decisão** está no Anexo A §A.3: o leiaute legado **não tem espaço
físico** para IBS/CBS. A SAFX3007 precisou de **28** campos novos no cabeçalho e a SAFX3008
de **32** no item; `safx07.ch` e `safx08.ch` têm **8** posições `DSC_RESERVADO` cada. Ou seja,
estender o legado obriga a subir `SAFX07_POSICOES` de 285 para ~313 e `SAFX08_POSICOES` de 259
para ~291 — **o que exige que o importador da Thomson Reuters aceite uma nova versão de
leiaute.** Não é decisão de desenvolvimento.

### ACH-06 — ✅ **CORRIGIDO** (junto com o ACH-03) · `SAFX3007/` e `SAFX3008/` duplicavam o mesmo par

Consequência do ACH-03: o mesmo `SAFX3007MSDW.prw` aparece duas vezes na pasta. Dois objetos
de mesmo nome no mesmo pacote de compilação — o segundo sobrescreve o primeiro no RPO.
Inofensivo em si, mas mascara o ACH-03 na revisão visual.

### ACH-07 — ✅ **CORRIGIDO** · `#include 'protheus.ch'` nos quatro fontes 3007/3008

`DHLSafx3007.prw:1`, `SAFX3007MSDW.prw:1`, `DHLSafx3008.prw:1` e `SAFX3008MSDW.prw:1` usam o
include obsoleto. O `DHLSafxRtc.prw:1` já usa `totvs.ch` corretamente. Contraria a regra de
includes do `CLAUDE.md`. Troca trivial, sem efeito funcional.

## 6. O que **não** copiar do ERBFIS01

O conceito de identificação do tributo é bom; a implementação ao redor dele não deve ser
replicada numa interface de arquivo fiscal.

| Item no ERBFIS01 | Linha | Por que não replicar |
|---|---|---|
| `F2B010` escrito literalmente | [253](ERBFIS01.prw#L253) | Quebra em outra empresa. As outras 23 ocorrências usam `RetSqlName('F2B')` — esta é uma inconsistência dentro do próprio fonte |
| `memowrit("C:\TEMP\ERBFIS01.TXT", cQryDad)` | [409](ERBFIS01.prw#L409) | Debug esquecido; escrita em disco local é proibida em Cloud/SmartERP |
| `MV_PAR` concatenado direto na SQL | [222-223](ERBFIS01.prw#L222-L223) | SQL Injection (CA2050). Sem `ChangeQuery()` nem `FWExecStatement` |
| `D_E_L_E_T_ <> '*'` | todas | O padrão do projeto e do `CLAUDE.md` é `= ' '`, que usa índice |
| Subconsulta escalar de `F2D_VALOR` sem agregação | [69-77](ERBFIS01.prw#L69-L77) | Com mais de uma linha de `F2D` para o mesmo item, o banco aborta. O `DHLSafxRtc` já resolve isso com agregação em dois níveis — **essa disciplina deve ser mantida** |
| `F2B_ALTERA = '2'` | todas | `1=Foi Alterado / 2=Não foi Alterado`. O filtro **descarta toda regra que a área fiscal editou**. Não replicar sem confirmar a intenção |
| `F2B_FILIAL = FT_FILIAL` | todas | Compara a filial da `F2B` com a da `SFT`. Se a `F2B` estiver compartilhada, `F2B_FILIAL` vem em branco e o `INNER JOIN` **não devolve nada** — todas as colunas de IBS/CBS sairiam nulas. Usar `xFilial('F2B')`, como o resto do projeto faz |
| Sem filtro de vigência nem de status da regra | todas | A `F2B` tem `F2B_VIGINI` / `F2B_VIGFIM` e `F2B_STATUS` (`1`=em teste, `2`=aprovada). Sem eles, regra de teste ou já vencida entra no arquivo fiscal |

## 7. Patch aplicado — `DHLSafxRtc`, resolução do tributo pela sigla

✅ **Aplicado em `__Pablo Regis` em 30/11/2026.** Não espera o ACH-01: foi desenhado para
ficar **correto sob qualquer uma das três respostas**. O `COALESCE` resolve a sigla pela `F2B`
quando `F2D_TRIB` guarda regra, e cai no próprio `F2D_TRIB` quando ele já guarda a sigla.

### 7.1 `Include/safxrtc.ch` — siglas no lugar dos códigos de regra

Defaults trocados de `TR0002` / `TR0003` / `TR0001` (códigos de **regra**) para
`IBSEST` / `IBSMUN` / `CBSFED` (**siglas**). Os parâmetros `ZZ_TRIBSUF` / `ZZ_TRIBSMU` /
`ZZ_TRIBCBS` continuam valendo como override.

Literais, não `#define` aninhado: não há precedente de define encadeado nos includes do
projeto e não houve como compilar para confirmar o comportamento do preprocessador do RDMake.

### 7.2 `Mastersaf_DW/DHLSafxRtc.prw` — sigla resolvida no nível interno

Substitui a linha `F2D.F2D_TRIB TRIB,` por uma sigla resolvida via `F2B`. Subconsulta escalar
com `MAX`, no mesmo estilo que o método já usa para o CST da `CJ3` — **não** `LEFT JOIN`, para
não multiplicar a linha da `F2D` e dobrar base e valor.

```advpl
cQry += "                 COALESCE( (SELECT MAX(F2BR.F2B_TRIB) "
cQry += "                              FROM "+RetSqlName("F2B")+" F2BR "
cQry += "                             WHERE F2BR.F2B_FILIAL = '"+cFilF2B+"' "
cQry += "                               AND F2BR.F2B_REGRA  = F2D.F2D_TRIB "
cQry += "                               AND F2BR.D_E_L_E_T_ = ' ') "
cQry += "                         , F2D.F2D_TRIB ) TRIB, "
```

O nível externo **não muda de forma**: continua `CASE WHEN RTCX.TRIB = '<x>'`, só que
`::cTribUF` passa a valer `"IBSEST"` em vez de `"TR0002"`. As colunas `RTC_COL_*`, a
assinatura de `qryTribItens()` e todo o consumo em `DHLSafx3007.prw:280-302` ficam intactos.

**Sem filtro de vigência, de `F2B_STATUS` nem de `F2B_ALTERA` — de propósito.** Aqui a `F2B`
apenas **traduz** regra em sigla; não **seleciona** regra. A tradução é invariante entre
vigências, porque uma regra pertence a um único tributo — então `MAX(F2B_TRIB)` é inequívoco
mesmo com N registros de vigência da mesma regra. Acrescentar esses filtros não melhoraria a
tradução e criaria o risco de **não achar a sigla**, que é justamente a falha silenciosa que
o patch existe para eliminar. Se algum dia for preciso *selecionar* regra — e não traduzir —
os filtros voltam, e aí com data de referência igual à data de escrituração do documento.

### 7.3 `logConfig()` — a sigla passa a aparecer no log

Mitigação do risco residual: o log de abertura agora imprime
`Siglas de tributo (F2D_TRIB via F2B_REGRA): IBS-UF=... IBS-MUN=... CBS=...`, para que a
conferência compare direto com `F2B_TRIB` quando um campo de IBS/CBS sair zerado.

### 7.4 Pendência que o patch não cobre

`ZZ_TRIBSEL` (Imposto Seletivo) continua sem sigla confirmada. O comportamento atual já é o
correto — parâmetro vazio ⇒ campos de IS zerados, nunca estimados
([DHLSafxRtc.prw:74-76](../PROTHEUS/Producao/Mastersaf_DW/DHLSafxRtc.prw#L74-L76)) — e deve
ser mantido até a área fiscal informar a sigla.

## 8. Colateral fora da pasta — mesma causa raiz

| Fonte | Situação |
|---|---|
| `PROTHEUS/Producao/Controle_de_ID_Good-Bad/DHLIdManager.prw:261-263,282,290,298` | Mesma convenção A, **em produção**. Se o ACH-01 confirmar a sigla, está devolvendo `0` para IBS/CBS hoje. Agrava: os três `OUTER APPLY` selecionam `F2D_VALOR` **sem agregação** — com mais de uma linha de `F2D` por item, o `APPLY` devolve N linhas e **duplica o item** no cursor, em vez de somar |
| `PROTHEUS/Producao/Mastersaf_DW/DHLSafx.prw` | Classe base das 7 variantes legadas. ⚪ **Sem alteração** — o `getRtcTaxes()` que entraria aqui foi dispensado pela decisão do CON-001. Continua sendo a classe-mãe de `DHLSafx3007` e `DHLSafx3008`, então segue no caminho crítico da 3007/3008, mas sem lógica de Reforma própria |

## 9. Ordem de execução proposta

| # | Ação | Estado | Depende de | Dono |
|---|---|---|---|---|
| 1 | Trazer `safxrtc.ch` e `DHLSafxRtc.prw` para a pasta (ACH-02) | ✅ feito | — | Desenvolvimento |
| 2 | Corrigir `SAFX3008/` com os fontes certos (ACH-03, ACH-06) | ✅ feito | — | Desenvolvimento |
| 3 | Ressincronizar `ProcMsaNFe.prw` a partir de `PROTHEUS/` (ACH-04) | ✅ feito | — | Desenvolvimento |
| 4 | Aplicar o patch da §7 em `DHLSafxRtc` + `safxrtc.ch` (ACH-01) | ✅ feito | — | Desenvolvimento |
| 5 | Trocar `protheus.ch` por `totvs.ch` nos 4 fontes 3007/3008 (ACH-07) | ✅ feito | — | Desenvolvimento |
| 6 | **Compilar a pasta** e validar que os 6 fontes sobem sem erro | ⏳ pendente | 1-5 | Desenvolvimento |
| 7 | **Replicar tudo para `PROTHEUS/`** — ver a divergência da §2 | ⏳ pendente | 6 | Desenvolvimento |
| 8 | Rodar a query de diagnóstico da §5/ACH-01 e conferir o log de `logConfig` | ⏳ pendente | — | DBA / Fiscal |
| 9 | Confirmar com a área fiscal: nº de regras por tributo e sigla do Imposto Seletivo | ⏳ pendente | 8 | Fiscal |
| 10 | Corrigir `DHLIdManager.prw` (§8) — mesma causa raiz, **em produção** | ⏳ pendente | 8 | Desenvolvimento |
| 11 | ~~SAFX07/08 legado (ACH-05)~~ | ⚪ **encerrado** — CON-001 decidido: 0 fontes | — | — |
| 12 | **Plano de desligamento do DW legado** — cutover, e se as duas interfaces convivem na transição (risco RSC-06, contagem dupla) | ⏳ pendente | CON-001 ✅ | Fiscal + Desenvolvimento |

**Próximo passo imediato: item 6.** Não foi possível compilar aqui — o include path
configurado (`D:\TDS\Workspace_Protheus_Prd\PROTHEUS\Includes`) não existe nesta máquina.

## 10. Fontes consultadas

Dicionário de `F2B` e `F2D` validado fora do codebase, por ausência de dump de SX2/SX3 na
pasta:

- [CFGTRIB - Configurador de Tributos — TDN](https://tdn.totvs.com/display/public/PROT/CFGTRIB+-+Configurador+de+Tributos)
- [F2B - Regra Tributária — Tabelas TOTVS Protheus](https://tabelas-protheus.projetive.com.br/F2B)
- [Tabela F2D - Tributos Genéricos Calculados](https://terminaldeinformacao.com/wp-content/tabelas/f2d.php)
- [Tabela F2D - Estrutura completa no Protheus](https://fbsconsultoria.com.br/tabelas-totvs-protheus/tabela/F2D)
- [FISA170 - Quais tabelas fazem parte do Configurador de Tributos?](https://centraldeatendimento.totvs.com/hc/pt-br/articles/35314721022103-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-FIS-FISA170-Quais-tabelas-fazem-parte-do-Configurador-de-Tributos)

---

## Anexo A — Inventário dos 48 fontes do ACH-05

Material de decisão do **CON-001**. Levantado em 30/11/2026 sobre `__Pablo Regis`, por
varredura de todos os `.prw` e `grep` das tabelas fiscais em cada um.

> **Correção de contagem:** versões anteriores deste documento diziam "50 fontes". São **48**.
> Os outros 4 da pasta (`SAFX2013` ×2, `DHLSafx52Mul`, `ProcMsaDW`) não entram no ACH-05:
> leem `SB1` (cadastro de produto) ou só despacham, e não carregam valor de tributo.

### A.1 Resumo — só 26 dos 48 carregam valor de tributo

| Interface | Fontes | Linhas | Campos de valor no leiaute | Precisa mudar p/ IBS-CBS? |
|---|---|---|---|---|
| **SAFX07** — cabeçalho | 14 | 8.919 | 102 (`safx07.ch`, 285 posições) | **Sim** |
| **SAFX08** — itens | 12 | 6.902 | 125 (`safx08.ch`, 259 posições) | **Sim** |
| SAFX112 — observações | 11 | 1.836 | **0** (`safx112.ch`, 15 posições) | Só se a Reforma exigir novo código de observação |
| SAFX116 — docs. referenciados | 11 | 2.416 | **0** (`safx116.ch`, 21 posições) | Só se houver novo modelo de documento |
| **Total** | **48** | **20.073** | — | **26 obrigatórios** |

Dos 26 obrigatórios, metade é **classe** (faz o mapeamento campo a campo, via `addLine()`) e
metade é **driver** (monta a query e orquestra — é onde `FT_IDTRIB` tem de entrar):
SAFX07 = 7 classes + 7 drivers · SAFX08 = 6 classes + 6 drivers.

### A.2 Lista completa

Legenda de padrão de acesso: **B** = alias direto (`sf3abre()` + `SFTabre()`) · **A** =
objeto/array (`getSql()`).

#### SAFX07 — cabeçalho (14 fontes · 8.919 linhas) — todos **ALTO**

| Unidade | Fonte | Linhas | Papel | Padrão | Tabelas |
|---|---|---|---|---|---|
| Default/PKG/SPL/REV | `Mastersaf_DW/SAFX07MSDW.prw` | 950 | driver | B | SF3 SFT SD1 SD2 SF4 SB1 |
| Default/PKG/SPL | `Mastersaf_DW/DHLSafx07.prw` | 524 | classe | B | SF3 SFT SD1 SD2 SF4 |
| AGE/REP | `SAFX07/AGE/SAFX07AGE.prw` | 888 | driver | B | SF3 SFT SD1 SD2 SF4 SB1 |
| AGE/REP | `SAFX07/AGE/DHLSafx07Age.prw` | 553 | classe | B | SF3 SFT SD1 SD2 SF4 |
| AGL | `SAFX07/AGL/SAFX07AGL.prw` | 886 | driver | B | SF3 SFT SD1 SD2 SF4 SB1 |
| AGL | `SAFX07/AGL/DHLSafx07Agl.prw` | 583 | classe `DHLAGL07` | B | SF3 SFT SD1 SD2 SF4 |
| AG2 | `SAFX07/AG2/07AG2SAFX.prw` | 979 | driver | B | SF3 SFT SD1 SD2 SF4 SB1 |
| AG2 | `SAFX07/AG2/DHLSafx07Ag2.prw` | 690 | classe | B | SF3 SD1 SD2 SF4 |
| DIS | `SAFX07/DIS/SAFX07DIS.prw` | 168 | driver | **A** | SF3 |
| DIS | `SAFX07/DIS/DHLSafx07Dis.prw` | 781 | classe | **A** | SF3 SFT SD1 SD2 SF4 |
| MUL | `SAFX07/MUL/07SAFXMUL.prw` | 167 | driver | **A** | SF3 |
| MUL | `SAFX07/MUL/DHLSafx07Mul.prw` | 490 | classe | **A** | SF3 SFT SD1 SD2 SF4 |
| DI2 | `SAFX07/DI2/Di2SAFX07MSDW.prw` | 736 | driver | B | SF3 |
| DI2 | `SAFX07/DI2/Di2DHLSafx07.prw` | 524 | classe | B | SF3 SFT SD1 SD2 SF4 |

#### SAFX08 — itens (12 fontes · 6.902 linhas) — classes **ALTO**, drivers **MÉDIO**

| Unidade | Fonte | Linhas | Papel | Padrão | Tabelas |
|---|---|---|---|---|---|
| Default/PKG/SPL | `Mastersaf_DW/DHLSafx08.prw` | 952 | classe | B | SF3 SFT SD1 SD2 SF4 SB1 |
| Default/PKG/SPL | `Mastersaf_DW/SAFX08MSDW.prw` | 185 | driver | B | SF3 SFT |
| AGE/REP | `SAFX07/AGE/DHLSafx08Age.prw` | 917 | classe | B | SF3 SFT SD1 SD2 SF4 SB1 |
| AGE/REP | `SAFX07/AGE/SAFX08AGE.prw` | 251 | driver | B | SF3 SFT SD1 SD2 |
| AGL | `SAFX07/AGL/DHLSafx08Agl.prw` | 918 | classe `DHLAGL08` | B | SF3 SFT SD1 SD2 SF4 SB1 |
| AGL | `SAFX07/AGL/SAFX08AGL.prw` | 251 | driver | B | SF3 SFT SD1 SD2 |
| AG2 | `SAFX07/AG2/DHLSafx08Ag2.prw` | 985 | classe | B | SF3 SFT SD1 SD2 SF4 SB1 |
| AG2 | `SAFX07/AG2/08AG2SAFX.prw` | 225 | driver | B | SF3 SFT SD1 SD2 |
| DIS | `SAFX07/DIS/DHLSafx08Dis.prw` | 971 | classe | **A** | SF3 SFT SD1 SD2 SF4 SB1 |
| DIS | `SAFX07/DIS/SAFX08DIS.prw` | 174 | driver | **A** | SD1 |
| MUL | `SAFX07/MUL/DHLSafx08Mul.prw` | 924 | classe | **A** | SF3 SFT SD1 SD2 SF4 SB1 |
| MUL | `SAFX07/MUL/08SAFXMUL.prw` | 149 | driver | **A** | — |

> **DI2 não tem SAFX08 próprio** — reutiliza `U_SAFX08MSDW()` do Default.

#### SAFX112 — observações (11 fontes · 1.836 linhas) — **BAIXO**, nenhum campo de valor

| Unidade | Fonte | Linhas | Papel | Tabelas |
|---|---|---|---|---|
| Default | `Mastersaf_DW/DHLSafx112.prw` | 268 | classe | SF3 |
| AGE | `SAFX07/AGE/DHLSafx112Age.prw` | 263 | classe | SF3 |
| AGE | `SAFX07/AGE/SAFX112MSDW.prw` | 48 | driver | — |
| AGL | `SAFX07/AGL/AGL112.prw` | 40 | driver | — |
| AGL | `SAFX07/AGL/_AGL112.prw` | 256 | **N/A** — prefixo `_`, confirmar no RPO | SF3 |
| AG2 | `SAFX07/AG2/DHLSafx112Ag2.prw` | 260 | classe | SF3 |
| AG2 | `SAFX07/AG2/112AG2SAFX.prw` | 49 | driver | — |
| DIS | `SAFX07/DIS/DHLSafx112Dis.prw` | 320 | classe | SF3 SD2 |
| DIS | `SAFX07/DIS/SAFX112DIS.prw` | 48 | driver | — |
| MUL | `SAFX07/MUL/DHLSafx112Mul.prw` | 236 | classe | SF3 |
| MUL | `SAFX07/MUL/112SAFXMUL.prw` | 48 | driver | — |

> ⚠️ `AGE/SAFX112MSDW.prw` é **homônimo** do fonte Default de mesmo nome, em pasta distinta —
> risco de conflito de nome no RPO, independente do CON-001.

#### SAFX116 — documentos referenciados (11 fontes · 2.416 linhas) — **BAIXO**, nenhum campo de valor

| Unidade | Fonte | Linhas | Papel | Tabelas |
|---|---|---|---|---|
| Default | `Mastersaf_DW/DHLSafx116.prw` | 349 | classe | SF3 SD1 SD2 |
| AGE | `SAFX07/AGE/DHLSafx116Age.prw` | 352 | classe | SF3 SD1 SD2 |
| AGE | `SAFX07/AGE/SAFX116AGE.prw` | 70 | driver | — |
| AGL | `SAFX07/AGL/DHLSafx116Agl.prw` | 359 | classe `DHLAGL116` | SF3 SD1 SD2 |
| AGL | `SAFX07/AGL/SAFX116AGL.prw` | 70 | driver | — |
| AG2 | `SAFX07/AG2/DHLSafx116Ag2.prw` | 349 | classe | SF3 SD1 SD2 |
| AG2 | `SAFX07/AG2/116AG2SAFX.prw` | 68 | driver | — |
| DIS | `SAFX07/DIS/DHLSafx116Dis.prw` | 364 | classe | SF3 SD1 SD2 |
| DIS | `SAFX07/DIS/SAFX116DIS.prw` | 67 | driver | — |
| MUL | `SAFX07/MUL/DHLSafx116Mul.prw` | 301 | classe | SF3 SD1 SD2 |
| MUL | `SAFX07/MUL/116SAFXMUL.prw` | 67 | driver | — |

#### Fora do ACH-05 — os outros 4 fontes da pasta

| Fonte | Linhas | Por que não entra |
|---|---|---|
| `SAFX2013/DHLSafx2013.prw` | 196 | Cadastro de produto (`SB1`); sem valor de tributo |
| `SAFX2013/SAFX2013MSDW.prw` | 87 | Driver do acima |
| `SAFX07/MUL/DHLSafx52Mul.prw` | 525 | Duplicata da SAFX52 em pasta errada; lê só `SB1`. Confirmar no RPO |
| `Mastersaf_DW/ProcMsaDW.prw` | 378 | Dispatcher por unidade de negócio; não mapeia campo |

### A.3 O dado que decide o CON-001 — não há espaço no leiaute legado

| Leiaute | Posições hoje | Campos `DSC_RESERVADO` livres | Campos de IBS/CBS/IS necessários | Déficit |
|---|---|---|---|---|
| `safx07.ch` (cabeçalho) | 285 | **8** | **28** (igual à SAFX3007) | **−20** |
| `safx08.ch` (item) | 259 | **8** | **32** (igual à SAFX3008) | **−24** |

Os campos reservados **não cabem** IBS/CBS. Levar a Reforma para o leiaute legado obriga a
subir `SAFX07_POSICOES` 285 → ~313 e `SAFX08_POSICOES` 259 → ~291 — uma **nova versão de
leiaute**, que depende do importador da Thomson Reuters aceitá-la.

### A.4 As duas respostas do CON-001, em número

| Resposta | Fontes a alterar | Leiaute | Custo |
|---|---|---|---|
| ✅ **ESCOLHIDA — SAFX3007/3008 substitui o DW legado em 2027** | **0** dos 48 | nenhum | Só manter o que já existe |
| **As duas interfaces convivem em 2027** | **26** (14 SAFX07 + 12 SAFX08) · ~15.800 linhas · 2 padrões de acesso · até 7 variantes por arquivo | `safx07.ch` + `safx08.ch` em nova versão, **negociada com a Thomson Reuters** | Alto, e com dependência externa no caminho crítico |

Os 22 fontes de SAFX112/116 ficam fora das duas respostas, a menos que a Reforma traga novo
código de observação fiscal ou novo modelo de documento referenciado.
