# Análise — Ajuste do ProcRSymbMsa (IP050) com base no ProcMsaNFe versão 02

**Data:** 03/12/2026
**Autor:** Wellington Santana
**Fonte ajustado:** `__Welligton/SAP/SCJ/ProcRSymbMsa.prw` (Symbolic Return — IP050)
**Referência:** `ProcMsaNFe_versão_02.prw` (Mastersaf NFe, alterações de Pablo Regis de 18/11 a 02/12/2026)
**Backup do original:** `__Welligton/SAP/SCJ/ProcRSymbMsa.prw.bak_20261203`
**Status:** fonte ajustado, **ainda não compilado nem testado**

---

## 1. Como a análise foi feita

1. O `ProcMsaNFe_versão_02.prw` foi comparado com o `PROTHEUS/Producao/Mastersaf_NFe/ProcMsaNFe.prw` (versão de produção de 22/11/2026). A diferença entre os dois é o conjunto de mudanças a replicar.
2. Cada diferença foi localizada no `ProcRSymbMsa.prw`. O IP050 foi criado a partir do ProcMsaNFe, mas tem estrutura própria: não tem `DoAllRef`, o `nfReferenciada` é diferente e o produto termina no `xPed`.
3. O que se aplica ao IP050 foi replicado, e o que não se aplica foi registrado com justificativa (seção 4).
4. O arquivo foi mantido em **CP-1252 com CRLF**. Foi conferido que toda função chamada existe e que não ficou chamada para função removida.

## 2. Regra de ativação (o que muda hoje)

**Alterado em 03/12/2026:** a chave `ZZ_RTCIP50` (variável `lRtcIP050`, padrão `.F.`) foi **retirada** do fonte, a pedido. Antes ela segurava todos os grupos da Reforma Tributária no IP050 para preservar o layout lido pelo SAP SCJ.

Regra atual:

- Os grupos da Reforma Tributária são gerados **sempre**, sem parâmetro de liga/desliga. Isso inclui os que já existiam desde 27/11/2026: `vItem`, toda a cadeia `IBSCBS` do item e os totais `IBSCBSTot`/`vNFTot`.
- Onde a versão 02 exige a reforma vigente (`lRefTribCo`, data em `MV_RTC55`), essa condição foi mantida.

**Consequência:** o layout posicional do IP050 muda para **todas** as notas assim que o fonte for para produção, inclusive antes da data de `MV_RTC55`, porque vários blocos (IBSCBS, monofásica, crédito presumido, campos do `ide` e do `EXTIPI`) não dependem da vigência. O SAP SCJ precisa estar pronto para ler o novo layout **antes** da subida.

Além disso:

1. A auditoria `U_DHLRtcTagAudit` foi desligada (igual à versão 02). Ela só gravava log e não alterava o TXT.
2. O `nfReferenciada` passa a levar a chave da nota de origem quando ela vem só no item (ver item 2 da seção 3).

## 3. Alterações replicadas

| # | Ponto | O que mudou no IP050 | Condição |
|---|---|---|---|
| 1 | Auditoria de tags | `U_DHLRtcTagAudit` comentado | — |
| 2 | Chave da nota de origem | Nova função `getChvRefDet`, chamada no `DoNfReferenciada` (detalhe abaixo) | `MV_REFDET` (padrão `.T.`) |
| 3 | Defines e variáveis | `#define MSA_TAG_*` do leiaute DFe 4.19 e objetos novos no `SetPrvt` | — |
| 4 | `ide`: `cMunFGIBS` | Lido do XML (antes saía em branco) | sempre |
| 5 | `ide`: `tpNFDebito`/`tpNFCredito` | Lidos só do XML (PREMISSA-01). A função `getTpCompl`, que buscava em SF1/SF2, foi removida | sempre |
| 6 | `ide`: `dPrevEntrega` | Campo novo, depois do `dhSaiEnt` | sempre |
| 7 | `EXTIPI`: `tpCredPresIBSZFM` | Campo novo, antes do `EXTIPI` | sempre |
| 8 | `vUnComLiq`/`vProdLiq` | Saem do `EXTIPI` e vão para o bloco novo `sequencia_XML_liq` (110.01), último filho do `prod`, chamado depois do `DoXPed` | vigência (`MV_RTC55`) |
| 9 | `ICMS_Previsto` (245b.01) | Antes era o primeiro filho do ICMS, com o nome `ICMSPrevistoPagtoAntecip`. Passa a ser o último, depois do `DoSn900Credito`, com o nome do leiaute. Função renomeada para `DoICMSPrev` | vigência (`MV_RTC55`) |
| 10 | `IS` | O grupo fica só com `CSTIS` e `cClassTribIS`. `vBCIS`, `pIS`, `adRemIS` (novo) e `vIS` vão para o sub-bloco novo `seqSeletivo` (324.04) | vigência (`MV_RTC55`) |
| 11 | Monofásica | `gMonoPadrao`/`gMonoReten`/`gMonoRet` passam a ficar dentro de `gIBSMonoAdRem`, `gIBSMonoAdValorem`, `gCBSMonoAdRem` e `gCBSMonoAdValorem`, sob `sequencia_XML_IBSMono` e `sequencia_XML_CBSMono`. O `gMonoDif` foi removido e substituído pelo `gpBioDiferenca` | sempre |
| 12 | Crédito presumido | `gIBSCredPres`/`gCBSCredPres` passam para `sequencia_XML_cred_pres` → `gCredPresOper`, e o `gCredPresIBSZFM` vai para o `sequencia_XML_cred_pres`. O `pCredPres` foi desligado. Funções novas: `DoSCrdPres`, `DogCPresOp`, `DogCPresZF` | sempre |
| 13 | `gAjusteCompet` / `gEstornoCred` do item | O `gEstornoCred` passa a ficar dentro do `IBSCBS`, depois do `sequencia_XML_IBSCBS`. O `gAjusteCompet` continua no wrapper. Funções renomeadas para `DogAjuComp` e `DogEstCred` | vigência (`MV_RTC55`) |
| 14 | Totais | `ISTot` passa a depender da vigência. `gEstornoCred` de total (355.29e) foi incluído no `IBSCBSTot`. `vProdLiqTot` (326a) deixa de ser bloco nomeado antes do `icms_Tot` e vira campo depois do `vNFTot` (função `DovProdLiq`) | vigência nos três |
| 15 | `gPgtoVinc`/`gPgto` (NT 2026.006) | Blocos novos, filhos de `nota`, entre `card` e `inf_Adic` | vigência (`MV_RTC55`) |
| 16 | `DFeReferenciado` do item | Desligado (`.And. .F.`), como na versão 02 (retirado em 01/12/2026 a pedido da Daniela). A função `DoDfeRef` passou a aceitar uma ou várias referências, grava só a primeira (ocorrência 0-1) e registra as demais em log | desligado |

### Detalhe do item 2 — chave da nota de origem

**Problema:** com o `DFeReferenciado` do item desligado e o `nfesefaz` sem gerar `<ide><NFRef>` (devolução com a NT 2025.002 vigente), a chave da nota de origem deixava de chegar ao TXT. Isso valia para o Mastersaf e também para o IP050.

**Solução no IP050:** a versão 02 resolve com o `DoAllRefDet`, que não existe no IP050. A regra foi adaptada no `DoNfReferenciada`:

- Se o XML traz `<ide><NFRef>`, a saída é a mesma de hoje.
- Se não traz, a função nova `getChvRefDet` lê as chaves de `<det><DFeReferenciado><chaveAcesso>`. Ela aceita uma ou várias referências por item e várias chaves por referência, e descarta chaves repetidas.
- As chaves seguem a mesma regra de gravação que já existia: produção (`ZZ_TPAMB = 1`) com os 18 `RefNFe` em branco quando há mais de uma, e homologação com a chave fixa.
- `MV_REFDET = .F.` volta ao comportamento anterior sem recompilar. O parâmetro é aceito como lógico ou caractere.

Não muda o formato do arquivo, só preenche valores.

## 4. O que não foi levado da versão 02

| Ponto da versão 02 | Decisão | Motivo |
|---|---|---|
| `indIntermed` e `cIndOp` no `ide` | ⚠️ Não levado | O layout do IP050 não tem esses campos. Incluí-los desalinharia o arquivo lido pelo SAP |
| `getFinNfe` da versão 02 | ⚠️ Mantida a versão do SCJ | A do SCJ é mais segura: confere se a unidade de negócio está preenchida e só lê SF2/SD2 em nota de saída. A da v02 lê `SD2->D2_CF` também em nota de entrada |
| `lFormatZero` em `gCredPresIBSZFM` e no `gEstornoCred` de total | ⚠️ Mantida a correção do SCJ | Na v02 o parâmetro está na posição de `lAddNode` do `setAttributeValue`, e o código "0" sai como 0.00. No IP050 ele vai para o `retValTax`/`retValueAttribute` |
| `indPres` lido do XML com fallback "0" | 🔄 Já existia | O SCJ já fazia o mesmo com `getIndPres` (Lote 4) |
| `MV_RESPTEC` desligado (`If .F.`) | 🔄 Não se aplica | O IP050 não tem o bloco `inf_RespTec` |
| `DoAllRefDet` | 🔄 Adaptado | O IP050 não tem `DoAllRef`. Ver item 2 da seção 3 |
| `Local nI` em `CalcDigit`, `DoReboque` e `DoVolume` | 🔄 Já existia | O SCJ já declarava |

## 5. Pendências antes de subir para produção

1. **Layout do SAP SCJ (bloqueante):** sem o `ZZ_RTCIP50`, os grupos novos saem em todas as notas. O SAP SCJ precisa confirmar que lê o novo layout, incluindo a posição de `sequencia_XML_liq` (depois do `xPed`), `ICMS_Previsto` (fim do ICMS), `seqSeletivo`, monofásica, crédito presumido, `gPgtoVinc` e dos campos novos no `ide` e no `EXTIPI`. Eles seguem o leiaute DFe 4.19 do Mastersaf.
2. **Caminhos da monofásica no XML** (`tributo:_gIBSCBSMono:_<subgrupo>:_<bloco>`): ainda não confirmados com um XML real do `nfesefaz`, como a própria versão 02 alerta.
3. **Compilação:** o fonte ainda não foi compilado (`/advpl-tlpp-compile`).
4. **Teste da chave de origem:** gerar o IP050 de uma nota de devolução sem `<ide><NFRef>` e com `DFeReferenciado` no item, e conferir o `nfReferenciada`. Testar também com `MV_REFDET = .F.`.
5. **Teste de layout:** gerar o TXT de uma nota comum, antes e depois da data de `MV_RTC55`, e validar a leitura no SAP SCJ. Não há mais como reproduzir o TXT antigo por parâmetro: para voltar atrás, só restaurando o fonte do backup.

## 6. Parâmetros envolvidos

| Parâmetro | Padrão | Uso |
|---|---|---|
| `ZZ_RTCIP50` | — | **Retirado em 03/12/2026.** O fonte não lê mais esse parâmetro |
| `MV_RTC55` | `05/01/2026` | Data de vigência da reforma (`lRefTribCo`) |
| `MV_REFDET` | `.T.` | Liga a busca da chave de origem no item (`getChvRefDet`) |
| `ZZ_TRIBIS` / `ZZ_TRIBICM` | `IS` / `ICMS` | Código do tributo no XML para IS e ICMS_Previsto |
| `ZZ_TPAMB` | `2` | Ambiente (1 = produção, 2 = homologação), usado no `nfReferenciada` |
