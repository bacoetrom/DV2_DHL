# Mastersaf_DW_v4 — duplicidade no SAFX07/MUL (07, 08, 112 e 116)

Pacote de implantação que corrige a **duplicação de registros** nos arquivos
SAFX07, SAFX08, SAFX112 e SAFX116 da unidade de negócio **MUL**
(`FWUnitBusiness() == DHL_BUSINESSUNIT_MUL`, despachada por
`ProcMsaDW.prw:208` → `U_07SAFXMUL`).

Os fontes deste pacote foram gerados a partir de **`PROTHEUS-ORI`**, não de
`PROTHEUS\`. Nada em `PROTHEUS-ORI` foi alterado.

> **Nenhum leiaute mudou.** Nenhuma posição foi incluída, removida ou
> redimensionada. A correção é de **granularidade do cursor** — quantas linhas
> cada nota gera — e do conteúdo de uma única posição (`MOVTO_E_S`), que
> continua com exatamente a mesma regra de negócio.

---

## 1. Arquivos e destino

| Arquivo | Destino | Mudou? |
|---|---|---|
| `fontes/DHLSafx07Mul.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX07\MUL\` | **Sim** — query + `MOVTO_E_S` + `retCfop()` |
| `fontes/DHLSafx08Mul.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX07\MUL\` | **Sim** — `MOVTO_E_S` + `retCfop()` |
| `fontes/DHLSafx112Mul.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX07\MUL\` | **Sim** — `MOVTO_E_S` + `retCfop()` |
| `fontes/DHLSafx116Mul.prw` | `PROTHEUS\Producao\Mastersaf_DW\SAFX07\MUL\` | **Sim** — `MOVTO_E_S` + `retCfop()` |

`07SAFXMUL.prw` e `08SAFXMUL.prw` **não** precisam ser recompilados: a correção
é inteira nas classes.

Nenhum `.ch` mudou, nenhum parâmetro novo foi criado, nenhum campo de dicionário
é necessário.

### Ordem de compilação

Os quatro fontes são independentes entre si; qualquer ordem serve. Depois de
implantar em `PROTHEUS\`, replicar para `__Pablo Regis\` conforme a regra de
espelho do projeto.

---

## 2. A causa

`DHLSafx07Mul:getSql()` era o **único** dos seis layers do SAFX07 que carregava
`f3_cfo` no `SELECT` e no `GROUP BY`:

| Camada | `group by` | tinha `f3_cfo`? |
|---|---|---|
| **MUL** | `DHLSafx07Mul.prw:74` | **sim** |
| DIS | `DHLSafx07Dis.prw:85` | não |
| AGE | `DHLSafx07Age.prw:103` | não |
| AGL | `DHLSafx07Agl.prw:103` | não |
| AG2 | `DHLSafx07Ag2.prw:112` e `:148` | não |
| base | `DHLSafx07.prw:75` | não |

A SF3 tem um registro por item/CFOP. Sem `f3_cfo`, o `group by` colapsa em
**1 linha por nota**. Com `f3_cfo`, uma NF com N CFOPs distintos vira **N linhas
no cursor** — e o `07SAFXMUL` trata cada linha do cursor como se fosse uma nota.

O campo estava ali só para alimentar a regra do parâmetro `ZZ_CFOSFX7` na
posição `MOVTO_E_S` (`DHLSafx07Mul.prw:140`, e os equivalentes no 08, 112 e 116).

### Como isso se propagava

Dentro do `while` do cursor em `07SAFXMUL.prw:63-97`:

- **`:72-86`** → grava a linha do 07 → **N linhas por nota**
- **`:94`** `U_08SAFXMUL` → e o `DHLSafx08Mul:getSqlFt()` filtra a SFT só por
  `filial + nfiscal + serie + cliefor + loja`, **sem CFOP e sem item**. A cada
  passada ele reprocessa **todos** os itens da nota → **N × (itens da NF)**
- **`:95`** `U_112SAFXMUL` → **N × 112**
- dentro do 08, `08SAFXMUL.prw:88` chama `U_116SAFXMUL` por item → **N × 116**.
  O *dedup* por `aDocsRef` em `116SAFXMUL.prw:42-47` só roda quando
  `lCobert = .T.`, então não segurava esse caso.

### Agravante: os valores saíam partidos, não só duplicados

Todo o registro 07 é montado dos `sum()` da query — `VLR_ICMS`,
`BASE_TRIB_ICMS`, `BASE_ISEN_ICMS`, `VLR_PIS`, `VLR_COFINS`, `VLR_OUTRAS` etc.
Com a granularidade quebrada, **cada linha duplicada levava só a parcela daquele
CFOP**. E como `COD_CFO` é gravado em branco (`DHLSafx07Mul.prw:151`), as N
linhas saíam no arquivo **sem nenhum campo que as diferenciasse** — duplicata
literal de `NUM_DOCFIS + SERIE_DOCFIS`, com os valores rateados entre elas.

---

## 3. O que mudou em cada fonte

### `DHLSafx07Mul.prw`

| Linha (ORI) | Antes | Depois |
|---|---|---|
| 59 | `... f3_tipo, f3_eminfe, f3_cfo   "` | `... f3_tipo, f3_eminfe   "` |
| 74 | `" f3_estado, f3_tipo, f3_eminfe, f3_cfo"` | `" f3_estado, f3_tipo, f3_eminfe"` |
| 108 | — | `local cMovtoES := ""` |
| 140 | `iif` aninhado lendo `::getFieldValue("F3_CFO")` | bloco `If/Else` chamando `retCfop(self)` |
| fim | — | `static function retCfop(oSelf)` |

As linhas 68 e 70 (`f3_cfo <= 4999` / `>= 5000`) **continuam como estavam** —
são filtro de `WHERE` por tipo de execução, não afetam a granularidade.

### `DHLSafx08Mul.prw`, `DHLSafx112Mul.prw`, `DHLSafx116Mul.prw`

Esses três liam `F3_CFO` do cursor do **cabeçalho** (o cursor do 07, recebido em
`oSqlHeader`), ou seja, dependiam do `f3_cfo` que foi removido do `GROUP BY`.
Em cada um:

- declarado `local cMovtoES := ""` no bloco `Local` do `addLine`
- `MOVTO_E_S` reescrito com o mesmo bloco `If/Else` + `retCfop(self)`
- `static function retCfop(oSelf)` acrescentada ao final

Sem esse ajuste os três gravariam `MOVTO_E_S` errado, porque
`getFieldValue("F3_CFO")` passaria a devolver vazio.

### A função `retCfop()`

Mesmo padrão já em produção na camada DIS (`DHLSafx07Dis.prw:708`): busca o CFOP
na SF3 por subconsulta, sem mexer na granularidade do cursor principal.

```advpl
static function retCfop(oSelf)
	local oSql		:= IpSqlObject():newIpSqlObject()
	...
	cWhere := " %SF3.XFILIAL% "
	cWhere += " AND F3_NFISCAL = '"+oSelf:getFieldValue("F3_NFISCAL")+"' "
	cWhere += " AND F3_SERIE   = '"+oSelf:getFieldValue("F3_SERIE")+"' "
	cWhere += " AND F3_CLIEFOR = '"+oSelf:getFieldValue("F3_CLIEFOR")+"' "
	cWhere += " AND F3_LOJA    = '"+oSelf:getFieldValue("F3_LOJA")+"' "

	xCfop := oSql:getFieldValue("SF3", "F3_CFO", cWhere)
```

Duas diferenças propositais em relação à versão do DIS, ambas para **mais**
precisão, sem mudar a regra:

1. **Filtra também por `F3_CLIEFOR` e `F3_LOJA`.** A versão do DIS filtra só por
   doc/série, e pode casar com a nota errada quando o mesmo número/série existe
   para cliente/fornecedor diferentes. Aqui o cursor do cabeçalho já tem os dois
   campos, então não custa nada filtrar certo.
2. **`retCfop()` só é chamada quando `cType == "1"`** (entrada). O `iif`
   aninhado antigo avaliava a leitura do CFOP sempre, inclusive nas saídas, onde
   o resultado era descartado. Nas saídas agora não há consulta nenhuma.

O `D_E_L_E_T_` é aplicado automaticamente: `IpSqlObject:newTable()` concatena
`AND %SF3.NOTDEL%` (`LibAdvpl\IpSqlObject.prw:916`).

### `MOVTO_E_S` — a regra é a mesma

```advpl
cMovtoES := SAFX_DOCUMENTO_SAIDA
if cType == "1"
	cMovtoES := SAFX_DOCUMENTO_ENTRADA
	if alltrim(retCfop(self)) $ alltrim(GetNewPar("ZZ_CFOSFX7"))
		cMovtoES := SAFX_DOC_EMIT_ESTABELEC
	endif
endif
::addField(MOVTO_E_S, cMovtoES)
```

Tabela-verdade idêntica à do `iif` aninhado anterior. A troca para `If/Else`
atende a regra de `IIF` proibido do `CLAUDE.md` (SonarQube CA4000) e é o que
permite condicionar a consulta ao `cType`.

---

## 4. Como validar depois de compilar

1. **Contagem de linhas por nota no 07** — é o teste direto. Gerar um dia
   conhecido antes e depois e comparar:

   ```sql
   -- quantas notas do MUL têm mais de um CFOP (= quantas duplicavam)
   SELECT COUNT(*) FROM (
       SELECT F3_NFISCAL, F3_SERIE, F3_CLIEFOR, F3_LOJA, COUNT(DISTINCT F3_CFO) qt
       FROM SF3010 WITH (NOLOCK)
       WHERE D_E_L_E_T_ = ' '
         AND F3_FILIAL  = '<filial MUL>'
         AND F3_ENTRADA BETWEEN '<de>' AND '<ate>'
       GROUP BY F3_NFISCAL, F3_SERIE, F3_CLIEFOR, F3_LOJA
       HAVING COUNT(DISTINCT F3_CFO) > 1
   ) X
   ```

   Essas são exatamente as notas que saíam repetidas. Depois da correção, cada
   uma tem de aparecer **uma única vez** no arquivo 07.

2. **Somatório de tributos do 07** — com a granularidade corrigida, cada nota
   volta a trazer o total **cheio** de ICMS, IPI, PIS e COFINS numa linha só,
   em vez de rateado entre as linhas duplicadas. Conferir contra a SF3 da nota.

3. **Contagem do 08** — o número de registros tem de bater com o número de itens
   da SFT da nota (1×), não com N × itens.

4. **`MOVTO_E_S` nas notas que o `ZZ_CFOSFX7` pega** — pegar uma nota de
   **entrada** cujo CFOP esteja no parâmetro e confirmar que a posição continua
   saindo com `SAFX_DOC_EMIT_ESTABELEC`. Esse é o único ponto de conteúdo que
   esta correção toca.

5. **Conciliação com as outras unidades** — a MUL agora usa a mesma
   granularidade de DIS/AGE/AGL/AG2. O formato do 07 tem de ficar comparável.

---

## 5. Risco e retorno

A mudança é local às quatro classes MUL; não toca `DHLSafx.prw`,
`MsafDWFile.prw`, os `.ch`, nem nenhuma outra unidade de negócio. O retorno é
recompilar os quatro fontes a partir de `PROTHEUS-ORI`.

**Ponto de atenção de desempenho.** `retCfop()` é uma consulta por chamada, sem
cache. No 07 isso é uma consulta por nota (desprezível); no **08 e no 116 é uma
por item**, e só nas entradas. É o mesmo custo que o DIS já paga em produção
hoje. Se o volume do MUL incomodar, o passo seguinte é guardar o CFOP em um
`data` da classe no `initialize()`, em vez de consultar dentro do `addLine()` —
mas isso não foi feito aqui para manter a mudança mínima.

---

## 6. O que continua em aberto

- **Qual CFOP é "o primeiro"** — `retCfop()` devolve a primeira linha que o banco
  retornar, sem `ORDER BY`, porque a SF3 não tem campo de item em uso neste
  fluxo. Para notas com mais de um CFOP, **qual deles decide o `MOVTO_E_S` é
  indeterminado**. Era assim no DIS e, na prática, era assim no MUL também
  (a última linha do cursor é que prevalecia no arquivo). Se o fiscal precisar de
  um critério fixo, dá para trocar por `MIN(F3_CFO)`, pelo CFOP do item 01, ou
  por "qualquer CFOP da nota está no `ZZ_CFOSFX7`" — as três são mudanças de uma
  linha, mas é **decisão fiscal**, não técnica.

- **Guard `isDocSupplier()`** — o DIS pula a geração do 08 em documento de
  fornecedor (`SAFX07DIS.prw:93`); o MUL chama sempre. Só o DIS implementa
  `isDocSupplier` na classe 07, então provavelmente é regra exclusiva dele —
  mas vale confirmar com o fiscal se a MUL também deveria pular.

- **Cópia defasada de `DHLSafx52Mul.prw`** — fora do escopo deste pacote, mas
  achado na mesma análise: a **mesma classe** `DHLSafx52Mul` existe em dois
  lugares de `PROTHEUS\Producao\Mastersaf_DW\`:

  | Caminho | Linhas | Filtro `ZZ_GSAFX52` (`b1_GRUPO NOT IN`) |
  |---|---|---|
  | `SAFX52\MUL\DHLSafx52Mul.prw` | 531 | **sim**, em 3 queries |
  | `SAFX07\MUL\DHLSafx52Mul.prw` | 525 | **não** |

  Se a cópia de `SAFX07\MUL` for a última a compilar, o RPO fica com a versão
  sem a exclusão de grupo e o SAFX52 do MUL volta a trazer registros que
  deveriam estar fora. A cópia de `SAFX07\MUL` parece ser resíduo e deveria ser
  removida da lista de compilação.
