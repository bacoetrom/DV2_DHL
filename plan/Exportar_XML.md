# Exportar XML — gravar o XML-fonte ao lado do TXT do Mastersaf

- **Data:** 30/11/2026
- **Autor:** Pablo Regis
- **Objetivo:** gravar na pasta de exportação do Mastersaf o XML que o `ProcMsaNFe` consome, com o mesmo nome-base do TXT, para conferência item a item do mapeamento XML → TXT (leiaute DFe 4.19)
- **Situação:** **Alternativa A implementada** em `__Pablo Regis/Mastersaf_NFe/MsafNFeFile.prw`, desligada por padrão. Não compilado, não commitado.
- **Escopo:** apenas instrumentação de conferência. Não altera o XML, não altera o TXT, não altera regra fiscal.

---

## 1. Por que isso é necessário

A validação das tags da Reforma Tributária (Fases 1 e 2 do `Plano_Execucao_NFe_2027_IBS_CBS.md`) exige comparar **o que veio no XML** com **o que saiu na posição do TXT**. Hoje os dois artefatos não ficam pareados:

| Artefato | Onde | Nome |
|---|---|---|
| TXT (saída para o Mastersaf) | `SZ1->Z1_DIREXP` do app `"03"` | `NFE_<cnpj>_<data>_<hora>_<nota>_<serie>.txt` |
| XML (entrada, dump atual) | `\xmlnfe\` fixo no código | `nfetest_<nota>_<serie>.xml` |

Pasta diferente, nome diferente, sem a hora. Conferir uma nota exige buscar em dois lugares e casar manualmente — inviável no volume de uma regressão.

## 2. Onde o XML está disponível

A string do XML sobrevive dentro do objeto, e é alcançável de qualquer ponto da pilha do `ProcMsaNFe`.

```
PrcXmlNfe.prw:40     aDanfe := ExecBlock("XmlNfeSef", ...)
PrcXmlNfe.prw:45     cXml := aDanfe[2]
PrcXmlNfe.prw:54     MemoWrite("\xmlnfe\nfetest_...xml", cXml)        <- dump que JA existe
PrcXmlNfe.prw:56-58  se AG2: StrTran(cXml, "&", "&amp;")
PrcXmlNfe.prw:60     oXmlUtil := IpXmlObject():newIpXmlObject(cXml)   <- setXml() guarda em ::cXml
PrcXmlNfe.prw:62     oXmlUtil:doParse()
PrcXmlNfe.prw:64     U_ProcMsaNFe(oXmlUtil, ...)
                            |
ProcMsaNFe.prw:49    user function ProcMsaNFe(oXml, ...)
ProcMsaNFe.prw:59    private oXmlUtil := oXml                         <- escopo dinamico a partir daqui
ProcMsaNFe.prw:81    oTxtFile:createTxt(...)
MsafNFeFile.prw:79     createFile(...)
MsafNFeFile.prw:190      cXmlSrc := oXmlUtil:getXml()                 <- ponto de leitura escolhido
```

Dois fatos que viabilizam tudo:

1. **`IpXmlObject:getXml()`** (`IpXmlObject.prw:70-71`) devolve `::cXml`, gravado no construtor via `setXml()`. O `doParse()` (`IpXmlObject.prw:133-155`) aplica `EncodeUTF8(NoAcento(cXml))` numa **variável local** e **não regrava** `::cXml` — logo `getXml()` entrega o XML original.
2. **`private` no AdvPL tem escopo dinâmico**: a variável declarada em `ProcMsaNFe.prw:59` é visível em tudo que for chamado a partir dali, até a função retornar. É o mesmo mecanismo que já sustenta `cNrInvoice`, `cTypeInv` e `oDetProd` nas ~230 statics do fonte. O objeto é passado por referência, então é a **mesma instância** que alimentou as tags.

## 3. A restrição que decide a alternativa

O nome do TXT é montado em `MsafNFeFile.prw:183`:

```advpl
cFileName := cPrefix + "_" + Alltrim(cCnpj) + "_" + cDate + "_" +cTime + "_"+Alltrim(cInvoice)+"_"+Alltrim(cSeries)+".txt"
```

O `cTime` vem de `StrTran(Time(),":","")` na linha 168 — **capturado dentro do `createFile`**. Qualquer gravação feita fora dessa função produz um `Time()` diferente e um nome que não casa com o TXT. Essa é a única razão pela qual a alternativa A foi preferida à B, que era o pedido original.

## 4. Alternativas avaliadas

| # | Alternativa | Onde | Nome casa com o TXT? | Linhas | Veredito |
|---|---|---|---|---|---|
| **A** | Gravar dentro do `createFile()` | `MsafNFeFile.prw` | **sim, exato** (mesma `cDir`, mesmo `cFileName`, mesmo instante) | 20 | **implementada** |
| B | Gravar no `ProcMsaNFe`, em static nova | `ProcMsaNFe.prw` | não — exigiria omitir o `cTime` do nome | ~28 | descartada |
| C | Não fazer nada; usar o dump de `\xmlnfe\` | — | não | 0 | insuficiente |
| D | Passar o XML por parâmetro até o `createFile` | `MsafNFeFile.prw` + 3 chamadores | sim | ~25 | descartada por ora |

### 4.1 Alternativa A — implementada

Aproveita `cDir`, `cFileName` e `oUtils`, que já existem no escopo do `createFile`. Nada de consulta SQL nova, nada de assinatura alterada.

**Vantagem decisiva:** pareamento exato de nome.

**Preço:** a dependência do `oXmlUtil` fica implícita — o `MsafNFeFile.prw` consome uma variável que não declara, e o compilador não verifica isso. O `Type("oXmlUtil") == "O"` é o que cobre o risco.

### 4.2 Alternativa B — descartada

Era o pedido original: uma `static function grvXmlFonte()` no `ProcMsaNFe`, chamada depois do `mountTags()`. Descartada por três motivos, em ordem de peso:

1. **O nome não casa.** Sem acesso ao `cTime` do `createFile`, só restaria omitir a hora do nome (`NFE_<cnpj>_<data>_<nota>_<serie>.xml`) e parear por nota+série. Perde o pareamento 1:1 quando a mesma nota é reprocessada no mesmo dia.
2. **Duplica a consulta ao `SZ1`.** A pasta teria que ser relida com a mesma query de `MsafNFeFile.prw:166` — dois acessos por nota, e duas cópias de uma regra de localização de diretório.
3. **Mais código.** ~28 linhas contra 20, incluindo locais e tratamento de `cDir` vazio.

Fica registrada como o caminho a seguir **se** o `MsafNFeFile` precisar permanecer intocado por alguma restrição de liberação.

### 4.3 Alternativa C — o dump que já existe

`PrcXmlNfe.prw:54` já grava o XML em `\xmlnfe\nfetest_<nota>_<serie>.xml`. Custo zero.

Não resolve: pasta diferente, sem hora no nome e — detalhe que importa — é gravado **antes** do `StrTran(cXml, "&", "&amp;")` da filial AG2 (`PrcXmlNfe.prw:56-58`), ou seja, não é exatamente o que o parser consumiu. Serve como conferência grosseira, não como base de regressão.

### 4.4 Alternativa D — passar por parâmetro

`createTxt(cType, cInvoice, cSeries, cXmlSrc)` repassando para o `createFile`. Torna a dependência explícita e verificável pelo compilador.

Descartada **por ora** porque altera o contrato de um método usado por três rotinas — `ProcMsaNFe`, `PrcCancMsa.prw:42` e `PrcInutMsa.prw:158` — e as duas últimas teriam que passar `""` só para satisfazer a assinatura. Para instrumentação temporária, o custo não se paga.

> **Gatilho de revisão:** se a gravação do XML deixar de ser temporária e virar recurso permanente da interface, migrar para a D.

## 5. O que foi implementado

Arquivo: `__Pablo Regis/Mastersaf_NFe/MsafNFeFile.prw`. Duas inserções em `createFile()`, 20 linhas, nenhuma removida.

**Inserção 1** — um local, junto ao `cFileName` (linhas 170-172):

```advpl
	// INICIO Pablo Regis 30/11/2026 - XML de conferencia (ver bloco adiante)
	local cXmlSrc	:= ""
	// FIM Pablo Regis 30/11/2026
```

**Inserção 2** — o bloco de gravação, depois da montagem do `cFileName` e antes do `oFile:setFile()` (linhas 185-200):

```advpl
	// INICIO Pablo Regis 30/11/2026 - grava o XML-fonte ao lado do TXT, com o mesmo
	// nome-base, para conferencia do mapeamento XML -> TXT (leiaute DFe 4.19).
	// DESLIGADO por padrao: para ligar, cadastrar o ZZ_XMLCONF no SX6 como logico .T.
	// Inerte no CAN e no INU, que nao fazem parse de XML e nao tem o oXmlUtil.
	If GetNewPar("ZZ_XMLCONF", .F.) .And. Type("oXmlUtil") == "O"
		cXmlSrc := oXmlUtil:getXml()
	EndIf

	If !Empty(cXmlSrc)
		If !MemoWrite(oUtils:concatDirectory(cDir, FileNoExt(cFileName) + ".xml"), cXmlSrc)
			FWLogMsg("WARN", , "BusinessObject", funName(), "", "01", ;
				"Falha ao gravar o XML de conferencia da nota " + AllTrim(cInvoice) + ;
				" serie " + AllTrim(cSeries) + " em " + AllTrim(cDir), 0, 0, {})
		EndIf
	EndIf
	// FIM Pablo Regis 30/11/2026
```

### 5.1 Decisões de implementação

| Decisão | Razão |
|---|---|
| `GetNewPar` **antes** do `Type()` no `.And.` | com o toggle desligado o `Type()` nem é avaliado; atende o espírito da regra do CLAUDE.md sobre `Type()` em laço |
| `Type("oXmlUtil") == "O"` obrigatório | `createFile` também atende CAN e INU, que não têm a private; sem a guarda, estoura com *variable does not exist* |
| local `cXmlSrc` em vez de chamar `getXml()` duas vezes | o XML pode ter centenas de KB e isso roda por nota em lote; evita uma cópia da string |
| grava **antes** do TXT | se o `writeLine` falhar, o XML-fonte continua disponível para diagnóstico |
| falha logada em `FWLogMsg`, não silenciosa | um `Z1_DIREXP` errado sumiria sem rastro; mesma assinatura já usada em `ProcMsaNFe.prw:4550` |
| `MemoWrite` em vez de `IpFileObject:writeLine` | `writeLine` **concatena** se o arquivo existir (`IpFileObject.prw:177-182`) e acrescenta `CRLF` ao fim; para XML é preciso sobrescrever |
| `FileNoExt(cFileName)` | reaproveita o nome já montado em vez de remontá-lo; função já usada em `IpFileObject.prw:504` |

### 5.2 Resultado na pasta de exportação

```
NFE_12345678000190_20261130_143052_000012345_1.txt
NFE_12345678000190_20261130_143052_000012345_1.xml
```

## 6. Liga e desliga

O `ZZ_XMLCONF` **não existe no SX6** e **não precisa existir para compilar** — `GetNewPar` devolve o default `.F.` quando o parâmetro não está cadastrado. Estado atual: código no RPO, recurso **desligado**.

Para ligar, cadastrar no configurador:

| Campo | Valor |
|---|---|
| `X6_VAR` | `ZZ_XMLCONF` |
| `X6_TIPO` | `L` |
| `X6_CONTEUD` | `.T.` |
| `X6_DESCRIC` | Grava o XML-fonte junto ao TXT do Mastersaf (conferência) |

> ⚠️ **Cadastrar como lógico (`X6_TIPO = "L"`).** Se for cadastrado como caractere (`"T"`, `".T."`, `"S"`, `"1"`) o `.And.` estoura em runtime com erro de tipo. É o mesmo defeito que o `lParToLog()` (`ProcMsaNFe.prw:4529`) foi criado para absorver no `MV_RESPTEC` — e aqui **não há** essa defesa. Se o ambiente tiver histórico de parâmetro com tipo errado, considerar envolver com `lParToLog()`.

## 7. Variantes de conteúdo e de nome

Decisões tomadas que podem ser revertidas com uma linha, caso a conferência exija outra coisa:

| Variante | Implementado | Alternativa | Quando trocar |
|---|---|---|---|
| **Conteúdo** | `oXmlUtil:getXml()` — XML original, com acentos | `EncodeUTF8(NoAcento(oXmlUtil:getXml()))` — exatamente o que o parser consumiu | se precisar auditar o efeito do `NoAcento` sobre o parse |
| **Nome** | `FileNoExt(cFileName) + ".xml"` — par exato | `"NFE_"+cnpj+"_"+cDate+"_"+nota+"_"+serie+".xml"` — determinístico, sobrescreve no reprocessamento | se acumular lixo na pasta incomodar mais que o pareamento |
| **Momento** | antes do `oFile:setFile()` | depois do `lRet := oFile:writeLine(cFile)` | se quiser o XML só quando o TXT foi efetivamente gravado |

## 8. Riscos e ressalvas

| # | Risco | Mitigação |
|---|---|---|
| R-01 | **`.xml` solto na pasta de pickup do Mastersaf.** Se o coletor do fornecedor varrer a pasta por qualquer extensão, pode tentar importar o XML. | Toggle desligado em produção. Confirmar com o fornecedor que a varredura é por `*.txt` antes de ligar em produção. |
| R-02 | **Volume em disco.** Cada XML tem ordem de centenas de KB; em lote diário isso multiplica. | Toggle manual, ligado só na janela de conferência. Sem rotina de expurgo — limpeza manual. |
| R-03 | **Encoding do arquivo gravado.** `MemoWrite` grava os bytes como estão (CP-1252). Se o header do XML declarar `UTF-8`, visualizador pode reclamar de acento. | Mesmo comportamento do dump que já existe em `\xmlnfe\`, então não é regressão. Para abrir em navegador, usar a variante `EncodeUTF8()` da §7. |
| R-04 | **Filial AG2 grava `&amp;`.** O XML sai com a substituição de `PrcXmlNfe.prw:56-58` já aplicada. | Correto e desejado — é o que o parser leu. Mas difere do dump de `\xmlnfe\`, que é anterior à troca. Registrar ao comparar os dois. |
| R-05 | **Dependência implícita do `oXmlUtil`.** O compilador não verifica; erro só aparece em runtime e só no fluxo sem a variável. | `Type("oXmlUtil") == "O"`. Migrar para a alternativa D se o recurso virar permanente. |
| R-06 | **Divergência entre as cópias do fonte.** `__Pablo Regis/.../MsafNFeFile.prw` e `PROTHEUS/Producao/.../MsafNFeFile.prw` eram byte-idênticos antes desta alteração; agora divergem em 20 linhas. | Decisão pendente — §10. |

## 9. Abrangência — quem é afetado

`MsafNfeFile` é instanciada por três rotinas. Levantamento por `grep` em 30/11/2026:

| Chamador | Prefixo | Declara `oXmlUtil`? | Efeito |
|---|---|---|---|
| `ProcMsaNFe.prw:79` | `NFE` | sim, `private` na linha 59 | **grava o XML** quando o toggle está ligado |
| `PrcCancMsa.prw:40` | `CAN` | não (0 ocorrências) | inerte — `Type()` devolve `"U"` |
| `PrcInutMsa.prw:156` | `INU` | não (0 ocorrências) | inerte — `Type()` devolve `"U"` |

**Fluxos SAP não são afetados.** `ProcRCOMsa` e `ProcRSymbMsa` declaram `private oXmlUtil` próprio, mas usam classes de arquivo distintas — `MsafRCOFile` e `MsafRSymbFile` — com `createFile()` próprio. Para estendê-los, a alteração teria que ser replicada em cada classe. Não está no escopo deste plano.

| Classe | Fonte | Alterada? |
|---|---|---|
| `MsafNfeFile` | `Mastersaf_NFe/MsafNFeFile.prw` | **sim** |
| `MsafRCOFile` | `SAP/MsafRCOFile.prw` | não |
| `MsafRSymbFile` | `SAP/MsafRSymbFile.prw` | não |
| `MsafCteFile` | `CTe_PFizer/MsafCteFile.prw` | não |

## 10. Pendências de decisão

| # | Pendência | Opções |
|---|---|---|
| PEND-01 | **Replicar em `PROTHEUS/Producao/Mastersaf_NFe/MsafNFeFile.prw`?** | (a) manter só na pasta de compilação do Pablo — correto se o ciclo de liberação é por ela; (b) replicar para não deixar os espelhos divergindo. Alinhado com a regra nº 5 da §Convenções do `Plano_Execucao_NFe_2027_IBS_CBS.md` (alteração replicada leva o mesmo marcador com a mesma data). |
| PEND-02 | **Estender aos fluxos SAP** (`MsafRCOFile`, `MsafRSymbFile`)? | só se a conferência do DFe 4.19 cobrir também a interface SAP. Mesmo bloco de 20 linhas em cada classe. |
| PEND-03 | **Confirmar com o fornecedor** se a varredura da pasta de exportação é restrita a `*.txt`. | pré-requisito para ligar o toggle em produção (R-01). |
| PEND-04 | **Expurgo dos XML gerados.** | hoje é manual. Avaliar rotina de limpeza se o toggle ficar ligado por período longo. |

## 11. Verificação de completude

Conforme exigido pelo CLAUDE.md, item a item do que foi pedido:

| Requisito | Situação | Observação |
|---|---|---|
| Gravar o XML recebido, que serve de fonte para o TXT | ✅ implementado | `oXmlUtil:getXml()`, a mesma instância que alimentou as tags |
| Gravar no momento do processamento | ✅ implementado | dentro do `createFile()`, no mesmo ciclo da geração do TXT |
| Gravar na **mesma pasta** do TXT | ✅ implementado | reusa a `cDir` de `MsafNFeFile.prw:166` (`SZ1->Z1_DIREXP`) |
| Para fins de comparação | ✅ implementado | mesmo nome-base, pareamento 1:1 |
| Alternativa A | ✅ implementada | §5 |
| Toggle para ligar/desligar manualmente | ✅ implementado | `ZZ_XMLCONF`, §6. Parâmetro **não** cadastrado no SX6 — cadastro manual, como combinado |
| Preservar encoding CP-1252 do fonte | ✅ verificado | §12 |
| Compilação | ⬜ não feita | fora do escopo pedido |
| Commit | ⬜ não feito | fora do escopo pedido |
| Cadastro do `ZZ_XMLCONF` no SX6 | ⬜ pendente, manual | por decisão do usuário |

**Nada foi omitido em silêncio.** Os três itens em branco são explicitamente fora do que foi pedido ou de execução manual.

## 12. Verificação de encoding

A edição foi feita por script Python lendo e gravando em CP-1252, **não** pelas ferramentas de edição do agente — que neste workspace convertem o fonte para UTF-8 com perda (acento vira `U+FFFD`).

| Métrica | Antes | Depois |
|---|---|---|
| Bytes | 4.064 | 4.995 |
| `CRLF` | 192 | 212 |
| `LF` solto | 0 | 0 |
| `U+FFFD` (`EF BF BD`) | 0 | 0 |
| Bytes não-ASCII | 7 | 7 |

`file` confirma: `C source, ISO-8859 text, with CRLF line terminators`. As 20 linhas inseridas são **todas ASCII**, por isso a contagem de não-ASCII não mudou — os acentos dos comentários antigos permanecem intactos.

Script reprodutivel, com ancoras exatas e aborto se a ancora nao for unica: `patch_msafnfefile.py`, no scratchpad da sessao (temporario) junto do backup `MsafNFeFile.prw.bak-opcaoA`. O registro autoritativo da alteracao e o `git diff` do fonte.

## 13. Arquivos

### Alterados

| Arquivo | Alteração |
|---|---|
| `__Pablo Regis/Mastersaf_NFe/MsafNFeFile.prw` | +20 linhas em `createFile()` (locais 170-172, bloco 185-200) |

### Lidos e não alterados

| Arquivo | Para que |
|---|---|
| `__Pablo Regis/Mastersaf_NFe/ProcMsaNFe.prw` | origem do `private oXmlUtil` (linha 59); alvo original do pedido |
| `PROTHEUS/Producao/Mastersaf_NFe/PrcXmlNfe.prw` | cadeia de chamada, dump pré-existente em `\xmlnfe\`, tratamento AG2 |
| `PROTHEUS/Producao/LibAdvpl/IpXmlObject.prw` | contrato de `getXml()`, `setXml()` e `doParse()` |
| `PROTHEUS/Producao/LibAdvpl/IpUtilsObject.prw` | `concatDirectory()` |
| `PROTHEUS/Producao/LibAdvpl/IpFileObject.prw` | `writeLine()` (comportamento de append) e `FileNoExt()` |
| `PROTHEUS/Includes/dhl.ch` | `APP_MASTERSAF_NFE` (linha 22), `DHL_NFE_GENERATE_*` (101-103) |
| `PROTHEUS/Producao/Mastersaf_NFe/PrcCancMsa.prw` | confirmar ausência de `oXmlUtil` (fluxo CAN) |
| `PROTHEUS/Producao/Mastersaf_NFe/PrcInutMsa.prw` | confirmar ausência de `oXmlUtil` (fluxo INU) |

## 14. Conformidade SonarQube AdvPL/TLPP

| Regra | Situação |
|---|---|
| CA1004 — sem saída em console | ✅ usa `FWLogMsg`, não `ConOut` |
| CA4000 — `IIF`/`IF()` inline proibidos | ✅ só blocos `If/EndIf` explícitos |
| CA1002 — sem UI em transação | ✅ nenhuma chamada de UI adicionada |
| CA1000 — sem driver ISAM | ✅ nenhum `MSCREATE`/`DBCREATE`/`CRIATRAB` |
| CA2050 — SQL injection | ✅ nenhuma query nova; a consulta ao `SZ1` pré-existente não foi tocada |
| G2 — desempenho | ⚠️ `GetNewPar` e `Type()` são chamados uma vez por nota, não em laço interno. Com o toggle desligado, o `Type()` é curto-circuitado. Equivalente ao custo da consulta ao `SZ1` que já existia na mesma função |
| Ordem de declaração (`Local` antes de código) | ✅ `cXmlSrc` declarado no bloco de locais; comentários entre locais não são linha executável |
| `Function` proibida | ✅ nenhuma função nova; alteração dentro de `static function` existente |

## 15. Leitura relacionada

- `plan/Plano_Execucao_NFe_2027_IBS_CBS.md` — plano macro; esta instrumentação serve às Fases 1 e 2
- `plan/Dimensionamento_Forks_NFe_2027.md` §3 — estrutura do XML intermediário que o `XmlNfeSef` produz e o `ProcMsaNFe` navega
- `plan/Leiaute_ONESOURCE_DFe_4_19_Posicoes_Tags.md` — posições do TXT contra as quais o XML será conferido
- `plan/Layout_Envio_NFe_NFCe_4.00_DFe_4.19.md` — leiaute oficial do fornecedor
