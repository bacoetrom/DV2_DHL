#Include 'Protheus.ch'
#Include 'dhl.ch'


/*/{Protheus.doc} ValidTaxes
Processamento de Validação de Impostos

@type User Function
@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
User Function ValidTaxes()
	local aArea		:= GetArea()
	local aAreaSD1	:= SD1->(GetArea())
	local cApp		:= ""
	local lRetTax	:= .t.
	local nI		:= 0
	local oTax		:= nil
	local oSql		:= IpSqlObject():newIpSqlObject()
	local oLog 		:= DHLLogManager():newDHLLogManager()
	local lJob		:= GetRemoteType() == -1
	
	if vldTaxes()
		oTax := DHLTaxes():newDHLTaxes()
		if lJob
			cApp := retApp()
			oLog:start(cApp, DHL_IMPORTACAO, )
		endif	
		
		SD1->(dbSetOrder(1))
		for nI := 1 to len(aCols)
			if !gdDeleted(nI,,aCols)
				SD1->(dbSeek(xFilial("SD1") + SF1->(F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA) + gdFieldGet("D1_COD", nI) + gdFieldGet("D1_ITEM", nI)))
				oTax:validTaxes(nI)
			endif
		next nI
	
		lRetTax := oTax:hasError()
		if lRetTax
			if (FWUnitBusiness() == DHL_BUSINESSUNIT_PKG) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_MUL)
				oTax:updStatus()
			endif
			oTax:setMsgError()
			if lJob
				oLog:fail("ASN Confirmation", retDadosNF() + oTax:getMsgError())
			else
				if isInCallStack("u_NfSelScr")
					Aviso( "Não foi possível Classificar a NF", retDadosNF() + oTax:getMsgError(), { "OK" }, 3, )
					//Help('',1,'Não foi possível Classificar a NF',,retDadosNF() + oTax:getMsgError(),1,0,.f.)
				else
					Aviso( "Não foi possível Classificar a NF", oTax:getMsgError(), { "OK" }, 3, )
				endif
			endif
		else
			oLog:success()
		endif
		
		RestArea(aAreaSD1)
		RestArea(aArea)
	else
		lRetTax := .f.
	endif

Return (!lRetTax)


/*
** Retorna a Aplicação de acordo com a filial logada
*/
static function retApp()
	local cRet := ""
	
	if (FWUnitBusiness() == DHL_BUSINESSUNIT_PKG) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_MUL)
		cRet := APP_NULOGY
	else
		cRet := APP_DLX
	endif
	
return (cRet)


/*
** Organiza informação para inserir no log
*/ 
static function retDadosNF()
	local cRet := ""
	
	cRet += "Filial: " + alltrim(SF1->F1_FILIAL) + CRLF
	cRet += "NF: " + alltrim(SF1->F1_DOC)
	cRet += " Série: " + alltrim(SF1->F1_SERIE) + CRLF
	
return (cRet)


/*
** Verifica se NF deverá ser validada
*/
static function vldTaxes()
	local lRet 		:= .f.
	local aAreaSD1	:= SD1->(GetArea())
	
	if SD1->(dbSeek(xFilial("SD1") + SF1->(F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA)))
		if SD1->D1_ZZTOTAL > 0
			lRet := .t.
		endif
	endif
	
	RestArea(aAreaSD1)
	
return (lRet)


/*/{Protheus.doc} ValTaxIBS
Validação de IBS/CBS do XML x Configurador de Tributos (F2D), após a gravação da
NF de entrada (chamada pelo MT103FIM). Não bloqueia: avisa o usuário ou, em job,
grava alerta no log SZ2. Ligada pelo parâmetro ZZ_VLDIBSC (padrão .F.).
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 23/11/2026
/*/
User Function ValTaxIBS()
	local aArea	:= GetArea()
	local oTax	:= DHLTaxes():newDHLTaxes()
	local oSql	:= nil
	local oLog	:= nil
	local lJob	:= GetRemoteType() == -1

	if !GetNewPar("ZZ_VLDIBSC", .F.) .or. !oTax:hasCpsIBSCBS()
		return
	endif

	oSql := IpSqlObject():newIpSqlObject()
	oSql:newAlias(qryIbsCbs())
	while oSql:notIsEof()
		oTax:validIbsCbs(oSql:getValue("D1_ITEM"), oSql:getValue("D1_ZZCSTIB"),;
			oSql:getValue("D1_ZZIBSUF"), oSql:getValue("D1_ZZIBSMU"), oSql:getValue("D1_ZZVLCBS"),;
			oSql:getValue("IBSUF_VALOR"), oSql:getValue("IBSMUN_VALOR"), oSql:getValue("CBS_VALOR"))
		oSql:skip()
	end
	oSql:close()

	if oTax:hasErrIbsCbs()
		oTax:setMsgError()
		if lJob
			oLog := DHLLogManager():newDHLLogManager()
			oLog:start(retApp(), DHL_IMPORTACAO, )
			oLog:warn("Divergência IBS/CBS", retDadosNF() + oTax:getMsgError())
		else
			Aviso("Divergência de IBS/CBS (NF já gravada)", retDadosNF() + oTax:getMsgError(), { "OK" }, 3, )
		endif
	endif

	RestArea(aArea)
return


/*
** IBS/CBS do XML (SD1) x Configurador de Tributos (F2D) por item da NF posicionada
** Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
** Mesmo padrão de leitura da F2D do DHLIdManager (D1_IDTRIB e ZZ_TRIB*)
*/
static function qryIbsCbs()
	local cQuery	:= ""
	local cTribUF	:= SuperGetMv("ZZ_TRIBSUF", .F., "TR0002")
	local cTribMun	:= SuperGetMv("ZZ_TRIBSMU", .F., "TR0003")
	local cTribCBS	:= SuperGetMv("ZZ_TRIBCBS", .F., "TR0001")

	cQuery := " SELECT D1_ITEM, D1_ZZCSTIB, D1_ZZIBSUF, D1_ZZIBSMU, D1_ZZVLCBS, "
	cQuery += "        NVL(IBSUF.F2D_VALOR, 0) IBSUF_VALOR, "
	cQuery += "        NVL(IBSMUN.F2D_VALOR, 0) IBSMUN_VALOR, "
	cQuery += "        NVL(CBS.F2D_VALOR, 0) CBS_VALOR "
	cQuery += " FROM %SD1.SQLNAME% "
	cQuery += " OUTER APPLY ( SELECT F2D_VALOR FROM %F2D.SQLNAME% WHERE F2D_FILIAL = D1_FILIAL "
	cQuery += "     AND F2D_IDREL = D1_IDTRIB AND F2D_TABELA = 'SD1' AND F2D_TRIB = '" + cTribUF + "' AND %F2D.NOTDEL% ) IBSUF "
	cQuery += " OUTER APPLY ( SELECT F2D_VALOR FROM %F2D.SQLNAME% WHERE F2D_FILIAL = D1_FILIAL "
	cQuery += "     AND F2D_IDREL = D1_IDTRIB AND F2D_TABELA = 'SD1' AND F2D_TRIB = '" + cTribMun + "' AND %F2D.NOTDEL% ) IBSMUN "
	cQuery += " OUTER APPLY ( SELECT F2D_VALOR FROM %F2D.SQLNAME% WHERE F2D_FILIAL = D1_FILIAL "
	cQuery += "     AND F2D_IDREL = D1_IDTRIB AND F2D_TABELA = 'SD1' AND F2D_TRIB = '" + cTribCBS + "' AND %F2D.NOTDEL% ) CBS "
	cQuery += " WHERE %SD1.XFILIAL% AND D1_DOC = '" + SF1->F1_DOC + "' AND D1_SERIE = '" + SF1->F1_SERIE + "' "
	cQuery += "   AND D1_FORNECE = '" + SF1->F1_FORNECE + "' AND D1_LOJA = '" + SF1->F1_LOJA + "' AND %SD1.NOTDEL% "
	cQuery += " ORDER BY D1_ITEM "
return (cQuery)
