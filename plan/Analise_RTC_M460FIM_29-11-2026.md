# Análise RTC 2026/2027 — M460FIM_pe.prw (IBS/CBS)

| Item | Valor |
|---|---|
| Projeto | SC Johnson / DHL — NF-e 2027 (IBS, CBS, IS) |
| Fonte | `PROTHEUS\Producao\Pontos_de_Entrada\FAT\M460FIM_pe.prw` |
| Data | 29/11/2026 |
| Responsável | Wellington Santana |
| Base normativa | LC 214/2025; Ajuste SINIEF 49/2025; NT 2025.002-RTC v1.53; NT 2026.008 v1.01 |
| Status | **Somente análise. Nenhum fonte foi alterado.** Aguarda conversa com a área fiscal |
| Documentos relacionados | `Meus_Fontes_25-11-2026.md`, `Ajustes_Finais_RTC_SCJ_AG2.md`, `Ajuste_RTC_IP050_ProcRSymbMsa_27-11-2026.md` |

---

## 1. Conclusão

O M460FIM **não tem incidência direta de IBS/CBS**. Ele não calcula, não lê e não grava esses tributos. Quando o PE roda, o motor fiscal da TOTVS já calculou o IBS/CBS da nota (pela TES e pelo cClassTrib).

Há dois pontos indiretos, descritos abaixo: um de atenção (seção 2) e um para validar com o fiscal (seção 3).

## 2. ⚠️ Ponto de atenção: valor zero do item vira 0,01 depois do cálculo fiscal

### 2.1 O que acontece

As funções `updPriceIt` e `updTotPrice` (`M460FIM_pe.prw:278-303`):

| Função | O que faz | Unidades |
|---|---|---|
| `updPriceIt` | Quando `D2_TOTAL = 0`, grava `D2_TOTAL`/`D2_VALBRUT = 0,01` por SQL direto | Todas, menos SPL (inclui AG2) |
| `updTotPrice` | Soma 0,01 em `F2_VALMERC`/`F2_VALBRUT` | **Só PKG e MUL** |

As duas rodam **depois** do cálculo fiscal e **antes** da geração do XML/TXT (`PrcXmlNfe`), que lê os valores já alterados.

### 2.2 Consequências

| Consequência | Detalhe |
|---|---|
| Base do IBS/CBS divergente do produto | O IBS/CBS (F2D) foi calculado sobre zero e não é recalculado. O produto passa a 0,01 |
| Total da nota divergente da soma dos itens | Fora de PKG/MUL, o SD2 muda e o SF2 não. **Erro antigo, anterior à reforma** |
| Efeito em valor | Desprezível: 0,9% de CBS sobre 0,01 arredonda para zero |
| Risco real | **Coerência**, não valor: `vBC` do IBS/CBS, `vItem` e `vNFTot` montados pelo nfesefaz podem não bater entre si. Em 2027 a CBS passa a ser cobrada e esses totais ganham peso |

### 2.3 Exposição por unidade

A **AG2 já se protege antes de faturar**, então na prática a `updPriceIt` quase não dispara nela:

| Fonte | Proteção |
|---|---|
| `WMS_Dlx_SCJ/Ag2ImpInv.prw:276` | Mínimo de 0,01 no `D1_TOTAL` da nota de entrada |
| `Controle_de_Inventario/SCJ/Ag2AltRet.prw:277` | Item do pedido de retorno abaixo de 0,01 é ignorado e registrado no log |
| `SAP/SCJ/PrcNfRco.prw:429` | A RCO usa o preço do SAP |

**O risco está nas outras unidades**, cujas rotinas de geração de pedido não têm essa trava.

### 2.4 Proposta de correção (não implementada)

| # | Onde | O que fazer | Efeito |
|---|---|---|---|
| 1 | Rotinas que geram o pedido nas outras unidades (`AltCliPed`, `MulAltCliPed`, `*ImpInv`/`*InvReq` de cada unidade) | Mesma regra da AG2: preço mínimo de 0,01 no item do pedido | **Resolve a causa.** O IBS/CBS é calculado sobre 0,01, coerente com o produto |
| 2 | `M460FIM` → `updTotPrice` | Atualizar `F2_VALMERC`/`F2_VALBRUT` para **todas** as unidades quando um item for corrigido | Corrige o erro antigo da soma dos itens maior que o total da nota |
| 3 | `M460FIM` → `updPriceIt` | Manter como rede de segurança e, a partir de `MV_RTC55`, registrar no log (`FWLogMsg`) a nota e o item corrigidos depois do cálculo | Permite acompanhar se ainda acontece e em qual unidade |

Os itens 2 e 3 ficam só no M460FIM. O item 1 mexe em rotinas de várias unidades e precisa ser validado com cada operação.

## 3. 🔎 Para validar com o fiscal: nota de ajuste da AG2

Quando `F2_ZZTPNF = AJUSTE_FISCAL`, o PE chama `gravMsgAjustImp` (`M460FIM_pe.prw:135-137`). Ele só grava a mensagem da nota (`DHLIp210:GravMsgSaida`, template SZZ) e não mexe em imposto.

- A finalidade 3 (nota de ajuste) continua servindo para ICMS.
- O ajuste de IBS/CBS é feito por **nota de débito ou de crédito** (finalidade 6 ou 5; por exemplo o débito 03 com `gAjusteCompet`).
- Este fluxo **não gera** nota de débito nem de crédito. Se a DHL precisar ajustar IBS/CBS, isso terá de ser feito fora deste PE.

## 4. Pontos sem impacto

| Ponto | Motivo |
|---|---|
| Peso, volume, transportadora e placa | Dados da nota que não são tributos |
| `PrcGrvRet` (retorno simbólico da AG2) | Só mensagem complementar e alerta por e-mail |
| Chamada ao `PrcXmlNfe` (arquivo do Mastersaf) | Só repassa a nota. O IBS/CBS sai do nfesefaz e do `ProcMsaNFe` |
| Rotinas de outras unidades (SPL, DIS, AGE, AGL, REP, DI2, PKG e MUL) | Não envolvem IBS/CBS |

O fonte já usava `protheus.ch` e `IIF` antes deste trabalho. Isso não foi alterado.

## 5. Perguntas para a conversa com o fiscal

| # | Pergunta |
|---|---|
| 1 | O item com valor zero corrigido para 0,01 depois do cálculo é aceitável, ou a correção deve passar para o pedido (antes do cálculo)? |
| 2 | Escopo da correção: só o M460FIM (itens 2 e 3) ou também as rotinas de pedido das outras unidades (item 1)? |
| 3 | Há motivo para a correção do total da nota (`updTotPrice`) estar restrita a PKG e MUL? O item 2 muda o total da nota nas demais unidades |
| 4 | A DHL vai precisar ajustar IBS/CBS? Se sim, por qual fluxo vai emitir a nota de débito ou de crédito (finalidade 6 ou 5)? |

## 6. Próximos passos

1. Conversa com a área fiscal (seção 5).
2. Definido o escopo, implementar os itens aprovados da seção 2.4, com backup do original.
3. Testar em homologação: nota com item de valor zero em uma unidade fora da AG2, conferindo `vProd`, `vBC` do IBS/CBS, `vItem`, `vNFTot` e o total da nota.
