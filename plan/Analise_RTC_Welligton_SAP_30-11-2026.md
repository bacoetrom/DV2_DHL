# Análise RTC 2026/2027 — Fontes da pasta `__Welligton\SAP` (IBS, CBS e IS)

| Item | Valor |
|---|---|
| Projeto | SC Johnson / DHL — NF-e 2027 (IBS, CBS, IS) |
| Unidade de negócio | AG2 (SC Johnson) |
| Data | 30/11/2026 |
| Responsável | Wellington Santana |
| Base normativa | LC 214/2025; NT 2025.002-RTC v1.53; NT 2026.008 v1.01; Ajuste SINIEF 49/2025 |
| Pasta analisada | `DV2_DHL\__Welligton\SAP` (10 fontes) |
| Documentos relacionados | `Ajustes_RTC_IBS_CBS_IS_PrcGrvRco_PrcNfRco_PrcNfRet.md`, `Ajustes_Finais_RTC_SCJ_AG2.md`, `Ajuste_RTC_IP050_ProcRSymbMsa_27-11-2026.md`, `Meus_Fontes_25-11-2026.md`, `Questoes_Fiscais_NFe_2027.md`, `Dicionario_RTC_Lotes1a4.md` |

> **Situação:** somente análise. **Nenhum fonte foi alterado.** Os 10 fontes são idênticos aos de `PROTHEUS\Producao`, estão em CP-1252 e **nenhum foi compilado ainda**.

---

## 1. Fontes analisados

| Fonte na pasta | Fonte de produção | Situação |
|---|---|---|
| `SAP/ProcRCOMsa.prw` | `PROTHEUS/Producao/SAP/ProcRCOMsa.prw` | Idêntico |
| `SAP/SCJ/ProcRSymbMsa.prw` | `PROTHEUS/Producao/SAP/ProcRSymbMsa.prw` | Idêntico |
| `SAP/SCJ/PrcGrvRco.prw` | `PROTHEUS/Producao/SAP/SCJ/PrcGrvRco.prw` | Idêntico |
| `SAP/SCJ/PrcNfRco.prw` | `PROTHEUS/Producao/SAP/SCJ/PrcNfRco.prw` | Idêntico |
| `SAP/SCJ/PrcNfRet.prw` | `PROTHEUS/Producao/SAP/SCJ/PrcNfRet.prw` | Idêntico |
| `SAP/SCJ/SAPIP040.prw` | `PROTHEUS/Producao/SAP/SCJ/SAPIP040.prw` | Idêntico |
| `SAP/SCJ/updImpCD2.prw` | `PROTHEUS/Producao/SAP/SCJ/updImpCD2.prw` | Idêntico |
| `SAP/SCJ/CadDePara.prw` | `PROTHEUS/Producao/SAP/SCJ/Cadastro de Para CPOS Fiscal/CadDePara.prw` | Idêntico |
| `SAP/SCJ/CadRegFis.prw` | `PROTHEUS/Producao/SAP/SCJ/Cadastro de Regras Fiscais/CadRegFis.prw` | Idêntico |
| `SAP/SCJ/Classes/DHLIp040Sap.prw` | `PROTHEUS/Producao/SAP/SCJ/Classes/DHLIp040Sap.prw` | Idêntico |

---

## 2. ✅ O que está de acordo com o plano

| Ponto | Observação |
|---|---|
| Decisão central | O valor de IBS/CBS vindo do SAP não substitui o cálculo do Protheus (F2D). Os fontes só comparam e registram a diferença no log (`FWLogMsg`), sem bloquear a nota |
| Premissa da conferência | O `MATA920` (rotina que gera a NF RCO), versão r2510, grava os tributos na F2D e o `D2_IDTRIB` via `MaFisTG` (`mata920.prw:2254-2256` dos fontes padrão). A conferência do `PrcGrvRco` depende disso |
| `U_RtcF2DNf` (`PrcGrvRco.prw:577`) | Valores passados como parâmetro no `FWExecStatement`, filtro por filial e `D_E_L_E_T_`, tributo cancelado (`F2D_DTEXCL`) ignorado, `Destroy()` no final |
| `SAPIP040.prw` | Totais de IBS/CBS da SZA gravados pela soma dos itens, contornando o erro do rodapé do SAP. Alíquota calculada quando o SAP manda `TAX_RATE` vazio |
| `ProcRSymbMsa.prw` (IP050) | Grupos novos desligados por `ZZ_RTCIP50`. Com o parâmetro desligado, o arquivo enviado ao SAP sai igual ao de antes |
| Encoding | Os 10 fontes estão em CP-1252, sem sequências UTF-8 |

---

## 3. Pontos encontrados além do que o plano já registra

Legenda: 🔴 alto · 🟡 médio · 🔵 baixo

| # | Gravidade | Tipo | Ponto |
|---|---|---|---|
| 1 | 🔴 | Fiscal | **A NF RCO pode cobrar IBS/CBS em dobro.** A RCO é emitida "conforme NF de venda do depositante" (`PrcGrvRco.prw:694`), e o tributo da venda já sai na nota da SC Johnson. Se a TES da RCO também calcular IBS/CBS, o emitente da RCO é debitado de novo. Em 2027 a CBS é cobrada de verdade, então isso vira custo. O plano trata o assunto só como "conferir o cClassTrib da TES" |
| 2 | 🔴 | Fiscal | **Vendas para a Zona Franca de Manaus em 2027.** A LC 214/2025 reduz a zero a CBS nas vendas para a ZFM, o que pede um cClassTrib próprio na TES. Esse é o fluxo de ICMS desonerado (SUFRAMA) da AG2. A questão 17 do `Questoes_Fiscais_NFe_2027.md` só trata da base de cálculo, não do tratamento em si |
| 3 | 🟡 | Código | **O CadDePara ainda deixa o SAP gravar por cima do cálculo do Protheus.** Bloqueia IBS/CBS só quando o destino é a CD2 (`CadDePara.prw:188`). Para SD2, SFT, SB1, SF3 e SF2 o cadastro continua permitido, e o `validValues` grava o valor do SAP (`DHLIp040Sap.prw:349-361`). Contradiz a decisão central. O bloqueio é recomendado em `Ajustes_Finais_RTC_SCJ_AG2.md` (seção 2, item 2), mas não foi feito |
| 4 | 🟡 | Código | **A ligação entre os itens do SAP e os itens da nota é frágil.** Na RCO, o `D2_ITEM` é sequencial: "01", "02"... (`PrcNfRco.prw:394-396`). A conferência (`PrcGrvRco.prw:428`) compara esse número com a linha do SAP (`ZB_LINITEM`). Hoje funciona porque o `validValues` usa a mesma regra. Seria mais seguro comparar pelo `D2_ITEMORI`, que recebe exatamente a linha do SAP (`PrcNfRco.prw`, `mountDetails`) |
| 5 | 🟡 | Código | **A base total de IBS/CBS (`vBCIBSCBS`) do IP140 é recalculada em vez de lida do XML** (`ProcRCOMsa.prw:5207`). A soma considera só os CSTs do `MV_CSTGXML` (`000/200/210/220/510/550/830/222`), que não incluem 010, 011, 221 e 515 (confirmar na tabela de CST da NT). O mais seguro é ler o total do XML autorizado; a linha que fazia isso está comentada (`ProcRCOMsa.prw:5251`). Relacionado à questão 7 do `Questoes_Fiscais_NFe_2027.md` |
| 6 | 🟡 | Fiscal | **A auditoria do retorno simbólico pode dar falso alarme.** Se o fiscal definir o retorno como não incidência e o motor de tributos não gerar registro na F2D, o `audRtcRet` (`PrcNfRet.prw:419`) avisa "nenhum item com IBS/CBS" em toda nota. Ajustar a mensagem depois da decisão do fiscal |
| 7 | 🔵 | Código | **As alíquotas do SAP são guardadas com 2 casas** (`SAPIP040.prw:596`, `getItRate`; campo 5,2), e a NT usa 4. Uma alíquota como 0,035% (IBS UF de 2027 com redução de 30%) perde precisão. O efeito fica só na mensagem do log |
| 8 | 🔵 | Erro antigo | **Erro de execução no IP140 com nota referenciada antiga.** Em `ProcRCOMsa.prw:5770`, `5801` e `5803` o código lê `_Mod:text:text` e `_CPF:text:text`. Quebra quando a nota referencia NF modelo 1/1A ou NF de produtor rural. Parece anterior à reforma (não conferido no backup) |

---

## 4. Pendências do plano que continuam valendo

| # | Pendência | Responsável | Origem |
|---|---|---|---|
| 1 | Compilar o pacote inteiro. O `PrcGrvRco.prw` antes do `PrcNfRet.prw` (contém a `U_RtcF2DNf`). O `DHLRtcTagAudit.tlpp` é obrigatório | Desenvolvimento | `Ajustes_Finais_RTC_SCJ_AG2.md` 3.1 |
| 2 | Conferir `ZZ_TRIBSUF`, `ZZ_TRIBSMU` e `ZZ_TRIBCBS` contra o cadastro de tributos do ambiente. Se estiverem errados, todo item aparece como divergente no log | Fiscal / Desenvolvimento | `Ajustes_RTC_IBS_CBS_IS_...md` 5 |
| 3 | Se `ZZ_TRIBICM` já existir como `ICM`, trocar para `ICMS` | Desenvolvimento | `Dicionario_RTC_Lotes1a4.md` 4 |
| 4 | `ProcMsaNFe.prw` e `nfesefaz.prw` (fora desta pasta): maior risco de rejeição na SEFAZ | Desenvolvimento | `Ajustes_Finais_RTC_SCJ_AG2.md` 1 |
| 5 | Layout do IP050 e envio de IS e cClassTrib no IP_040 | SAP | `Ajustes_Finais_RTC_SCJ_AG2.md` 3.5 |
| 6 | Questões 17 e 18, TES e cClassTrib do retorno simbólico | Fiscal | `Questoes_Fiscais_NFe_2027.md` |

---

## 5. Perguntas novas para o fiscal

| # | Pergunta | Ponto |
|---|---|---|
| 1 | A NF RCO tem tributação própria de IBS/CBS ou é não incidência, já que o tributo sai na NF de venda da SC Johnson? Qual cClassTrib usar? | 3.1 |
| 2 | Nas vendas para a ZFM a partir de 2027, qual cClassTrib e qual tratamento de CBS/IBS a TES da RCO deve ter? | 3.2 |
| 3 | O retorno simbólico deve gerar registro de IBS/CBS na F2D (com CST de não incidência) ou nenhum registro? | 3.6 |

---

## 6. Correções propostas (não implementadas)

| # | Fonte | O que fazer | Ponto |
|---|---|---|---|
| 1 | `CadDePara.prw` | Bloquear de/para de IBS/CBS (`FIELDS_IBSCBS`) para qualquer tabela de destino | 3.3 |
| 2 | `PrcGrvRco.prw` (`U_RtcF2DNf` e `confIbsCbs`) | Retornar o `D2_ITEMORI` e usar `D2_COD` + `D2_ITEMORI` como chave de comparação com a SZB | 3.4 |
| 3 | `ProcRCOMsa.prw` | Ler o `vBCIBSCBS` do total do XML autorizado em vez de somar por lista de CST | 3.5 |
| 4 | `PrcNfRet.prw` | Ajustar a mensagem do `audRtcRet` conforme a resposta do fiscal sobre o retorno simbólico | 3.6 |
| 5 | `ProcRCOMsa.prw` | Corrigir `_Mod:text:text` e `_CPF:text:text` para `_Mod:text` e `_CPF:text` | 3.8 |

Todas as correções devem ser feitas com backup do original, em CP-1252, e seguir as regras SonarQube do projeto.
