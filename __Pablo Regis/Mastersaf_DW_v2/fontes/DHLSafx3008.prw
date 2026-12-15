#include 'totvs.ch'
#include 'safx3008.ch'
#include 'safxrtc.ch'
#include 'safx.ch'
#include 'dhl.ch'

/*/{Protheus.doc} DHLSafx3008

Regras e montagem da linha de item para a interface SAFX3008 (Reforma
Tributaria), conforme o leiaute oficial v4 de 125 posicoes.

A SAFX3008 e COMPLEMENTO da SAFX08: as posicoes 1 a 18 sao a chave de ligacao
com ela, identica a dela, e o restante e exclusivamente Reforma Tributaria.
Descricao, CFOP, natureza, quantidade, preco unitario, frete, seguro e
desconto do item NAO existem neste leiaute e continuam saindo pela SAFX08.

Le o item do cursor aberto pelo SAFX3007MSDW - SFT, produto e os tributos de
IBS/CBS/IS pre-agregados pela DHLSafxRtc - e o que e do documento chega pelo
contexto aCtx, de modo que cabecalho e item nao se misturem nem sejam
recalculados por item.

A classe NAO calcula tributo: exporta o que o Configurador de Tributos
registrou para aquele item.

Leiaute v4 - 37 posicoes incluidas (89 a 125). Duas delas passaram a ser
EFETIVAMENTE PREENCHIDAS, e nao zeradas: ALIQ_IBS_MUN (107) e VLR_IBS_MUN
(108). O leiaute anterior nao detalhava IBS municipal por item (pendencia
EST-04) e a aliquota e o valor municipais so existiam no cabecalho; a release
326.0.1 incluiu o bloco municipal no item, e a DHLSafxRtc ja entregava os dois
valores por item nas colunas RTC_COL_ALQ_MU e RTC_COL_VLR_MU. Com isso o item
deixa de omitir a competencia municipal e passa a conciliar com o cabecalho.

@type  class
@author Pablo Regis
@since 23/11/2026
/*/
user function _Saf3008;return

class DHLSafx3008 from DHLSafx

	data aCtx as Array

	method newDHLSafx3008() constructor

	method addLine()
	method notFieldRequired()

	method setCtx(aCtx)
	method getCtx()

	method getCab(cField)
	method getIten(cField)
	method getCtxVal(cField)
	method getPartic(cFldSA1,cFldSA2)

	method cstComum()
	method baseComum()
	method itemRef()

endclass

//-----------------------------------------------------------------
method newDHLSafx3008() class DHLSafx3008

	::aCtx := {}

return self

method setCtx(aCtx) class DHLSafx3008
	::aCtx := aCtx
return

method getCtx() class DHLSafx3008
return ::aCtx

/*/{Protheus.doc} getCab
Valor de um campo do cursor de cabecalho.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cField, character, nome da coluna
@return variant, valor da coluna
/*/
method getCab(cField) class DHLSafx3008
return ::oHeaderSql:getValue(cField)

/*/{Protheus.doc} getIten
Valor de um campo do item corrente.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cField, character, nome da coluna
@return variant, valor da coluna
/*/
method getIten(cField) class DHLSafx3008
return ::oDetailSql:getValue(cField)

/*/{Protheus.doc} getCtxVal
Valor do contexto do documento montado pelo SAFX3007MSDW.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cField, character, nome do item de contexto
@return variant, valor do contexto
/*/
method getCtxVal(cField) class DHLSafx3008
return ::getFieldValue(cField, ::aCtx)

/*/{Protheus.doc} getPartic
Valor do participante, escolhendo a coluna da SA1 (cliente) ou da SA2
(fornecedor) conforme o indicador que o cabecalho ja resolveu.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cFldSA1, character, coluna da SA1
@param  cFldSA2, character, coluna da SA2
@return variant, valor do participante
/*/
method getPartic(cFldSA1,cFldSA2) class DHLSafx3008

	local xValue := ""

	if ::getCtxVal("INDFISJUR") == "1"
		xValue := ::getCab(cFldSA2)
	else
		xValue := ::getCab(cFldSA1)
	endIf

return xValue

/*/{Protheus.doc} cstComum
CST unico de IBS e CBS do item (posicao 27 do leiaute oficial).

A DHLSafxRtc devolve o CST por sigla de tributo, porque e assim que a CJ3
grava; o leiaute tem UM campo para os tres. Divergindo entre as siglas o campo
sai em branco - exportar um dos tres seria afirmar um CST que nao vale para o
item.

@type   method
@author Pablo Regis
@since  11/12/2026
@return character, CST de IBS/CBS
/*/
method cstComum() class DHLSafx3008

	local aCst := {}
	local cCst := ""
	local cVal := ""
	local nI   := 0

	aCst := { ::getIten(RTC_COL_CST_UF), ::getIten(RTC_COL_CST_MU), ::getIten(RTC_COL_CST_CB) }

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
Base de calculo unica de IBS e CBS do item (posicao 29 do leiaute oficial).

As bases por sigla NAO se somam: IBS da UF, IBS do Municipio e CBS incidem
sobre a mesma base. Vale a primeira base com conteudo.

@type   method
@author Pablo Regis
@since  11/12/2026
@return numeric, base de calculo de IBS/CBS
/*/
method baseComum() class DHLSafx3008

	local aBase := {}
	local nBase := 0
	local nI    := 0

	aBase := { ::getIten(RTC_COL_BAS_UF), ::getIten(RTC_COL_BAS_MU), ::getIten(RTC_COL_BAS_CB) }

	for nI := 1 to Len(aBase)
		if aBase[nI] != 0
			nBase := aBase[nI]
			exit
		endIf
	next nI

return nBase

/*/{Protheus.doc} itemRef
Numero do item do documento referenciado (posicao 88 do leiaute oficial).

O manual determina informar "1" quando o documento referenciado nao tem item.
Sem documento de origem na SFT o campo sai vazio - nao ha referenciado a
apontar.

@type   method
@author Pablo Regis
@since  11/12/2026
@return character, item do documento referenciado
/*/
method itemRef() class DHLSafx3008

	local cItem := " "
	local cOrig := AllTrim(::getIten("FT_NFORI"))

	if !Empty(cOrig)
		cItem := AllTrim(::getIten("FT_ITEMORI"))
		if Empty(cItem)
			cItem := SAFX3008_ITEM_REF_UNICO
		endIf
	endIf

return cItem

/*/{Protheus.doc} addLine
Monta a linha do item conforme o leiaute oficial de safx3008.ch.

@type   method
@author Pablo Regis
@since  23/11/2026
/*/
method addLine() class DHLSafx3008

	local cItemRef  := ""
	local nBcIbsCbs := 0

	if Empty(::aFields)
		return
	endIf

	cItemRef  := ::itemRef()
	nBcIbsCbs := ::baseComum()

	if ::getCtxVal("CTYPE") == "1"
		::addField(F3008_MOVTO_E_S, SAFX_DOCUMENTO_ENTRADA)
	else
		::addField(F3008_MOVTO_E_S, SAFX_DOCUMENTO_SAIDA)
	endIf

	::addField(F3008_COD_EMPRESA                     , "SOL")
	::addField(F3008_COD_ESTAB                       , ::getCtxVal("CODESTAB"))
	::addField(F3008_DATA_FISCAL                     , ::getCtxVal("DTFISCAL"))
	::addField(F3008_NORM_DEV                        , ::getCtxVal("TPMOVTO"))
	::addField(F3008_COD_DOCTO                       , "NFE")
	::addField(F3008_IND_FIS_JUR                     , ::getPartic("A1_ZZINDDW", "A2_ZZINDDW"))
	::addField(F3008_COD_FIS_JUR                     , ::getCtxVal("CODFISJUR"))
	::addField(F3008_NUM_DOCFIS                      , ::getCab("F3_NFISCAL"))
	::addField(F3008_SERIE_DOCFIS                    , ::getCab("F3_SERIE"))
	::addField(F3008_IND_BEM_PATR                    , SAFX3008_BEM_PRODUTO)
	::addField(F3008_IND_PRODUTO                     , ::getProdType(::getIten("B1_TIPO")))
	::addField(F3008_COD_PRODUTO                     , ::getIten("FT_PRODUTO"))
	::addField(F3008_COD_UND_PADRAO                  , ::getIten("B1_UM"))
	::addField(F3008_NUM_ITEM                        , ::getIten("FT_ITEM"))
	::addField(F3008_CST_IS                          , ::getIten(RTC_COL_CST_IS))
	::addField(F3008_CCLASS_IS                       , ::getIten(RTC_COL_CLS_IS))
	::addField(F3008_BC_IS                           , ::getIten(RTC_COL_BAS_IS)                 , .F.)
	::addField(F3008_ALIQ_IS                         , ::getIten(RTC_COL_ALQ_IS)                 , .F.)
	::addField(F3008_VLR_IS                          , ::getIten(RTC_COL_VLR_IS)                 , .F.)
	::addField(F3008_CST_IBS_CBS                     , ::cstComum())
	::addField(F3008_CCLASS_IBS_CBS                  , ::getIten(RTC_COL_CLS_IC))
	::addField(F3008_BC_IBS_CBS                      , nBcIbsCbs                                 , .F.)
	::addField(F3008_ALIQ_IBS_UF                     , ::getIten(RTC_COL_ALQ_UF)                 , .F.)
	::addField(F3008_VLR_IBS_UF                      , ::getIten(RTC_COL_VLR_UF)                 , .F.)
	::addField(F3008_ALIQ_CBS                        , ::getIten(RTC_COL_ALQ_CB)                 , .F.)
	::addField(F3008_VLR_CBS                         , ::getIten(RTC_COL_VLR_CB)                 , .F.)
	::addField(F3008_VLR_TOT_ITEM                    , ::getIten("FT_TOTAL")                     , .F.)
	::addField(F3008_NUM_ITEM_DOC_REFER              , cItemRef)

	// Posicoes 107 e 108 - IBS de competencia do Municipio, incluidas pela
	// release 326.0.1 (OS MFS-1300521). Encerram a pendencia EST-04: ate o
	// leiaute anterior o municipal nao tinha onde ser gravado no item, e nao
	// por falta de origem. A DHLSafxRtc ja agrega as duas colunas por item,
	// exatamente como faz com a UF e a CBS, logo a aliquota e o valor saem da
	// mesma fonte e conciliam com o total do cabecalho (SAFX3007 posicoes
	// 48, 49 e 115).
	::addField(F3008_ALIQ_IBS_MUN                    , ::getIten(RTC_COL_ALQ_MU)                 , .F.)
	::addField(F3008_VLR_IBS_MUN                     , ::getIten(RTC_COL_VLR_MU)                 , .F.)

	::notFieldRequired()

return

/*/{Protheus.doc} notFieldRequired
Posicoes do leiaute oficial que esta rotina nao tem como preencher hoje, com o
motivo de cada grupo. Toda posicao tem de ser preenchida: MsafDWFile:write()
concatena a linha inteira e um nil derruba o processamento.

Campo de valor e de percentual sai ZERO (lFormatZero = .F.); campo de codigo e
de indicador sai com o marcador de nulo. Nenhum valor e estimado. Mesma
justificativa de origem registrada em DHLSafx3007:notFieldRequired().

@type   method
@author Pablo Regis
@since  23/11/2026
/*/
method notFieldRequired() class DHLSafx3008

	// PEND-03 - Subserie: a SAFX08 tambem exporta em branco.
	::addField(F3008_SUB_SERIE_DOCFIS                , " ")

	// PEND-17 - Codigo do bem e do incorporador: o proprio manual determina que nao
	// sejam preenchidos quando IND_BEM_PATR = "N", que e o caso desta
	// interface. Mesmo tratamento da SAFX08 (DHLSafx08.prw:472-473).
	::addField(F3008_COD_BEM                         , " ")
	::addField(F3008_COD_INC_BEM                     , " ")

	// PEND-12 - Aliquota especifica por unidade de medida do Imposto Seletivo (ad rem).
	::addField(F3008_ALIQ_ESP_UNID_MED_APR_IS        , 0, .F.)

	// PEND-12 - Unidade de medida tributavel e quantidade tributavel do IS.
	::addField(F3008_UNID_MED_TRIBUT_IS              , " ")
	::addField(F3008_QTD_TRIB_IS                     , 0, .F.)

	// PEND-13 - Valor monetario do documento referenciado nao incluido no IBS/CBS.
	::addField(F3008_VLR_MON_DOCREF_N_INC_IBS_CBS    , 0, .F.)

	// PEND-01 - Diferimento, tributo devolvido, reducao de aliquota e aliquota efetiva do
	// IBS da UF: a F2D traz base, aliquota e valor; nao traz esses campos.
	::addField(F3008_PERC_DIF_IBS_UF                 , 0, .F.)
	::addField(F3008_VLR_DIF_IBS_UF                  , 0, .F.)
	::addField(F3008_VLR_TRIB_DEV_IBS_UF             , 0, .F.)
	::addField(F3008_PERC_RED_ALIQ_IBS_UF            , 0, .F.)
	::addField(F3008_ALIQ_EFET_IBS_UF                , 0, .F.)

	// PEND-01 - Mesmos campos na CBS, mais o valor bruto da operacao.
	::addField(F3008_PERC_DIF_CBS                    , 0, .F.)
	::addField(F3008_VLR_DIF_CBS                     , 0, .F.)
	::addField(F3008_VLR_BRUTO_CBS                   , 0, .F.)
	::addField(F3008_VLR_TRIB_DEV_CBS                , 0, .F.)
	::addField(F3008_PERC_RED_ALIQ_CBS               , 0, .F.)
	::addField(F3008_ALIQ_EFET_CBS                   , 0, .F.)

	// PEND-14 - Tributacao regular: CST, classificacao, aliquotas e valores que o item
	// teria sem o beneficio.
	::addField(F3008_CST_TRIB_REG_IBS_CBS            , " ")
	::addField(F3008_CCLASS_TRIB_REG_IBS_CBS         , " ")
	::addField(F3008_ALIQ_TRIB_REG_IBS_UF            , 0, .F.)
	::addField(F3008_VLR_TRIB_REG_TRIB_IBS_UF        , 0, .F.)
	::addField(F3008_ALIQ_TRIB_REG_CBS               , 0, .F.)
	::addField(F3008_VLR_TRIB_REG_TRIB_CBS           , 0, .F.)

	// PEND-15 - Credito presumido de IBS e de CBS.
	::addField(F3008_CCLASS_CRED_PRES_IBS            , " ")
	::addField(F3008_CCLASS_CRED_PRES_CBS            , " ")
	::addField(F3008_PERC_CRED_PRES_IBS              , 0, .F.)
	::addField(F3008_ALIQ_CRED_PRES_IBS              , 0, .F.)
	::addField(F3008_VLR_CRED_PRES_IBS               , 0, .F.)
	::addField(F3008_VLR_CRED_PRES_C_SUS_IBS         , 0, .F.)
	::addField(F3008_PERC_CRED_PRES_CBS              , 0, .F.)
	::addField(F3008_ALIQ_CRED_PRES_CBS              , 0, .F.)
	::addField(F3008_VLR_CRED_PRES_CBS               , 0, .F.)
	::addField(F3008_VLR_CRED_PRES_C_SUS_CBS         , 0, .F.)

	// PEND-16 - Monofasia AD REM: quantidade tributada, aliquotas ad rem, valores,
	// retencao, retido anteriormente e diferimento monofasico.
	::addField(F3008_QTD_TRIB_MONO_IBS_CBS           , 0, .F.)
	::addField(F3008_ALIQ_AD_REM_IBS                 , 0, .F.)
	::addField(F3008_ALIQ_AD_REM_CBS                 , 0, .F.)
	::addField(F3008_VLR_MONO_IBS                    , 0, .F.)
	::addField(F3008_VLR_MONO_CBS                    , 0, .F.)
	::addField(F3008_QTD_TRIB_RET_MONO_IBS_CBS       , 0, .F.)
	::addField(F3008_ALIQ_AD_REM_RET_IBS             , 0, .F.)
	::addField(F3008_VLR_MONO_RET_IBS                , 0, .F.)
	::addField(F3008_ALIQ_AD_REM_RET_CBS             , 0, .F.)
	::addField(F3008_VLR_MONO_RET_CBS                , 0, .F.)
	::addField(F3008_QTD_TRIB_RET_ANT_IBS_CBS        , 0, .F.)
	::addField(F3008_ALIQ_AD_REM_RET_ANT_IBS         , 0, .F.)
	::addField(F3008_VLR_RET_ANT_IBS                 , 0, .F.)
	::addField(F3008_ALIQ_AD_REM_RET_ANT_CBS         , 0, .F.)
	::addField(F3008_VLR_RET_ANT_CBS                 , 0, .F.)
	::addField(F3008_PERC_DIF_MONO_IBS               , 0, .F.)
	::addField(F3008_VLR_MONO_DIF_IBS                , 0, .F.)
	::addField(F3008_PERC_DIF_MONO_CBS               , 0, .F.)
	::addField(F3008_VLR_MONO_DIF_CBS                , 0, .F.)

	// PEND-11 - Compras governamentais: aliquotas e valores de IBS UF, IBS Municipio e
	// CBS.
	::addField(F3008_ALIQ_IBS_UF_COMPRA_GOVERN       , 0, .F.)
	::addField(F3008_VLR_IBS_UF_COMPRA_GOVERN        , 0, .F.)
	::addField(F3008_ALIQ_IBS_MUN_COMPRA_GOVERN      , 0, .F.)
	::addField(F3008_VLR_IBS_MUN_COMPRA_GOVERN       , 0, .F.)
	::addField(F3008_ALIQ_CBS_COMPRA_GOVERN          , 0, .F.)
	::addField(F3008_VLR_CBS_COMPRA_GOVERN           , 0, .F.)

	// ---------------------------------------------------------------------
	// Posicoes 89 a 125 - incluidas pelo leiaute v4, exceto 107 e 108, que
	// sao preenchidas em addLine()
	// ---------------------------------------------------------------------

	// PEND-19 - Campos reservados (FLEXFIELD, posicoes 89 a 96): o manual os define
	// como de uso exclusivo do cliente em processo customizado e nao atribui
	// conteudo a nenhum deles.
	::addField(F3008_DSC_RESERVADO1                  , " ")
	::addField(F3008_DSC_RESERVADO2                  , " ")
	::addField(F3008_DSC_RESERVADO3                  , " ")
	::addField(F3008_DSC_RESERVADO4                  , " ")
	::addField(F3008_DSC_RESERVADO5                  , " ")
	::addField(F3008_DSC_RESERVADO6                  , 0, .F.)
	::addField(F3008_DSC_RESERVADO7                  , 0, .F.)
	::addField(F3008_DSC_RESERVADO8                  , 0, .F.)

	// PEND-24 - Percentual de devolucao / cashback (posicoes 97, 98 e 116), conforme
	// LC 214/25 art. 118. O percentual depende do enquadramento da familia do
	// adquirente no CadUnico, que nao existe no ERP - e o valor devolvido
	// correspondente ja era zerado pelo PEND-01.
	::addField(F3008_PERC_DEV_IBS_UF                 , 0, .F.)
	::addField(F3008_PERC_DEV_CBS                    , 0, .F.)

	// PEND-20 - Antecipacao de pagamento (posicoes 99 e 100): chave e item do DF-e de
	// antecipacao. A SFT nao referencia documento de antecipacao de pagamento;
	// mesma ausencia de origem do TIPO_PAG_ANT no cabecalho.
	::addField(F3008_CHAVE_ANT_PAG                   , " ")
	::addField(F3008_NUM_ITEM_ANT_PAG                , " ")

	// PEND-21 - Estorno de IBS e de CBS (posicoes 101 e 102): a F2D registra o
	// tributo apurado; estorno e evento posterior, sem campo correspondente no
	// Configurador de Tributos.
	::addField(F3008_IBS_ESTORNADO                   , 0, .F.)
	::addField(F3008_CBS_ESTORNADO                   , 0, .F.)

	// PEND-25 - Indicador de doacao (posicao 103, critica 913309): a SF3/SFT nao
	// distingue operacao com doacao. Sai em branco, e nao "0", pela mesma
	// regra dos demais indicadores - afirmar "sem doacao" seria estimar. O
	// define SAFX3008_DOACAO_NAO esta pronto no include para quando a area
	// fiscal decidir emitir o valor fixo.
	::addField(F3008_IND_DOACAO                      , " ")

	// PEND-02 - Chave do DF-e referenciado no item (posicao 104): a SFT so guarda
	// numero, serie e item de origem (FT_NFORI / FT_ITEMORI), nao a chave de
	// acesso. Mesma razao do PEND-02 no cabecalho.
	::addField(F3008_CHAVE_DFE_REF_ITEM              , " ")

	// PEND-26 - CBS de referencia em ALC / ZFM (posicoes 105 e 106): aliquota e valor
	// que a operacao teria fora de area incentivada. E contrafactual, como a
	// tributacao regular do PEND-14 - a F2D grava o apurado, nao o de
	// referencia.
	::addField(F3008_ALIQ_EFET_REG_CBS_ALC_ZFM       , 0, .F.)
	::addField(F3008_VLR_TRIB_REG_CBS_ALC_ZFM        , 0, .F.)

	// PEND-01 - Diferimento, tributo devolvido, reducao e aliquota efetiva do IBS do
	// Municipio (posicoes 109 a 113). A aliquota e o valor municipais saem
	// preenchidos em addLine(); estes continuam sem origem na F2D, exatamente
	// como os equivalentes da UF e da CBS.
	::addField(F3008_PERC_DIF_IBS_MUN                , 0, .F.)
	::addField(F3008_VLR_DIF_IBS_MUN                 , 0, .F.)
	::addField(F3008_VLR_TRIB_DEV_IBS_MUN            , 0, .F.)
	::addField(F3008_PERC_RED_ALIQ_IBS_MUN           , 0, .F.)
	::addField(F3008_ALIQ_EFET_IBS_MUN               , 0, .F.)

	// PEND-14 - Tributacao regular do IBS do Municipio (posicoes 114 e 115).
	::addField(F3008_ALIQ_TRIB_REG_IBS_MUN           , 0, .F.)
	::addField(F3008_VLR_TRIB_REG_TRIB_IBS_MUN       , 0, .F.)

	// PEND-24 - Percentual de devolucao do IBS do Municipio (posicao 116).
	::addField(F3008_PERC_DEV_IBS_MUN                , 0, .F.)

	// PEND-23 - Monofasia AD VALOREM (posicoes 117 a 125): variante percentual da
	// monofasia, incluida pela release 326.0.0. Vale aqui a mesma ausencia de
	// origem do bloco ad rem (PEND-16).
	::addField(F3008_VLR_BC_MONO_IBS_CBS             , 0, .F.)
	::addField(F3008_ALIQ_AD_VAL_MONO_IBS_UF         , 0, .F.)
	::addField(F3008_VLR_MONO_IBS_UF                 , 0, .F.)
	::addField(F3008_ALIQ_AD_VAL_MONO_IBS_MUN        , 0, .F.)
	::addField(F3008_VLR_MONO_IBS_MUN                , 0, .F.)
	::addField(F3008_ALIQ_AD_VAL_MONO_CBS            , 0, .F.)
	::addField(F3008_VLR_BC_RET_MONO_IBS_CBS         , 0, .F.)
	::addField(F3008_ALIQ_AD_VAL_RET_IBS             , 0, .F.)
	::addField(F3008_ALIQ_AD_VAL_RET_CBS             , 0, .F.)

return
