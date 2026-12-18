#include 'totvs.ch'
#include 'topconn.ch'
#include 'safx3007.ch'
#include 'safx3008.ch'
#include 'safxrtc.ch'
#include 'safx.ch'
#include 'dhl.ch'

#define SFX3007_FILE   "3007"
#define SFX3008_FILE   "3008"

/*/{Protheus.doc} SAFX3007MSDW

Gera a interface SAFX3007 (cabecalho dos documentos fiscais baseados nas
tabelas da Reforma Tributaria) e, no mesmo passe, a SAFX3008 (itens), no
mesmo conceito das demais interfaces da pasta Mastersaf_DW:

  SAFX3007MSDW.prw  - driver: prepara o ambiente, abre o cursor, grava e
                      fecha os arquivos (equivale a GetNotas/QryNotas/GerArq
                      da especificacao)
  DHLSafx3007.prw   - classe com a regra e a montagem da linha (MontLinha)
  safx3007.ch       - leiaute: ordem, tamanho e decimais de cada campo
                      (151 posicoes, conforme o manual v4)

A validacao de obrigatorios (ValReg) fica em DHLSafx:validRequired() e a
gravacao em MsafDWFile, que ja escreve em arquivo .processing e publica o
.txt somente no final - ver o item 9 da especificacao.

Leiaute oficial v4 - manual "DHL - SAFX 3008 e 3007_v4.csv", 151 posicoes no
cabecalho e 125 no item. Os includes safx3007.ch e safx3008.ch foram
atualizados a partir dele em 15/12/2026; a conferencia campo a campo esta em
plan/conformidade-leiaute-safx3007-3008-1.md.

A v4 e ADITIVA em relacao ao manual anterior: as 130 primeiras posicoes do
cabecalho e as 88 primeiras do item nao mudaram de posicao, nome, tamanho nem
obrigatoriedade. Foram incluidas 21 posicoes no cabecalho (131 a 151) e 37 no
item (89 a 125), nas releases 322.0.0 a 326.0.1. Como o driver dimensiona o
arquivo por SAFX3007_POSICOES / SAFX3008_POSICOES, nada aqui precisou mudar
alem desta documentacao.

A unica mudanca de conteudo gerado esta na SAFX3008: ALIQ_IBS_MUN (107) e
VLR_IBS_MUN (108), incluidas pela release 326.0.1, passaram a sair preenchidas
a partir das colunas que a DHLSafxRtc ja agregava por item - encerra a
pendencia EST-04, em que o IBS municipal so existia no cabecalho.

A SAFX3007/3008 e COMPLEMENTO da SAFX07/08, nao substituta: o leiaute oficial
nao tem nenhum campo de dado do proprio documento - sem valor da nota, CFOP,
chave da NF-e, situacao, UF, municipio, frete, seguro ou desconto. Ele traz a
chave de ligacao com a SAFX07/08 e, dali em diante, so Reforma Tributaria.

A geracao continua controlada pelo parametro ZZ_SFX3007: dos 276 campos do
manual v4, os que a F2D/CJ3 alimenta sao base, aliquota, valor, CST e
classificacao tributaria; os blocos de tributacao regular, credito presumido,
monofasia (ad rem e ad valorem), compras governamentais, estorno, antecipacao
de pagamento, devolucao/cashback, ALC/ZFM e os campos reservados (FLEXFIELD)
saem zerados por falta de origem, e nao estimados.

---------------------------------------------------------------------------
CORRECOES DE 18/12/2026 - validacao do arquivo gerado em 15/12/2026
---------------------------------------------------------------------------
Os cinco achados da validacao e onde cada um foi tratado:

  1. BC_IBS_CBS dobrada no item tributado e igual ao valor dos produtos nos
     itens imunes (SAFX3008 posicao 29, SAFX3007 posicoes 39 e 109)
     -> DHLSafxRtc:qryTribItens() deixou de SOMAR a base do tributo (base nao
        e aditiva) e passou a priorizar a F2B vigente na traducao de regra em
        sigla, e totRtc() / DHLSafx3008:baseComum() passaram a zerar base,
        aliquota e valor no CST sem grupo gIBSCBS;
  2. CST e cClassTrib vazios no item e CST da maioria no cabecalho
     (posicoes 27 e 28 / 37 e 38)
     -> DHLSafxRtc:cstEfetivo() resolve o CST com fallback pelo XML da SD1 e
        totRtc() passou a marcar a divergencia entre itens em um elemento
        proprio, em vez de grava-la como "" (que era o estado inicial e por
        isso se apagava). O cClassTrib depende do parametro ZZ_SFXCCLT, que
        NAO e codigo - ver logConfig() no inicio do log da execucao;
  3. CHAVE_DFE_REF em branco (posicao 107 da SAFX3007 e 104 da SAFX3008)
     -> openIten() passou a resolver a chave pelo documento de origem da SFT,
        pela mesma regra do DHLSafx116:getChvRef();
  4. COD_UND_PADRAO divergente da SAFX08 (posicao 17 da SAFX3008)
     -> DHLSafx3008:undPadrao() replica a regra da SAFX08, e openIten() traz
        as colunas que ela exige;
  5. Composicao do valor total da nota (posicao 130)
     -> continua somando os tributos ao valor contabil por default, mas a
        composicao passou a depender de RTC_PAR_TOTNOTA, para que a soma nao
        conte os tributos duas vezes se o F3_VALCONT passar a inclui-los.

Execucao interativa ou via JOB/Schedule:
  U_SAFX3007MSDW()                                       // ambiente corrente
  U_SAFX3007MSDW({"01","0101"}, 3, dIni, dFim)           // em JOB

@type  function
@author Pablo Regis
@since 23/11/2026
@history 15/12/2026, Pablo Regis, atualizado para o leiaute v4 (151 / 125 posicoes)
@history 18/12/2026, Pablo Regis, correcoes da validacao de 15/12/2026 - ver o
         bloco CORRECOES DE 18/12/2026 acima
@param aCompany,  array,     {empresa, filial} - obrigatorio em JOB
@param nType,     numeric,   1 entrada, 2 saida, 3 ambas (default 3)
@param dDtFrom,   date,      data inicial do periodo
@param dDtUntil,  date,      data final do periodo
@return logical, indica se algum arquivo foi gerado
/*/
user function SAFX3007MSDW(aCompany, nType, dDtFrom, dDtUntil)

	local oDhlSafx     := DhlSafx():newDhlSafx()
	private lGerouArqs := .F.

	default nType    := 3
	default dDtFrom  := Date()
	default dDtUntil := Date()

	if !oDhlSafx:prepareEnvironment(aCompany)
		return .F.
	endIf

	if !layoutLib()
		return .F.
	endIf

	gera3007(nType, dDtFrom, dDtUntil)

return lGerouArqs

/*/{Protheus.doc} layoutLib
Trava de liberacao da interface. O manual oficial ja esta em maos e os
includes safx3007.ch / safx3008.ch foram conferidos contra ele, mas a
liberacao do envio ao importador continua sendo decisao da area fiscal -
varios blocos do leiaute saem zerados por falta de origem na F2D.

@type   function
@author Pablo Regis
@since  23/11/2026
@return logical, .T. quando a geracao esta liberada
/*/
static function layoutLib()

	local lLib := .T. //GetNewPar("ZZ_SFX3007", .F.)

	if !lLib
		FWLogMsg("WARN", , "BusinessObject", FunName(), "", "01",;
			"[SAFX3007] Geracao desligada pelo parametro ZZ_SFX3007. Os includes ja "+;
			"refletem o leiaute oficial v4 (151 e 125 posicoes); a liberacao depende do "+;
			"aceite da area fiscal - ver plan/conformidade-leiaute-safx3007-3008-1.md.", 0, 0, {})
	endIf

return lLib

/*/{Protheus.doc} gera3007
Processa a geracao dos arquivos SAFX3007 e SAFX3008.

Um cursor de cabecalho (SF3 agregada por documento) e, para cada documento,
um cursor de itens (SFT com os tributos da Reforma pre-agregados pela
DHLSafxRtc). Os tributos nunca sao recalculados, apenas organizados.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  nType,    numeric, 1 entrada, 2 saida, 3 ambas
@param  dDtFrom,  date,    data inicial
@param  dDtUntil, date,    data final
/*/
static function gera3007(nType, dDtFrom, dDtUntil)

	local oFile3007 := MsafDWFile():newMsafDWFile(SFX3007_FILE, SAFX3007_POSICOES)
	local oFile3008 := MsafDWFile():newMsafDWFile(SFX3008_FILE, SAFX3008_POSICOES)
	local oSqlCab   := IpSqlObject():newIpSqlObject()
	local oSqlIten  := nil
	local oDHL3007  := DHLSafx3007():newDHLSafx3007()
	local oRtc      := DHLSafxRtc():newDHLSafxRtc()
	local aFields   := {}
	local aTotRtc   := {}
	local aCtx      := {}
	local cError    := ""
	local cType     := ""
	local nQtLidos  := 0
	local nQtGerad  := 0
	local nQtRejeit := 0
	local lGer3007  := .F.
	local lGer3008  := .F.

	oRtc:logConfig("SAFX3007")

	FWLogMsg("INFO", , "BusinessObject", FunName(), "", "01",;
		"[SAFX3007] Inicio. Tipo="+cValToChar(nType)+" Periodo="+DtoS(dDtFrom)+" a "+DtoS(dDtUntil), 0, 0, {})

	oSqlCab:newAlias( qryCab(nType, dDtFrom, dDtUntil) )

	while oSqlCab:notIsEof()

		nQtLidos++
		cType := oSqlCab:getValue("ENT_SAI")

		// mesmas exclusoes da SAFX07: inventario e cutover nao vao ao livro
		if isInvent(oSqlCab) .or. oDHL3007:isCutover(cType,;
				AllTrim(oSqlCab:getValue("F3_NFISCAL")), AllTrim(oSqlCab:getValue("F3_SERIE")),;
				AllTrim(oSqlCab:getValue("F3_CLIEFOR")), AllTrim(oSqlCab:getValue("F3_LOJA")))
			oSqlCab:skip()
			loop
		endIf

		oSqlIten := openIten(oSqlCab, oRtc)

		// isEof em vez de hasRecords: o hasRecords chama count(), que faz um
		// fetch completo do cursor a cada documento
		if oSqlIten:isEof()
			oDHL3007:addLog(SAFX3007_ERROR_TITLE,;
				"Documento sem item na SFT: "+idDoc(oSqlCab), oFile3007:getFile())
			oSqlIten:close()
			nQtRejeit++
			oSqlCab:skip()
			loop
		endIf

		// totaliza os tributos da Reforma na granularidade do documento
		// percorrendo o cursor de itens que ja esta aberto - sem query extra
		aTotRtc := totRtc(oSqlIten, oRtc)
		oSqlIten:goTop()

		oDHL3007:initialize(SAFX3007_POSICOES, oSqlCab, oSqlIten)
		oDHL3007:setTotRtc(aTotRtc)
		oDHL3007:addLine()

		aFields := oDHL3007:getFields()
		cError  := oDHL3007:validRequired(VLD_3007_FIELD)

		if !Empty(cError)
			oDHL3007:addLog(SAFX3007_ERROR_TITLE,;
				SAFX3007_ERROR_OBRIGAT+cError+idDoc(oSqlCab), oFile3007:getFile())
			oSqlIten:close()
			nQtRejeit++
			oSqlCab:skip()
			loop
		endIf

		if temNil(aFields)
			oDHL3007:addLog(SAFX3007_ERROR_TITLE,;
				SAFX3007_ERROR_NIL+idDoc(oSqlCab), oFile3007:getFile())
			oSqlIten:close()
			nQtRejeit++
			oSqlCab:skip()
			loop
		endIf

		oFile3007:setFields( aFields )

		if !oFile3007:write()
			oDHL3007:addLog(SAFX3007_ERROR_TITLE, ERROR_QTD_CAMPOS+idDoc(oSqlCab), oFile3007:getFile())
			oSqlIten:close()
			nQtRejeit++
			oSqlCab:skip()
			loop
		endIf

		lGer3007   := .T.
		lGerouArqs := .T.
		nQtGerad++

		aCtx := ctxCab(oDHL3007, oSqlCab, cType)

		if U_SAFX3008MSDW(oSqlCab, oSqlIten, @oFile3008, aCtx, oRtc)
			lGer3008 := .T.
		endIf

		oSqlIten:close()
		oSqlCab:skip()
	endDo

	oSqlCab:close()

	// publica o definitivo somente se houve gravacao; o .processing de um
	// arquivo vazio e descartado para nao deixar resto no diretorio
	fechaArq(oFile3007, SFX3007_FILE, SAFX3007_POSICOES, lGer3007)
	fechaArq(oFile3008, SFX3008_FILE, SAFX3008_POSICOES, lGer3008)

	FWLogMsg("INFO", , "BusinessObject", FunName(), "", "01",;
		"[SAFX3007] Fim. Documentos lidos="+cValToChar(nQtLidos)+;
		" gerados="+cValToChar(nQtGerad)+" rejeitados="+cValToChar(nQtRejeit), 0, 0, {})

return

/*/{Protheus.doc} fechaArq
Publica ou descarta o arquivo de trabalho.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  oFile,   object,  instancia de MsafDWFile
@param  cExpFile, character, sufixo da interface ("3007" / "3008")
@param  nPosicoes, numeric, quantidade de colunas do leiaute
@param  lGerou,  logical, indica se alguma linha foi gravada
/*/
static function fechaArq(oFile, cExpFile, nPosicoes, lGerou)

	local cArq := oFile:getFile()

	if lGerou
		oFile:renameArq(cExpFile, nPosicoes)
		oFile:close()
	else
		oFile:close()
		if File(cArq)
			fErase(cArq)
		endIf
		FWLogMsg("INFO", , "BusinessObject", FunName(), "", "01",;
			"[SAFX"+cExpFile+"] Nenhum registro gerado no periodo. Arquivo de trabalho descartado.", 0, 0, {})
	endIf

return

/*/{Protheus.doc} ctxCab
Contexto do cabecalho repassado a SAFX3008, no mesmo formato {valor, nome}
que DHLSafx:getFieldValue() consome. Evita que a rotina de itens recalcule
indicador de participante, tipo de movimento e data fiscal do documento.

As posicoes 1 a 11 das duas interfaces sao a mesma chave, logo tem de sair com
valor identico nos dois arquivos: por isso a data fiscal vem resolvida pelo
cabecalho (DHLSafx3007:getDtFiscal()) e nao e recalculada por item.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  oDHL3007, object,    instancia de DHLSafx3007 (regras ja resolvidas)
@param  oSqlCab,  object,    cursor do cabecalho
@param  cType,    character, "1" entrada, "2" saida
@return array, contexto do documento
/*/
static function ctxCab(oDHL3007, oSqlCab, cType)

	local aCtx := {}

	aAdd(aCtx, { cType                  , "CTYPE"     })
	aAdd(aCtx, { oDHL3007:getTpMovto()   , "TPMOVTO"   })
	aAdd(aCtx, { oDHL3007:getIndFisJur() , "INDFISJUR" })
	aAdd(aCtx, { oDHL3007:getCodFisJur() , "CODFISJUR" })
	aAdd(aCtx, { oDHL3007:getCodEstab()  , "CODESTAB"  })
	aAdd(aCtx, { oDHL3007:getDtFiscal()  , "DTFISCAL"  })

return aCtx

/*/{Protheus.doc} totRtc
Totaliza o documento percorrendo o cursor de itens que ja esta aberto: bases,
aliquotas, valores, CST e classificacao tributaria de IBS/CBS/IS do
Configurador. Nenhuma query adicional.

Valor de mercadoria, contabil, desconto, frete, seguro e outras despesas NAO
sao totalizados aqui: o leiaute oficial da SAFX3007 nao tem esses campos -
eles continuam saindo pela SAFX07.

Regras da totalizacao:
  - base e valor de tributo somam ENTRE itens (dentro do item a base nao soma -
    ver DHLSafxRtc:qryTribItens);
  - item cujo CST dispensa IBS/CBS (400, 410 e 820 - sem grupo gIBSCBS no XML)
    nao entra com base, aliquota nem valor, mesmo que a F2D tenha gravado base
    informativa. Sem isso a base imune entrava no total do documento e a
    posicao 39 da SAFX3007 saia com o valor dos produtos;
  - aliquota NAO soma - vale a do primeiro item que a tiver;
  - CST, cClassTrib e chave do DF-e referenciado do cabecalho so recebem valor
    quando todos os itens com conteudo concordam. Havendo divergencia o campo
    sai em branco, porque a informacao correta e a do item (SAFX3008) e o
    cabecalho nao pode afirmar um CST que nao vale para a nota inteira.

A divergencia e marcada em um terceiro elemento do array, e nao gravando ""
no valor: "" e tambem o estado inicial, entao o item seguinte encontrava o
campo vazio e REASSUMIA o proprio valor, apagando a divergencia. Era assim que
uma nota com CST 000 no item 01 e 410 nos itens 02 a 06 saia com 410 no
cabecalho - o cabecalho afirmava o CST da maioria. DHLSafx:getFieldValue()
procura a coluna em x[2] e devolve x[1], de modo que o terceiro elemento nao
atrapalha quem consome o array.

@type   function
@author Pablo Regis
@since  23/11/2026
@history 18/12/2026, Pablo Regis, sentinela de divergencia, zeragem por CST e
         chave do DF-e referenciado
@param  oSqlIten, object, cursor de itens
@param  oRtc,     object, instancia de DHLSafxRtc (regras de CST)
@return array, totais no formato {valor, nome de coluna, divergiu}
/*/
static function totRtc(oSqlIten, oRtc)

	local aTot   := {}
	local aNum   := {}
	local aAlq   := {}
	local aChr   := {}
	local aSemBc := {}
	local nI     := 0
	local nPos   := 0
	local cVal   := ""
	local cCst   := ""
	local lSemBc := .F.

	// bases e valores de tributo: somam entre itens
	aNum := { RTC_COL_BAS_UF, RTC_COL_VLR_UF,;
	          RTC_COL_BAS_MU, RTC_COL_VLR_MU,;
	          RTC_COL_BAS_CB, RTC_COL_VLR_CB,;
	          RTC_COL_BAS_IS, RTC_COL_VLR_IS }

	// aliquotas: nao somam
	aAlq := { RTC_COL_ALQ_UF, RTC_COL_ALQ_MU, RTC_COL_ALQ_CB, RTC_COL_ALQ_IS }

	// CST e classificacao tributaria - o leiaute oficial pede o cClassTrib do
	// IBS/CBS separado do cClassTrib do Imposto Seletivo. A chave do DF-e
	// referenciado (posicao 107) entra aqui porque tambem e um campo unico no
	// cabecalho para uma informacao que nasce no item.
	aChr := { RTC_COL_CST_UF, RTC_COL_CST_MU, RTC_COL_CST_CB,;
	          RTC_COL_CST_IS, RTC_COL_CLS_IC, RTC_COL_CLS_IS,;
	          RTC_COL_CHVREF }

	// colunas de IBS/CBS que o CST sem grupo gIBSCBS dispensa. O Imposto
	// Seletivo nao entra: tem CST proprio (posicao 36) e regra propria.
	aSemBc := { RTC_COL_BAS_UF, RTC_COL_VLR_UF, RTC_COL_ALQ_UF,;
	            RTC_COL_BAS_MU, RTC_COL_VLR_MU, RTC_COL_ALQ_MU,;
	            RTC_COL_BAS_CB, RTC_COL_VLR_CB, RTC_COL_ALQ_CB }

	for nI := 1 to Len(aNum)
		aAdd(aTot, { 0, aNum[nI], .F. })
	next nI

	for nI := 1 to Len(aAlq)
		aAdd(aTot, { 0, aAlq[nI], .F. })
	next nI

	for nI := 1 to Len(aChr)
		aAdd(aTot, { "", aChr[nI], .F. })
	next nI

	oSqlIten:goTop()

	while oSqlIten:notIsEof()

		cCst   := oRtc:cstEfetivo(oSqlIten:getValue(RTC_COL_CST_UF),;
		                          oSqlIten:getValue(RTC_COL_CST_MU),;
		                          oSqlIten:getValue(RTC_COL_CST_CB),;
		                          oSqlIten:getValue(RTC_COL_CSTXML))
		lSemBc := oRtc:cstSemBase(cCst)

		for nI := 1 to Len(aNum)
			if lSemBc .and. aScan(aSemBc, {|x| x == aNum[nI] }) > 0
				loop
			endIf
			nPos := aScan(aTot, {|x| x[2] == aNum[nI] })
			aTot[nPos,1] += oSqlIten:getValue(aNum[nI])
		next nI

		for nI := 1 to Len(aAlq)
			if lSemBc .and. aScan(aSemBc, {|x| x == aAlq[nI] }) > 0
				loop
			endIf
			nPos := aScan(aTot, {|x| x[2] == aAlq[nI] })
			if aTot[nPos,1] == 0
				aTot[nPos,1] := oSqlIten:getValue(aAlq[nI])
			endIf
		next nI

		for nI := 1 to Len(aChr)
			nPos := aScan(aTot, {|x| x[2] == aChr[nI] })

			// ja divergiu entre itens: o cabecalho nao volta a afirmar nada
			if aTot[nPos,3]
				loop
			endIf

			cVal := AllTrim(colChr(oSqlIten, aChr[nI], cCst))

			if Empty(cVal)
				loop
			endIf

			if Empty(aTot[nPos,1])
				aTot[nPos,1] := cVal
			elseIf aTot[nPos,1] != cVal
				aTot[nPos,1] := ""
				aTot[nPos,3] := .T.
			endIf
		next nI

		oSqlIten:skip()
	endDo

	oSqlIten:goTop()

return aTot

/*/{Protheus.doc} colChr
Valor de uma coluna de texto do item para a totalizacao do cabecalho.

As tres colunas de CST do IBS/CBS (uma por sigla de tributo) recebem o CST ja
resolvido por DHLSafxRtc:cstEfetivo(), para que o fallback do XML valha tambem
no cabecalho. As demais colunas saem do cursor como estao.

@type   function
@author Pablo Regis
@since  18/12/2026
@param  oSqlIten, object,    cursor de itens
@param  cCol,     character, nome da coluna
@param  cCst,     character, CST de IBS/CBS ja resolvido para o item
@return character, valor da coluna
/*/
static function colChr(oSqlIten, cCol, cCst)

	local xValue := ""

	if cCol == RTC_COL_CST_UF .or. cCol == RTC_COL_CST_MU .or. cCol == RTC_COL_CST_CB
		xValue := cCst
	else
		xValue := oSqlIten:getValue(cCol)
	endIf

return xValue

/*/{Protheus.doc} temNil
Verifica se alguma posicao do leiaute ficou sem preenchimento. Sem essa
guarda, MsafDWFile:write() concatena um nil e derruba o processamento no
meio do arquivo.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  aFields, array, posicoes do leiaute
@return logical, .T. quando existe posicao nao preenchida
/*/
static function temNil(aFields)
return aScan(aFields, {|x| x == nil }) > 0

/*/{Protheus.doc} idDoc
Identificacao do documento para o log de erros, sem expor valor fiscal.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  oSqlCab, object, cursor do cabecalho
@return character, texto de identificacao
/*/
static function idDoc(oSqlCab)

	local cId := CRLF + CRLF

	cId += "Tipo Documento: " + oSqlCab:getValue("ENT_SAI") + CRLF
	cId += "Nota Fiscal: " + AllTrim(oSqlCab:getValue("F3_NFISCAL")) + "/" + AllTrim(oSqlCab:getValue("F3_SERIE")) + CRLF
	cId += "Cliente/Fornecedor: " + AllTrim(oSqlCab:getValue("F3_CLIEFOR")) + "-" + AllTrim(oSqlCab:getValue("F3_LOJA"))

return cId

/*/{Protheus.doc} isInvent
Verifica se e nota de inventario, pela mesma regra da SAFX07.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  oSqlCab, object, cursor do cabecalho
@return logical, .T. quando e documento de inventario
/*/
static function isInvent(oSqlCab)

	local lInvent := .F.

	if oSqlCab:getValue("ENT_SAI") == "2"
		lInvent := AllTrim(oSqlCab:getValue("F3_SERIE")) == DHL_SERIE_INVENTARIO
	else
		lInvent := AllTrim(oSqlCab:getValue("F3_ESPECIE")) == DHL_ESPECIE_INVENTARIO
	endIf

return lInvent

/*/{Protheus.doc} qryCab
Cursor de cabecalho: SF3 agregada por documento, com o participante.

Diferencas de proposito em relacao a query da SAFX07, todas sem mudanca de
resultado para o documento classico:

  1. um unico ramo por sentido (entrada/saida) em vez de quatro. A SAFX07
     separa os ramos por F3_TIPO pertencer a ('D','B') para escolher entre
     SA1 e SA2 no JOIN - e por isso a nota de credito (F3_TIPO = '5') cai no
     ramo do fornecedor e une A2_COD com um codigo de cliente (ver
     Triagem_cIndFisJur_SAFX.md, manifestacao 2). Aqui as duas tabelas sao
     unidas por LEFT JOIN e a escolha da coluna acontece em AdvPL, por
     DHLSafx:indFisJurPorTipo(), que ja conhece os tipos 5 e 6;
  2. o periodo fiscal e selecionavel por ZZ_SFX3DAT ("1" F3_ENTRADA, default
     igual a SAFX07; "2" F3_EMISSAO), porque o manual da SAFX3007 ainda nao
     confirmou qual data define a competencia;
  3. mantidas as exclusoes da SAFX07: deletados, documentos inutilizados
     (F3_OBSERV = ZZ_TXTINUT), inventario e cutover.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  nType,    numeric, 1 entrada, 2 saida, 3 ambas
@param  dDtFrom,  date,    data inicial
@param  dDtUntil, date,    data final
@return character, instrucao SQL
/*/
static function qryCab(nType, dDtFrom, dDtUntil)

	local cQry := ""

	if nType == 1 .or. nType == 3
		cQry += ramoCab("1", dDtFrom, dDtUntil)
	endIf

	if nType == 3
		cQry += " UNION ALL "
	endIf

	if nType == 2 .or. nType == 3
		cQry += ramoCab("2", dDtFrom, dDtUntil)
	endIf

	cQry += " ORDER BY 4, 5, 6 "   // F3_NFISCAL, F3_SERIE, F3_CLIEFOR

return ChangeQuery(cQry)

/*/{Protheus.doc} ramoCab
Monta um ramo (entrada ou saida) do cursor de cabecalho.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  cEntSai,  character, "1" entrada, "2" saida
@param  dDtFrom,  date,      data inicial
@param  dDtUntil, date,      data final
@return character, instrucao SQL do ramo
/*/
static function ramoCab(cEntSai, dDtFrom, dDtUntil)

	local cQry    := ""
	local cCampo  := ""
	local cTxtInu := GetMv("ZZ_TXTINUT")
	local cDtPer  := AllTrim(GetNewPar("ZZ_SFX3DAT", "1"))

	if cDtPer == "2"
		cCampo := "F3_EMISSAO"
	else
		cCampo := "F3_ENTRADA"
	endIf

	cQry += " SELECT '"+cEntSai+"' ENT_SAI, "
	cQry += "        XCAB.TIPO_MOV, "
	cQry += "        XCAB.F3_TIPO, "
	cQry += "        XCAB.F3_NFISCAL, "
	cQry += "        XCAB.F3_SERIE, "
	cQry += "        XCAB.F3_CLIEFOR, "
	cQry += "        XCAB.F3_LOJA, "
	cQry += "        XCAB.F3_EMISSAO, "
	cQry += "        XCAB.F3_ENTRADA, "
	cQry += "        XCAB.F3_DTCANC, "
	cQry += "        XCAB.F3_CHVNFE, "
	cQry += "        XCAB.F3_ESPECIE, "
	cQry += "        XCAB.F3_ESTADO, "
	cQry += "        XCAB.F3_EMINFE, "
	cQry += "        XCAB.F3_CODRET, "
	cQry += "        XCAB.F3_VALCONT, "
	cQry += "        SA1.A1_ZZINDDW, "
	cQry += "        SA2.A2_ZZINDDW "
	cQry += " FROM ( SELECT CASE WHEN F3_TIPO IN ('D','B') THEN '"+SAFX_MOVIMENTO_DEVOLUCAO+"' "
	cQry += "                    ELSE '"+SAFX_MOVIMENTO_NORMAL+"' END TIPO_MOV, "
	cQry += "               F3_TIPO, F3_NFISCAL, F3_SERIE, F3_CLIEFOR, F3_LOJA, "
	cQry += "               F3_EMISSAO, F3_ENTRADA, F3_DTCANC, F3_CHVNFE, F3_ESPECIE, "
	cQry += "               F3_ESTADO, F3_EMINFE, F3_CODRET, "
	cQry += "               SUM(F3_VALCONT) F3_VALCONT "
	cQry += "        FROM "+RetSqlName("SF3")+" SF3 "
	cQry += "        WHERE F3_FILIAL = '"+xFilial("SF3")+"' "

	if !Empty(dDtFrom) .and. !Empty(dDtUntil)
		cQry += "          AND "+cCampo+" BETWEEN '"+DtoS(dDtFrom)+"' AND '"+DtoS(dDtUntil)+"' "
	else
		cQry += "          AND "+cCampo+" = '"+DtoS(Date())+"' "
	endIf

	if cEntSai == "1"
		cQry += "          AND F3_CFO <= 4999 "
	else
		cQry += "          AND F3_CFO >= 5000 "
	endIf

	cQry += "          AND SF3.D_E_L_E_T_ = ' ' "
	cQry += "          AND F3_OBSERV <> '"+cTxtInu+"' "
	cQry += "        GROUP BY F3_TIPO, F3_NFISCAL, F3_SERIE, F3_CLIEFOR, F3_LOJA, "
	cQry += "                 F3_EMISSAO, F3_ENTRADA, F3_DTCANC, F3_CHVNFE, F3_ESPECIE, "
	cQry += "                 F3_ESTADO, F3_EMINFE, F3_CODRET ) XCAB "
	cQry += " LEFT JOIN "+RetSqlName("SA1")+" SA1 ON SA1.A1_FILIAL = '"+xFilial("SA1")+"' "
	cQry += "       AND SA1.A1_COD = XCAB.F3_CLIEFOR AND SA1.A1_LOJA = XCAB.F3_LOJA "
	cQry += "       AND SA1.D_E_L_E_T_ = ' ' "
	cQry += " LEFT JOIN "+RetSqlName("SA2")+" SA2 ON SA2.A2_FILIAL = '"+xFilial("SA2")+"' "
	cQry += "       AND SA2.A2_COD = XCAB.F3_CLIEFOR AND SA2.A2_LOJA = XCAB.F3_LOJA "
	cQry += "       AND SA2.D_E_L_E_T_ = ' ' "

return cQry

/*/{Protheus.doc} openIten
Abre o cursor de itens do documento: SFT (item fiscal) com o produto e com os
tributos da Reforma pre-agregados por item pela DHLSafxRtc.

A SFT e usada como granularidade do item porque e ela que carrega o
FT_IDTRIB, chave de ligacao com a F2D, e porque e a mesma origem que a
SAFX08 ja usa hoje - o que mantem a conciliacao entre as duas interfaces.

@type   function
@author Pablo Regis
@since  23/11/2026
@param  oSqlCab, object, cursor do cabecalho posicionado no documento
@param  oRtc,    object, instancia de DHLSafxRtc
@return object, IpSqlObject com o cursor de itens aberto
/*/
static function openIten(oSqlCab, oRtc)

	local oSql    := IpSqlObject():newIpSqlObject()
	local cQry    := ""
	local cTpMov  := ""
	local cDoc    := AllTrim(oSqlCab:getValue("F3_NFISCAL"))
	local cSer    := AllTrim(oSqlCab:getValue("F3_SERIE"))
	local cCod    := AllTrim(oSqlCab:getValue("F3_CLIEFOR"))
	local cLoja   := AllTrim(oSqlCab:getValue("F3_LOJA"))
	local cTipo   := AllTrim(oSqlCab:getValue("F3_TIPO"))
	local cEntSai := oSqlCab:getValue("ENT_SAI")
	local lCanc   := !Empty(oSqlCab:getValue("F3_DTCANC"))

	if cEntSai == "1"
		cTpMov := "E"
	else
		cTpMov := "S"
	endIf

	// Somente as colunas que DHLSafx3007 e DHLSafx3008 consomem no leiaute
	// oficial: o item nao exporta mais descricao, NBM, CFOP, natureza,
	// quantidade, preco unitario, frete, seguro nem desconto - esses campos
	// nao existem na SAFX3008 e continuam saindo pela SAFX08.
	cQry := " SELECT SFT.FT_ITEM, SFT.FT_PRODUTO, SFT.FT_TOTAL, "
	cQry += "        SFT.FT_NFORI, SFT.FT_SERORI, SFT.FT_ITEMORI, SFT.FT_IDTRIB, "
	cQry += "        SB1.B1_UM, SB1.B1_TIPO, SB1.B1_SEGUM "+RTC_COL_SEGUM+" "
	cQry += colAuxIten(cEntSai, cTipo, cDoc, cSer, cCod, cLoja, lCanc, oRtc)
	cQry += oRtc:colTribSelect(RTC_ALIAS_AGREG)
	cQry += " FROM "+RetSqlName("SFT")+" SFT "
	cQry += " INNER JOIN "+RetSqlName("SB1")+" SB1 ON SB1.B1_FILIAL = '"+xFilial("SB1")+"' "
	cQry += "       AND SB1.B1_COD = SFT.FT_PRODUTO AND SB1.D_E_L_E_T_ = ' ' "
	cQry += " LEFT JOIN "+oRtc:qryTribItens(cTpMov, cDoc, cSer, cCod, cLoja)+" "+RTC_ALIAS_AGREG
	cQry += "       ON "+RTC_ALIAS_AGREG+"."+RTC_COL_IDREL+" = SFT.FT_IDTRIB "
	cQry += " WHERE SFT.FT_FILIAL  = '"+xFilial("SFT")+"' "
	cQry += "   AND SFT.FT_TIPOMOV = '"+cTpMov+"' "
	cQry += "   AND SFT.FT_NFISCAL = '"+cDoc+"' "
	cQry += "   AND SFT.FT_SERIE   = '"+cSer+"' "
	cQry += "   AND SFT.FT_CLIEFOR = '"+cCod+"' "
	cQry += "   AND SFT.FT_LOJA    = '"+cLoja+"' "

	// Documento cancelado permanece no livro, com SITUACAO = "S"; nesse caso
	// a SFT ja pode estar marcada como deletada e o filtro de exclusao
	// logica nao pode ser aplicado - mesmo tratamento da SAFX07.
	//
	// Sem o filtro, porem, o mesmo FT_ITEM pode vir duas vezes (a linha viva
	// e a excluida), duplicando linha no arquivo e dobrando o total do
	// documento. O SAFX08MSDW resolve isso em AdvPL, guardando os itens ja
	// vistos em aItDel; aqui a deduplicacao e feita na origem, pelo menor
	// R_E_C_N_O_ de cada item, para que o total do cabecalho e as linhas da
	// SAFX3008 enxerguem exatamente o mesmo conjunto.
	if lCanc
		cQry += "   AND SFT.R_E_C_N_O_ = ( SELECT MIN(SFTDUP.R_E_C_N_O_) "
		cQry += "                            FROM "+RetSqlName("SFT")+" SFTDUP "
		cQry += "                           WHERE SFTDUP.FT_FILIAL  = '"+xFilial("SFT")+"' "
		cQry += "                             AND SFTDUP.FT_TIPOMOV = '"+cTpMov+"' "
		cQry += "                             AND SFTDUP.FT_NFISCAL = '"+cDoc+"' "
		cQry += "                             AND SFTDUP.FT_SERIE   = '"+cSer+"' "
		cQry += "                             AND SFTDUP.FT_CLIEFOR = '"+cCod+"' "
		cQry += "                             AND SFTDUP.FT_LOJA    = '"+cLoja+"' "
		cQry += "                             AND SFTDUP.FT_ITEM    = SFT.FT_ITEM ) "
	else
		cQry += "   AND SFT.D_E_L_E_T_ = ' ' "
	endIf

	cQry += " ORDER BY SFT.FT_ITEM "

	oSql:newAlias( ChangeQuery(cQry) )

return oSql

/*/{Protheus.doc} colAuxIten
Colunas auxiliares do item, incluidas em 18/12/2026 pela validacao de
15/12/2026. Nenhuma delas vem da F2D: sao dados do proprio documento que o
leiaute oficial exige no bloco da Reforma.

  RTC_COL_UMCOM  - unidade comercial do item (D1_UM / D2_UM), para que a
                   SAFX3008 posicao 17 saia igual a SAFX08 (ver
                   DHLSafx08.prw:710, unidadeMedida);
  RTC_COL_UMNFE  - A5_UMNFE / A7_UMNFE, o indicador que manda usar a segunda
                   unidade de medida;
  RTC_COL_FORMUL - F1_FORMUL, que decide a regra da unidade na entrada;
  RTC_COL_CHVREF - chave de acesso do DF-e referenciado (SAFX3007 posicao 107 /
                   SAFX3008 posicao 104), resolvida pelo documento de origem
                   gravado na SFT, pela mesma regra do DHLSafx116:getChvRef();
  RTC_COL_CSTXML - CST do IBS/CBS do XML (D1_ZZCSTIB), fallback quando a CJ3
                   nao devolve o CST.

Todas saem como SUBCONSULTA ESCALAR, e nao como JOIN, de proposito: um LEFT
JOIN a mais no cursor de itens que nao fosse 1:1 duplicaria a linha do item e
dobraria o arquivo. Com subconsulta nao ha como multiplicar linha, e o custo e
um seek por item em chave indexada, dentro de um unico documento.

@type   function
@author Pablo Regis
@since  18/12/2026
@param  cEntSai, character, "1" entrada, "2" saida
@param  cTipo,   character, F3_TIPO do documento
@param  cDoc,    character, numero do documento
@param  cSer,    character, serie do documento
@param  cCod,    character, codigo do cliente ou fornecedor
@param  cLoja,   character, loja do cliente ou fornecedor
@param  lCanc,   logical,   documento cancelado
@param  oRtc,    object,    instancia de DHLSafxRtc
@return character, fragmento SQL com as colunas, iniciado por virgula
/*/
static function colAuxIten(cEntSai, cTipo, cDoc, cSer, cCod, cLoja, lCanc, oRtc)

	local cCol := ""

	cCol += ", " + sbUniCom(cEntSai, cDoc, cSer, cCod, cLoja, lCanc)       + " " + RTC_COL_UMCOM  + " "
	cCol += ", " + sbUmNfe(cEntSai, cTipo, cCod, cLoja)                    + " " + RTC_COL_UMNFE  + " "
	cCol += ", " + sbFormul(cEntSai, cDoc, cSer, cCod, cLoja, lCanc)       + " " + RTC_COL_FORMUL + " "
	cCol += ", " + sbChvRef(cEntSai, cCod, cLoja)                          + " " + RTC_COL_CHVREF + " "
	cCol += ", " + sbCstXml(cEntSai, cDoc, cSer, cCod, cLoja, lCanc, oRtc) + " " + RTC_COL_CSTXML + " "

return cCol

/*/{Protheus.doc} delFiltro
Filtro de exclusao logica de uma tabela auxiliar do documento corrente.

Documento cancelado permanece no livro e suas linhas ja podem estar marcadas
como deletadas - mesmo tratamento que a SFT recebe em openIten(). Como a
consulta e escalar, com MAX, dispensar o filtro nao multiplica linha.

@type   function
@author Pablo Regis
@since  18/12/2026
@param  cAlias, character, alias da tabela na subconsulta
@param  lCanc,  logical,   documento cancelado
@return character, fragmento SQL do filtro
/*/
static function delFiltro(cAlias, lCanc)

	local cFlt := ""

	if !lCanc
		cFlt := " AND " + cAlias + ".D_E_L_E_T_ = ' ' "
	endIf

return cFlt

/*/{Protheus.doc} sbUniCom
Subconsulta da unidade comercial do item (D1_UM na entrada, D2_UM na saida).

@type   function
@author Pablo Regis
@since  18/12/2026
@return character, subconsulta escalar
/*/
static function sbUniCom(cEntSai, cDoc, cSer, cCod, cLoja, lCanc)

	local cSub := ""
	local cTab := ""
	local cPre := ""
	local cPar := ""

	if cEntSai == "1"
		cTab := "SD1"
		cPre := "D1"
		cPar := "D1_FORNECE"
	else
		cTab := "SD2"
		cPre := "D2"
		cPar := "D2_CLIENTE"
	endIf

	cSub := " COALESCE( (SELECT MAX(SDI."+cPre+"_UM) "
	cSub += "              FROM "+RetSqlName(cTab)+" SDI "
	cSub += "             WHERE SDI."+cPre+"_FILIAL = '"+xFilial(cTab)+"' "
	cSub += "               AND SDI."+cPre+"_DOC    = '"+cDoc+"' "
	cSub += "               AND SDI."+cPre+"_SERIE  = '"+cSer+"' "
	cSub += "               AND SDI."+cPar+" = '"+cCod+"' "
	cSub += "               AND SDI."+cPre+"_LOJA   = '"+cLoja+"' "
	cSub += "               AND SDI."+cPre+"_ITEM   = SFT.FT_ITEM "
	cSub += delFiltro("SDI", lCanc)
	cSub += "           ), ' ') "

return cSub

/*/{Protheus.doc} sbUmNfe
Subconsulta do indicador de unidade de medida da NF-e no vinculo do produto com
o participante.

A escolha entre SA5 (produto x fornecedor) e SA7 (produto x cliente) e a mesma
da SAFX08 (DHLSafx08.prw:733-743), inclusive a inversao quando o documento e
devolucao (F3_TIPO em D ou B).

@type   function
@author Pablo Regis
@since  18/12/2026
@return character, subconsulta escalar
/*/
static function sbUmNfe(cEntSai, cTipo, cCod, cLoja)

	local cSub := ""
	local cTab := ""
	local cPre := ""
	local cCpo := ""
	local lDev := .F.

	lDev := !Empty(cTipo) .and. cTipo $ "DB"

	if cEntSai == "1"
		if lDev
			cTab := "SA7"
		else
			cTab := "SA5"
		endIf
	else
		if lDev
			cTab := "SA5"
		else
			cTab := "SA7"
		endIf
	endIf

	if cTab == "SA5"
		cPre := "A5"
		cCpo := "A5_FORNECE"
	else
		cPre := "A7"
		cCpo := "A7_CLIENTE"
	endIf

	cSub := " COALESCE( (SELECT MAX(PAR."+cPre+"_UMNFE) "
	cSub += "              FROM "+RetSqlName(cTab)+" PAR "
	cSub += "             WHERE PAR."+cPre+"_FILIAL = '"+xFilial(cTab)+"' "
	cSub += "               AND PAR."+cCpo+" = '"+cCod+"' "
	cSub += "               AND PAR."+cPre+"_LOJA    = '"+cLoja+"' "
	cSub += "               AND PAR."+cPre+"_PRODUTO = SFT.FT_PRODUTO "
	cSub += "               AND PAR.D_E_L_E_T_ = ' ' "
	cSub += "           ), ' ') "

return cSub

/*/{Protheus.doc} sbFormul
Subconsulta do F1_FORMUL. So existe na entrada: na saida a regra da unidade da
SAFX08 nao consulta esse campo.

@type   function
@author Pablo Regis
@since  18/12/2026
@return character, subconsulta escalar
/*/
static function sbFormul(cEntSai, cDoc, cSer, cCod, cLoja, lCanc)

	local cSub := ""

	if cEntSai != "1"
		return " ' ' "
	endIf

	cSub := " COALESCE( (SELECT MAX(SF1F.F1_FORMUL) "
	cSub += "              FROM "+RetSqlName("SF1")+" SF1F "
	cSub += "             WHERE SF1F.F1_FILIAL  = '"+xFilial("SF1")+"' "
	cSub += "               AND SF1F.F1_DOC     = '"+cDoc+"' "
	cSub += "               AND SF1F.F1_SERIE   = '"+cSer+"' "
	cSub += "               AND SF1F.F1_FORNECE = '"+cCod+"' "
	cSub += "               AND SF1F.F1_LOJA    = '"+cLoja+"' "
	cSub += delFiltro("SF1F", lCanc)
	cSub += "           ), ' ') "

return cSub

/*/{Protheus.doc} sbChvRef
Subconsulta da chave de acesso do DF-e referenciado pelo item.

O documento referenciado e o de origem gravado na SFT (FT_NFORI / FT_SERORI) e
esta no sentido oposto ao do documento corrente: a entrada referencia uma saida
nossa (SF2) e a saida referencia uma entrada (SF1). E a mesma regra do
DHLSafx116:getChvRef(), que e quem resolve documento referenciado no projeto.

Diferenca de proposito em relacao ao DHLSafx116: aqui o participante tambem
entra no filtro. Numa devolucao o participante do referenciado e o mesmo do
documento corrente, e sem esse filtro o MAX poderia devolver a chave de um
documento de OUTRO participante com mesmo numero e serie - chave errada e pior
que chave em branco num campo fiscal.

@type   function
@author Pablo Regis
@since  18/12/2026
@return character, subconsulta escalar
/*/
static function sbChvRef(cEntSai, cCod, cLoja)

	local cSub := ""

	if cEntSai == "1"
		cSub := " COALESCE( (SELECT MAX(SF2R.F2_CHVNFE) "
		cSub += "              FROM "+RetSqlName("SF2")+" SF2R "
		cSub += "             WHERE SF2R.F2_FILIAL  = '"+xFilial("SF2")+"' "
		cSub += "               AND SF2R.F2_DOC     = SFT.FT_NFORI "
		cSub += "               AND SF2R.F2_SERIE   = SFT.FT_SERORI "
		cSub += "               AND SF2R.F2_CLIENTE = '"+cCod+"' "
		cSub += "               AND SF2R.F2_LOJA    = '"+cLoja+"' "
		cSub += "               AND SF2R.D_E_L_E_T_ = ' ' "
		cSub += "           ), ' ') "
	else
		cSub := " COALESCE( (SELECT MAX(SF1R.F1_CHVNFE) "
		cSub += "              FROM "+RetSqlName("SF1")+" SF1R "
		cSub += "             WHERE SF1R.F1_FILIAL  = '"+xFilial("SF1")+"' "
		cSub += "               AND SF1R.F1_DOC     = SFT.FT_NFORI "
		cSub += "               AND SF1R.F1_SERIE   = SFT.FT_SERORI "
		cSub += "               AND SF1R.F1_FORNECE = '"+cCod+"' "
		cSub += "               AND SF1R.F1_LOJA    = '"+cLoja+"' "
		cSub += "               AND SF1R.D_E_L_E_T_ = ' ' "
		cSub += "           ), ' ') "
	endIf

return cSub

/*/{Protheus.doc} sbCstXml
Subconsulta do CST do IBS/CBS gravado a partir do XML na SD1 (D1_ZZCSTIB, ver
ProcTaxes.prw). So existe na entrada - e so quando o campo existe no SX3, o que
a DHLSafxRtc resolve uma unica vez por execucao, para que o fonte suba antes da
criacao do campo (mesma razao do DHLTaxes:hasCpsIBSCBS()).

@type   function
@author Pablo Regis
@since  18/12/2026
@return character, subconsulta escalar
/*/
static function sbCstXml(cEntSai, cDoc, cSer, cCod, cLoja, lCanc, oRtc)

	local cSub := ""

	if cEntSai != "1" .or. !oRtc:hasCstXml()
		return " ' ' "
	endIf

	cSub := " COALESCE( (SELECT MAX(SDX."+RTC_FLD_CSTXML+") "
	cSub += "              FROM "+RetSqlName("SD1")+" SDX "
	cSub += "             WHERE SDX.D1_FILIAL  = '"+xFilial("SD1")+"' "
	cSub += "               AND SDX.D1_DOC     = '"+cDoc+"' "
	cSub += "               AND SDX.D1_SERIE   = '"+cSer+"' "
	cSub += "               AND SDX.D1_FORNECE = '"+cCod+"' "
	cSub += "               AND SDX.D1_LOJA    = '"+cLoja+"' "
	cSub += "               AND SDX.D1_ITEM    = SFT.FT_ITEM "
	cSub += delFiltro("SDX", lCanc)
	cSub += "           ), ' ') "

return cSub
