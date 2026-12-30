#include 'totvs.ch'
#include 'safx3007.ch'
#include 'safxrtc.ch'
#include 'safx.ch'
#include 'dhl.ch'

/*/{Protheus.doc} DHLSafx3007

Regras e montagem da linha do cabecalho do documento fiscal para a interface
SAFX3007 (Reforma Tributaria), conforme o leiaute oficial v4 de 151 posicoes.

A SAFX3007 e COMPLEMENTO da SAFX07: as posicoes 1 a 11 sao a chave de ligacao
com ela - inclusive a DATA_FISCAL na posicao 3, calculada pela mesma regra que
a SAFX08 ja usa (DHLSafx08.prw:222) - e todo o restante do leiaute e
exclusivamente Reforma Tributaria. Valor da nota, CFOP, chave da NF-e,
situacao, UF, municipio, frete, seguro e desconto NAO existem neste leiaute e
continuam saindo pela SAFX07.

A classe NAO calcula tributo: le o que o Configurador de Tributos registrou,
ja pre-agregado pela DHLSafxRtc e totalizado pelo driver.

Origem dos dados:
  ::oHeaderSql - cursor de cabecalho (SF3 agregada + SA1/SA2)
  ::oDetailSql - cursor de itens (SFT + SB1 + tributos), no primeiro item
  ::aTotRtc    - totais do documento no formato {valor, nome de coluna}

Leiaute v4 - as 21 posicoes incluidas (131 a 151) entram todas em
notFieldRequired(): nenhuma delas tem origem na F2D/CJ3. As 130 posicoes
anteriores nao mudaram de posicao, nome nem tamanho, portanto o arquivo gerado
para elas e identico ao da versao anterior.

@type  class
@author Pablo Regis
@since 23/11/2026
@history 18/12/2026, Pablo Regis, correcoes da validacao de 15/12/2026: a
         posicao 107 (CHAVE_DFE_REF) passou a sair preenchida e a posicao 130
         deixou de somar os tributos incondicionalmente (RTC_PAR_TOTNOTA). As
         posicoes 37, 38, 39 e 109 foram corrigidas na origem - ver
         SAFX3007MSDW:totRtc() e DHLSafxRtc:qryTribItens()
/*/
user function _Safx3007;return

class DHLSafx3007 from DHLSafx

	data aTotRtc    as Array
	data cType      as String
	data cTpMovto   as String
	data cIndFisJur as String
	data cCodFisJur as String
	data cCodEstab  as String
	data cTotNota   as String
	data dDtFiscal  as Date

	method newDHLSafx3007() constructor

	method addLine()
	method notFieldRequired()

	method setTotRtc(aTotRtc)
	method getTotRtc()

	method getTpMovto()
	method getIndFisJur()
	method getCodFisJur()
	method getCodEstab()
	method getDtFiscal()

	method getCab(cField)
	method getIten(cField)
	method getTot(cField)
	method getPartic(cFldSA1,cFldSA2)

	method cstComum()
	method baseComum()
	method finalidade(cTipoDoc)

endclass

//-----------------------------------------------------------------
method newDHLSafx3007() class DHLSafx3007

	::aTotRtc    := {}
	::cType      := ""
	::cTpMovto   := ""
	::cIndFisJur := ""
	::cCodFisJur := ""
	::cCodEstab  := ""
	::dDtFiscal  := stod("")

	// lido no construtor de proposito: o driver instancia a classe uma unica
	// vez por execucao, entao o parametro nao e lido dentro do laco de
	// documentos
	::cTotNota   := AllTrim(GetNewPar(RTC_PAR_TOTNOTA, RTC_DEF_TOTNOTA))

return self

method setTotRtc(aTotRtc) class DHLSafx3007
	::aTotRtc := aTotRtc
return

method getTotRtc() class DHLSafx3007
return ::aTotRtc

method getTpMovto() class DHLSafx3007
return ::cTpMovto

method getIndFisJur() class DHLSafx3007
return ::cIndFisJur

method getCodFisJur() class DHLSafx3007
return ::cCodFisJur

method getCodEstab() class DHLSafx3007
return ::cCodEstab

method getDtFiscal() class DHLSafx3007
return ::dDtFiscal

/*/{Protheus.doc} getCab
Valor de um campo do cursor de cabecalho.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cField, character, nome da coluna
@return variant, valor da coluna
/*/
method getCab(cField) class DHLSafx3007
return ::oHeaderSql:getValue(cField)

/*/{Protheus.doc} getIten
Valor de um campo do cursor de itens, na posicao corrente (o driver mantem o
cursor no primeiro item quando monta o cabecalho).

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cField, character, nome da coluna
@return variant, valor da coluna
/*/
method getIten(cField) class DHLSafx3007
return ::oDetailSql:getValue(cField)

/*/{Protheus.doc} getTot
Valor totalizado do documento.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cField, character, nome da coluna de total
@return variant, valor totalizado
/*/
method getTot(cField) class DHLSafx3007
return ::getFieldValue(cField, ::aTotRtc)

/*/{Protheus.doc} getPartic
Valor do participante do documento, escolhendo a coluna da SA1 (cliente) ou
da SA2 (fornecedor) conforme o indicador resolvido por
DHLSafx:indFisJurPorTipo(). O cursor traz as duas tabelas por LEFT JOIN, de
modo que a nota de credito/debito nao fica sem participante.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cFldSA1, character, coluna da SA1
@param  cFldSA2, character, coluna da SA2
@return variant, valor do participante
/*/
method getPartic(cFldSA1,cFldSA2) class DHLSafx3007

	local xValue := ""

	if ::cIndFisJur == "1"
		xValue := ::getCab(cFldSA2)
	else
		xValue := ::getCab(cFldSA1)
	endIf

return xValue

/*/{Protheus.doc} cstComum
CST unico de IBS e CBS (posicao 37 do leiaute oficial).

A DHLSafxRtc devolve o CST por sigla de tributo, porque e assim que a CJ3
grava. O leiaute, porem, tem UM campo para os tres. Quando os CSTs das siglas
divergem o campo sai em branco, pela mesma razao ja aplicada ao documento: a
informacao correta e a do item (SAFX3008) e o cabecalho nao pode afirmar um
CST que nao vale para a nota inteira.

A partir de 18/12/2026 as tres colunas de total chegam aqui ja resolvidas por
DHLSafxRtc:cstEfetivo() item a item, e a divergencia ENTRE ITENS e tratada pelo
driver (SAFX3007MSDW:totRtc), que deixa as colunas em branco quando os itens
nao concordam. Este metodo continua existindo como ultima guarda.

@type   method
@author Pablo Regis
@since  11/12/2026
@return character, CST de IBS/CBS
/*/
method cstComum() class DHLSafx3007

	local aCst  := {}
	local cCst  := ""
	local cVal  := ""
	local nI    := 0

	aCst := { ::getTot(RTC_COL_CST_UF), ::getTot(RTC_COL_CST_MU), ::getTot(RTC_COL_CST_CB) }

	for nI := 1 to Len(aCst)
		cVal := AllTrim(aCst[nI])
		if Empty(cVal)
			loop
		endIf
		if Empty(cCst)
			cCst := cVal
		elseIf cCst != cVal
			cCst := ""
			exit
		endIf
	next nI

return cCst

/*/{Protheus.doc} baseComum
Base de calculo unica de IBS e CBS (posicao 39 do leiaute oficial).

As bases por sigla NAO se somam: IBS da UF, IBS do Municipio e CBS incidem
sobre a mesma base. Vale a primeira base com conteudo.

@type   method
@author Pablo Regis
@since  11/12/2026
@return numeric, base de calculo de IBS/CBS
/*/
method baseComum() class DHLSafx3007

	local aBase := {}
	local nBase := 0
	local nI    := 0

	aBase := { ::getTot(RTC_COL_BAS_UF), ::getTot(RTC_COL_BAS_MU), ::getTot(RTC_COL_BAS_CB) }

	for nI := 1 to Len(aBase)
		if aBase[nI] != 0
			nBase := aBase[nI]
			exit
		endIf
	next nI

return nBase

/*/{Protheus.doc} finalidade
Finalidade da emissao da NF-e (posicao 15 do leiaute oficial).

Dominio do manual: 1 normal, 2 complementar, 3 ajuste, 4 devolucao, 5 nota de
credito, 6 nota de debito. Complementar e ajuste nao tem origem identificada
na SF3 e por isso nao sao emitidos - a devolucao sai do mesmo F3_TIPO que a
SAFX07 ja usa para classificar movimento de devolucao.

@type   method
@author Pablo Regis
@since  11/12/2026
@param  cTipoDoc, character, F3_TIPO do documento
@return character, finalidade da emissao
/*/
method finalidade(cTipoDoc) class DHLSafx3007

	local cFin := SAFX3007_FIN_NORMAL
	local cTipo := AllTrim(cTipoDoc)

	if cTipo == RTC_TPDOC_CREDITO
		cFin := SAFX3007_FIN_CREDITO
	elseIf cTipo == RTC_TPDOC_DEBITO
		cFin := SAFX3007_FIN_DEBITO
	elseIf cTipo $ "D|B"
		cFin := SAFX3007_FIN_DEVOLUCAO
	endIf

return cFin

/*/{Protheus.doc} addLine
Monta a linha do cabecalho conforme o leiaute oficial de safx3007.ch.

@type   method
@author Pablo Regis
@since  23/11/2026
/*/
method addLine() class DHLSafx3007

	local cDoc      := ""
	local cSer      := ""
	local cCod      := ""
	local cLoja     := ""
	local cTipoDoc  := ""
	local nBcIbsCbs := 0
	local nTotIbs   := 0
	local nTotTrib  := 0
	local nTotNota  := 0

	if Empty(::aFields)
		return
	endIf

	cDoc     := AllTrim(::getCab("F3_NFISCAL"))
	cSer     := AllTrim(::getCab("F3_SERIE"))
	cCod     := AllTrim(::getCab("F3_CLIEFOR"))
	cLoja    := AllTrim(::getCab("F3_LOJA"))
	cTipoDoc := ::getCab("F3_TIPO")

	::cType      := ::getCab("ENT_SAI")
	::cIndFisJur := ::indFisJurPorTipo(::cType, cTipoDoc)
	::cCodEstab  := AllTrim(GetNewPar("ZZ_CDEMPDW", FwCodEmp()))
	::cCodFisJur := ::cCodEstab + cCod + cLoja

	// Data da escrita fiscal (posicao 3): entrada usa a data de
	// saida/recebimento e saida usa a data de emissao - exatamente o que o
	// manual descreve e o que a SAFX08 ja faz (DHLSafx08.prw:222).
	if ::cType == "1"
		::dDtFiscal := ::getCab("F3_ENTRADA")
	else
		::dDtFiscal := ::getCab("F3_EMISSAO")
	endIf

	// tipo de movimento: a query devolve a regra binaria historica e o metodo
	// da classe base aplica a matriz de credito/debito do fiscal (anexo 8)
	::cTpMovto := ::tpMovtoFiscal(::cType, cTipoDoc, ::getCab("TIPO_MOV"),;
	                              cDoc, cSer, cCod, cLoja)

	nBcIbsCbs := ::baseComum()
	nTotIbs   := ::getTot(RTC_COL_VLR_UF) + ::getTot(RTC_COL_VLR_MU)
	nTotTrib  := nTotIbs + ::getTot(RTC_COL_VLR_CB) + ::getTot(RTC_COL_VLR_IS)

	// Valor total da nota COM IBS/CBS/IS (posicao 130). O manual pede "o valor
	// total da Nota com IBS / CBS / IS", e o valor contabil do livro
	// (F3_VALCONT) hoje nao contem os tributos da Reforma - dai a soma.
	//
	// PEND-18 - a composicao passou a depender de RTC_PAR_TOTNOTA porque a soma
	// incondicional conta os tributos DUAS vezes no dia em que o F3_VALCONT
	// passar a inclui-los (por exemplo, se o IBS/CBS que vai para vOutro
	// tambem for levado ao valor contabil). O default mantem o comportamento
	// anterior; a area fiscal muda o parametro sem recompilar.
	nTotNota  := ::getCab("F3_VALCONT")

	if ::cTotNota == RTC_TOTNOTA_SOMA
		nTotNota += nTotTrib
	endIf

	if ::cType == "1"
		::addField(F3007_MOVTO_E_S, SAFX_DOCUMENTO_ENTRADA)
	else
		::addField(F3007_MOVTO_E_S, SAFX_DOCUMENTO_SAIDA)
	endIf

	::addField(F3007_COD_EMPRESA                     , "SOL")
	::addField(F3007_COD_ESTAB                       , ::cCodEstab)
	::addField(F3007_DATA_FISCAL                     , ::dDtFiscal)
	::addField(F3007_NORM_DEV                        , ::cTpMovto)
	::addField(F3007_COD_DOCTO                       , "NFE")
	::addField(F3007_IND_FIS_JUR                     , ::getPartic("A1_ZZINDDW", "A2_ZZINDDW"))
	::addField(F3007_COD_FIS_JUR                     , ::cCodFisJur)
	::addField(F3007_NUM_DOCFIS                      , cDoc)
	::addField(F3007_SERIE_DOCFIS                    , cSer)
	::addField(F3007_TIPO_CHAVE_DFE                  , SAFX3007_TPCHV_NFE)
	::addField(F3007_FINALIDADE_EMISSAO_NFE          , ::finalidade(cTipoDoc))
	::addField(F3007_CST_IS                          , ::getTot(RTC_COL_CST_IS))
	::addField(F3007_CCLASS_IS                       , ::getTot(RTC_COL_CLS_IS))
	::addField(F3007_BC_IS                           , ::getTot(RTC_COL_BAS_IS)                  , .F.)
	::addField(F3007_ALIQ_IS                         , ::getTot(RTC_COL_ALQ_IS)                  , .F.)
	::addField(F3007_VLR_IS                          , ::getTot(RTC_COL_VLR_IS)                  , .F.)
	::addField(F3007_CST_IBS_CBS                     , ::cstComum())
	::addField(F3007_CCLASS_IBS_CBS                  , ::getTot(RTC_COL_CLS_IC))
	::addField(F3007_BC_IBS_CBS                      , nBcIbsCbs                                 , .F.)
	::addField(F3007_ALIQ_IBS_UF                     , ::getTot(RTC_COL_ALQ_UF)                  , .F.)
	::addField(F3007_VLR_IBS_UF                      , ::getTot(RTC_COL_VLR_UF)                  , .F.)
	::addField(F3007_ALIQ_IBS_MUN                    , ::getTot(RTC_COL_ALQ_MU)                  , .F.)
	::addField(F3007_VLR_IBS_MUN                     , ::getTot(RTC_COL_VLR_MU)                  , .F.)
	::addField(F3007_ALIQ_CBS                        , ::getTot(RTC_COL_ALQ_CB)                  , .F.)
	::addField(F3007_VLR_CBS                         , ::getTot(RTC_COL_VLR_CB)                  , .F.)
	::addField(F3007_VLR_TOT_IS                      , ::getTot(RTC_COL_VLR_IS)                  , .F.)
	::addField(F3007_VLR_TOT_BC_IBS_CBS              , nBcIbsCbs                                 , .F.)
	::addField(F3007_VLR_TOT_IBS_UF                  , ::getTot(RTC_COL_VLR_UF)                  , .F.)
	::addField(F3007_VLR_TOT_IBS_MUN                 , ::getTot(RTC_COL_VLR_MU)                  , .F.)
	::addField(F3007_VLR_TOT_IBS                     , nTotIbs                                   , .F.)
	::addField(F3007_VLR_TOT_CBS                     , ::getTot(RTC_COL_VLR_CB)                  , .F.)
	::addField(F3007_VLR_TOT_NF_IBS_CBS_IS           , nTotNota                                  , .F.)

	// Posicao 107 - chave de acesso do DF-e referenciado. Encerra a PEND-02: a
	// chave nao esta na SF3, mas o documento de origem esta na SFT (FT_NFORI /
	// FT_SERORI) e leva ao SF2/SF1 que guarda a chave - mesma regra do
	// DHLSafx116:getChvRef(). O driver ja resolve a chave por item e so entrega
	// aqui quando todos os itens referenciam o MESMO documento; referenciando
	// documentos diferentes o campo sai em branco, porque o cabecalho tem uma
	// unica chave e a informacao por item esta na SAFX3008 (posicao 104).
	::addField(F3007_CHAVE_DFE_REF                   , ::getTot(RTC_COL_CHVREF))

	::notFieldRequired()

return

/*/{Protheus.doc} notFieldRequired
Posicoes do leiaute oficial que esta rotina nao tem como preencher hoje, com o
motivo de cada grupo. Toda posicao tem de ser preenchida: sem isso
MsafDWFile:write() concatena um nil e derruba o processamento no meio do
arquivo.

Campo de valor e de percentual sai ZERO (lFormatZero = .F.); campo de codigo
e de indicador sai com o marcador de nulo. Nenhum valor e estimado.

A origem de todos eles e a mesma: a F2D entrega base, aliquota, valor, CST e
classificacao tributaria - e nada mais. Diferimento, reducao, credito
presumido, tributacao regular, monofasia e compras governamentais nao tem
campo correspondente no Configurador de Tributos. A decisao de nao buscar
essas informacoes em outra origem e do projeto, registrada em
plan/conformidade-leiaute-safx3007-3008-1.md.

@type   method
@author Pablo Regis
@since  23/11/2026
/*/
method notFieldRequired() class DHLSafx3007

	// PEND-03 - Subserie: a SAFX07 tambem exporta em branco.
	::addField(F3007_SUB_SERIE_DOCFIS                , " ")

	// PEND-06 - Municipio do fato gerador: o manual pede o municipio de consumo e
	// somente quando indPres = 5 sem endereco de destinatario nem local de
	// entrega. A SF3 nao guarda indPres.
	::addField(F3007_COD_MUN_FT_GER_IBS_CBS          , " ")

	// PEND-07 - Descricao da chave DF-e: o manual restringe ao tipo de chave 9 (Outro)
	// e a interface exporta modelo 55, tipo 2.
	::addField(F3007_DESC_CHAVE_DFE                  , " ")

	// PEND-08 - Finalidade de NFS-e: a interface nao exporta servico.
	::addField(F3007_FINALIDADE_EMISSAO_NFSE         , " ")

	// PEND-09 - Tipo de nota de debito e de credito: as tabelas de dominio do manual
	// (transferencia de creditos, anulacao, multa e juros, sucessao, ZFM) nao
	// tem correspondencia cadastrada no projeto. Depende de definicao fiscal.
	// A v4 ampliou os dois dominios - ver safx3007.ch - mas sem origem no ERP
	// o campo continua em branco.
	::addField(F3007_TIPO_NF_DEBITO                  , " ")
	::addField(F3007_TIPO_NF_CREDITO                 , " ")

	// PEND-10 - Indicadores da operacao - consumidor final, uso e consumo pessoal,
	// fornecimento, destinatario de servico, presenca do comprador,
	// intermediador, compra governamental, tipo de operacao e de ente
	// governamental. Nenhum tem origem na SF3.
	::addField(F3007_IND_OPER_FINAL                  , " ")
	::addField(F3007_IND_OPER_USO_CONS_PESSOAL       , " ")
	::addField(F3007_IND_OPER_FORNECIMENTO           , " ")
	::addField(F3007_IND_DESTINATARIO_SERVICO        , " ")
	::addField(F3007_IND_COMPRA_MOMENTO_OPER         , " ")
	::addField(F3007_IND_INTERM                      , " ")
	::addField(F3007_IND_COMPRA_GOVERN               , " ")
	::addField(F3007_TIPO_OPERACAO                   , " ")
	::addField(F3007_TIPO_ENTE_GOVERN                , " ")

	// PEND-11 - Reducao de aliquota em compra governamental.
	::addField(F3007_PERC_RED_ALIQ_COMPRA_GOVERN     , 0, .F.)

	// PEND-12 - Aliquota especifica por unidade de medida do Imposto Seletivo (ad rem).
	::addField(F3007_ALIQ_ESP_UNID_MED_APR_IS        , 0, .F.)

	// PEND-12 - Unidade de medida tributavel e quantidade tributavel do IS.
	::addField(F3007_UNID_MED_TRIBUT_IS              , " ")
	::addField(F3007_QTD_TRIB_IS                     , 0, .F.)

	// PEND-13 - Valor monetario do documento referenciado nao incluido no IBS/CBS.
	::addField(F3007_VLR_MON_DOCREF_N_INC_IBS_CBS    , 0, .F.)

	// PEND-01 - Diferimento, tributo devolvido, reducao de aliquota e aliquota efetiva do
	// IBS da UF: a F2D traz base, aliquota e valor; nao traz esses campos.
	::addField(F3007_PERC_DIF_IBS_UF                 , 0, .F.)
	::addField(F3007_VLR_DIF_IBS_UF                  , 0, .F.)
	::addField(F3007_VLR_TRIB_DEV_IBS_UF             , 0, .F.)
	::addField(F3007_PERC_RED_ALIQ_IBS_UF            , 0, .F.)
	::addField(F3007_ALIQ_EFET_IBS_UF                , 0, .F.)

	// PEND-01 - Mesmos campos no IBS do Municipio, mais o valor bruto da operacao.
	::addField(F3007_PERC_DIF_IBS_MUN                , 0, .F.)
	::addField(F3007_VLR_DIF_IBS_MUN                 , 0, .F.)
	::addField(F3007_VLR_BRUTO_IBS_MUN               , 0, .F.)
	::addField(F3007_VLR_TRIB_DEV_IBS_MUN            , 0, .F.)
	::addField(F3007_PERC_RED_ALIQ_IBS_MUN           , 0, .F.)
	::addField(F3007_ALIQ_EFET_IBS_MUN               , 0, .F.)

	// PEND-01 - Mesmos campos na CBS.
	::addField(F3007_PERC_DIF_CBS                    , 0, .F.)
	::addField(F3007_VLR_DIF_CBS                     , 0, .F.)
	::addField(F3007_VLR_BRUTO_CBS                   , 0, .F.)
	::addField(F3007_VLR_TRIB_DEV_CBS                , 0, .F.)
	::addField(F3007_PERC_RED_ALIQ_CBS               , 0, .F.)
	::addField(F3007_ALIQ_EFET_CBS                   , 0, .F.)

	// PEND-14 - Tributacao regular: CST, classificacao, aliquotas e valores que o
	// documento teria sem o beneficio. A F2D grava o tributo apurado, nao o
	// contrafactual.
	::addField(F3007_CST_TRIB_REG_IBS_CBS            , " ")
	::addField(F3007_CCLASS_TRIB_REG_IBS_CBS         , " ")
	::addField(F3007_ALIQ_IBS_TRIB_REG_UF            , 0, .F.)
	::addField(F3007_VLR_TRIB_REG_TRIB_IBS_UF        , 0, .F.)
	::addField(F3007_ALIQ_TRIB_REG_IBS_MUN           , 0, .F.)
	::addField(F3007_VLR_TRIB_REG_TRIB_IBS_MUN       , 0, .F.)
	::addField(F3007_ALIQ_TRIB_REG_CBS               , 0, .F.)
	::addField(F3007_VLR_TRIB_REG_TRIB_CBS           , 0, .F.)

	// PEND-15 - Credito presumido de IBS e de CBS, com classificacao, percentual,
	// aliquota, valor e valor em condicao suspensiva.
	::addField(F3007_CCLASS_CRED_PRES_IBS            , " ")
	::addField(F3007_CCLASS_CRED_PRES_CBS            , " ")
	::addField(F3007_PERC_CRED_PRES_IBS              , 0, .F.)
	::addField(F3007_ALIQ_CRED_PRES_IBS              , 0, .F.)
	::addField(F3007_VLR_CRED_PRES_IBS               , 0, .F.)
	::addField(F3007_VLR_CRED_PRES_C_SUS_IBS         , 0, .F.)
	::addField(F3007_PERC_CRED_PRES_CBS              , 0, .F.)
	::addField(F3007_ALIQ_CRED_PRES_CBS              , 0, .F.)
	::addField(F3007_VLR_CRED_PRES_CBS               , 0, .F.)
	::addField(F3007_VLR_CRED_PRES_C_SUS_CBS         , 0, .F.)

	// PEND-16 - Monofasia AD REM: quantidade tributada, aliquotas ad rem, valores,
	// retencao, retido anteriormente e diferimento monofasico.
	::addField(F3007_QTD_TRIB_MONO_IBS_CBS           , 0, .F.)
	::addField(F3007_ALIQ_AD_REM_IBS                 , 0, .F.)
	::addField(F3007_ALIQ_AD_REM_CBS                 , 0, .F.)
	::addField(F3007_VLR_MONO_IBS                    , 0, .F.)
	::addField(F3007_VLR_MONO_CBS                    , 0, .F.)
	::addField(F3007_QTD_TRIB_RET_MONO_IBS_CBS       , 0, .F.)
	::addField(F3007_ALIQ_AD_REM_RET_IBS             , 0, .F.)
	::addField(F3007_VLR_MONO_RET_IBS                , 0, .F.)
	::addField(F3007_ALIQ_AD_REM_RET_CBS             , 0, .F.)
	::addField(F3007_VLR_MONO_RET_CBS                , 0, .F.)
	::addField(F3007_QTD_TRIB_RET_ANT_IBS_CBS        , 0, .F.)
	::addField(F3007_ALIQ_AD_REM_RET_ANT_IBS         , 0, .F.)
	::addField(F3007_VLR_RET_ANT_IBS                 , 0, .F.)
	::addField(F3007_ALIQ_AD_REM_RET_ANT_CBS         , 0, .F.)
	::addField(F3007_VLR_RET_ANT_CBS                 , 0, .F.)
	::addField(F3007_PERC_DIF_MONO_IBS               , 0, .F.)
	::addField(F3007_VLR_MONO_DIF_IBS                , 0, .F.)
	::addField(F3007_PERC_DIF_MONO_CBS               , 0, .F.)
	::addField(F3007_VLR_MONO_DIF_CBS                , 0, .F.)

	// PEND-11 - Compras governamentais: aliquotas e valores de IBS UF, IBS Municipio e
	// CBS.
	::addField(F3007_ALIQ_IBS_UF_COMPRA_GOVERN       , 0, .F.)
	::addField(F3007_VLR_IBS_UF_COMPRA_GOVERN        , 0, .F.)
	::addField(F3007_ALIQ_IBS_MUN_COMPRA_GOVERN      , 0, .F.)
	::addField(F3007_VLR_IBS_MUN_COMPRA_GOVERN       , 0, .F.)
	::addField(F3007_ALIQ_CBS_COMPRA_GOVERN          , 0, .F.)
	::addField(F3007_VLR_CBS_COMPRA_GOVERN           , 0, .F.)

	// PEND-02 ENCERRADA em 18/12/2026 - a chave do DF-e referenciado (posicao
	// 107) passou a ser preenchida em addLine(), pela mesma regra que o
	// DHLSafx116 ja usa. Nao entra mais aqui.

	// PEND-01 - Totais de diferimento e de devolucao do IBS da UF.
	::addField(F3007_VLR_TOT_DIF_IBS_UF              , 0, .F.)
	::addField(F3007_VLR_TOT_DEV_TRIB_IBS_UF         , 0, .F.)

	// PEND-01 - Totais de diferimento e de devolucao do IBS do Municipio.
	::addField(F3007_VLR_TOT_DIF_IBS_MUN             , 0, .F.)
	::addField(F3007_VLR_TOT_DEV_TRIB_IBS_MUN        , 0, .F.)

	// PEND-15 - Totais de credito presumido e de diferimento, IBS e CBS.
	::addField(F3007_VLR_TOT_CRED_PRES_IBS           , 0, .F.)
	::addField(F3007_VLR_TOT_CRED_PRES_C_SUS_IBS     , 0, .F.)
	::addField(F3007_VLR_TOT_CRED_PRES_CBS           , 0, .F.)
	::addField(F3007_VLR_TOT_CRED_PRES_C_SUS_CBS     , 0, .F.)
	::addField(F3007_VLR_TOT_DIF_CBS                 , 0, .F.)
	::addField(F3007_VLR_TOT_DEV_TRIB_CBS            , 0, .F.)

	// PEND-16 - Totais da monofasia.
	::addField(F3007_TOT_MONO_IBS                    , 0, .F.)
	::addField(F3007_TOT_MONO_CBS                    , 0, .F.)
	::addField(F3007_TOT_MONO_RET_IBS                , 0, .F.)
	::addField(F3007_TOT_MONO_RET_CBS                , 0, .F.)
	::addField(F3007_TOT_MONO_RET_ANT_IBS            , 0, .F.)
	::addField(F3007_TOT_MONO_RET_ANT_CBS            , 0, .F.)

	// ---------------------------------------------------------------------
	// Posicoes 131 a 151 - incluidas pelo leiaute v4
	// ---------------------------------------------------------------------

	// PEND-19 - Campos reservados (FLEXFIELD, posicoes 131 a 138): o manual os
	// define como de uso exclusivo do cliente em processo customizado e nao
	// atribui conteudo a nenhum deles. Saem vazios ate que a area fiscal
	// defina, se for o caso, o que cada um deve transportar.
	::addField(F3007_DSC_RESERVADO1                  , " ")
	::addField(F3007_DSC_RESERVADO2                  , " ")
	::addField(F3007_DSC_RESERVADO3                  , " ")
	::addField(F3007_DSC_RESERVADO4                  , " ")
	::addField(F3007_DSC_RESERVADO5                  , " ")
	::addField(F3007_DSC_RESERVADO6                  , 0, .F.)
	::addField(F3007_DSC_RESERVADO7                  , 0, .F.)
	::addField(F3007_DSC_RESERVADO8                  , 0, .F.)

	// PEND-20 - Tipo de pagamento antecipado (posicao 139): classifica a operacao
	// como de prestacao continuada ou nao. A SF3 nao distingue prestacao
	// continuada, e o indicador nao existe no Configurador de Tributos.
	::addField(F3007_TIPO_PAG_ANT                    , " ")

	// PEND-21 - Estorno de IBS e de CBS (posicoes 140 e 141): a F2D registra o
	// tributo apurado; estorno e evento posterior, sem campo correspondente no
	// Configurador. Nao ha como derivar o valor sem estimar.
	::addField(F3007_VLR_TOT_IBS_ESTORNADO           , 0, .F.)
	::addField(F3007_VLR_TOT_CBS_ESTORNADO           , 0, .F.)

	// PEND-22 - Chave de acesso da NFS-e (posicao 142): a interface exporta
	// documento modelo 55 (NF-e), nao NFS-e. Mesma razao do PEND-08.
	::addField(F3007_CHAVE_NFSE                      , " ")

	// PEND-23 - Monofasia AD VALOREM (posicoes 143 a 151): variante percentual da
	// monofasia, incluida pela release 326.0.0. Vale aqui a mesma ausencia de
	// origem do bloco ad rem (PEND-16) - a F2D nao marca item sujeito a
	// monofasia nem guarda aliquota ad valorem monofasica.
	::addField(F3007_VLR_BC_MONO_IBS_CBS             , 0, .F.)
	::addField(F3007_ALIQ_AD_VAL_MONO_IBS_UF         , 0, .F.)
	::addField(F3007_VLR_MONO_IBS_UF                 , 0, .F.)
	::addField(F3007_ALIQ_AD_VAL_MONO_IBS_MUN        , 0, .F.)
	::addField(F3007_VLR_MONO_IBS_MUN                , 0, .F.)
	::addField(F3007_ALIQ_AD_VAL_MONO_CBS            , 0, .F.)
	::addField(F3007_VLR_BC_RET_MONO_IBS_CBS         , 0, .F.)
	::addField(F3007_ALIQ_AD_VAL_RET_IBS             , 0, .F.)
	::addField(F3007_ALIQ_AD_VAL_RET_CBS             , 0, .F.)

return
