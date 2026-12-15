#include 'totvs.ch'
#include 'dhl.ch'


/*/{Protheus.doc} DHLTaxes
Classe para Validação de Impostos

@type class
@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
class DHLTaxes
	data oXml
	data lError
	data aMsgError
	data cMsg
	data nTolVlrIMp
	data nTolIbsCbs	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
	data lErrIbsCbs	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani

	method newDHLTaxes(oDetXml) CONSTRUCTOR
	
	method getXml()
	method setXml()
	
	method getTax(cTax)
	method getTotal()
	method getIcms()
	method getIPI()
	method getQuant()
	method getIbsUF()
	method getIbsMUN()
	method getCBS()
	method getBaseIBSCBS()	//Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani (substitui getCBSIBSTOT)
	method hasIBSCBS()		//Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	method hasGIBSCBS()		//Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	method getCstIBSCBS()	//Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	method getClassTrib()	//Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	
	method getValorToler()
	method setValorToler()
	
	method hasError()
	method setError()
	method hasErrIbsCbs()	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
	method hasCpsIBSCBS()	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
	
	method getMsgError()
	method setMsgError()
	
	method getArrayError()
	method addMsgError()
	
	method pathImcs00()
	method pathImcs10()
	method pathImcs20()
	method pathImcs51()
	method pathImcs70()
	method pathImcs90()

	method pathIBSUF() //Adicionado - Gustavo Ricci - 05/11/2025
	method pathIBSMUN() //Adicionado - Gustavo Ricci - 05/11/2025
	method pathCBS() //Adicionado - Gustavo Ricci - 05/11/2025
	method pathBaseIBSCBS() //Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani (substitui pathCBSIBSTOT)
	method pathIBSCBS() //Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	method pathGIBSCBS() //Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	method pathCstIBSCBS() //Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	method pathClassTrib() //Ajuste Reforma 2027 - 17/11/2026 - @author Jônatas Fraidemberge Andriani
	
	method validTaxes()
	method validTotal()
	method validIcms()
	method validIpi()
	method validIbsCbs()	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
	
	method updStatus()

endclass


/*/{Protheus.doc} newDHLTaxes
Método Construtor

@type class
@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method newDHLTaxes(oDetXml) class DHLTaxes
	default oDetXml := nil
	
	::oXml 		:= oDetXml
	::cMsg		:= ""
	::lError	:= .f.
	::aMsgError := {}
	::nTolVlrIMp:= GetNewPar("ZZ_TOLVIMP", 0)
	::lErrIbsCbs:= .f.								//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
	::nTolIbsCbs:= GetNewPar("ZZ_TOLIBSC", 0.01)	//Ajuste Reforma 2027 - tolerância própria: alíquotas de 0,05% geram diferença de centavo
	
return


method getXml() class DHLTaxes
return (::oXml)


method setXml(oXml) class DHLTaxes
	::oXml := oXml
return


method getValorToler() class DHLTaxes	
return ::nTolVlrIMp


method setValorToler(nTolVlrIMp) class DHLTaxes	
	::nTolVlrIMp := nTolVlrIMp
return


method hasError() class DHLTaxes	
return ::lError


method setError(lError) class DHLTaxes
	::lError := lError
return	


method getArrayError() class DHLTaxes	
return aClone(::aMsgError)


method addMsgError(cItem, cTax, cMsgError) class DHLTaxes
	aadd(::aMsgError, {cItem, cTax, cMsgError})
return	


/*/{Protheus.doc} getTax
Coleta o imposto XML

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
@return Caracter Valor do Imposto XML
/*/
method getTax(cTax) class DHLTaxes
	local cRet := ""
	
	if upper(alltrim(cTax)) == "ICMS"
		cRet :=  ::getIcms()
	elseif upper(alltrim(cTax)) == "IPI"
		cRet := ::getIPI()
	endif   

return (cRet)


/*/{Protheus.doc} getTotal
Coleta o total do produto XML

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
@return Caracter Valor do Produto XML
/*/
method getTotal() class DHLTaxes
	local cPath := "_PROD:_VPROD:TEXT"
	local cRet	:= ""
	private oXml := ::getXml()
	
	if type("oXml:" + cPath) == "U"
		cRet := '0'
	else
		cRet := &("oXml:" + cPath)
	endif

return (cRet)


/*/{Protheus.doc} getIcms
Coleta o total do ICMS para item do XML

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
@return Caracter Valor do ICMS para item do XML
/*/
method getIcms() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()
	
	if type("oXml:" + ::pathImcs00()) == "C"
		cRet := &("oXml:" + ::pathImcs00())
	elseif type("oXml:" + ::pathImcs10()) == "C"
		cRet := &("oXml:" + ::pathImcs10())
	elseif type("oXml:" + ::pathImcs20()) == "C"
		cRet := &("oXml:" + ::pathImcs20())
	elseif type("oXml:" + ::pathImcs51()) == "C"
		cRet := &("oXml:" + ::pathImcs51())
	elseif type("oXml:" + ::pathImcs70()) == "C"
		cRet := &("oXml:" + ::pathImcs70())
	elseif type("oXml:" + ::pathImcs90()) == "C"
		cRet := &("oXml:" + ::pathImcs90())
	else
		cRet := '0'
	endif

return (cRet)


/*/{Protheus.doc} getIPI
Coleta o total do IPI para item do XML

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
@return Caracter Valor do IPI para item do XML
/*/
method getIPI() class DHLTaxes
	local cPath := "_IMPOSTO:_IPI:_IPITRIB:_VIPI:TEXT"
	local cRet	:= ""
	private oXml := ::getXml()
	
	if type("oXml:" + cPath) == "U"
		cRet := '0'
	else
		cRet := &("oXml:" + cPath)
	endif

return (cRet)

/*/{Protheus.doc} getIBSUF
Coleta o total do IBSUF para item do XML
/*/
method getIBSUF() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()
	
	if type("oXml:" + ::pathIBSUF()) == "C"
		cRet := &("oXml:" + ::pathIBSUF())
	else
		cRet := '0'
	endif

return (cRet)

/*/{Protheus.doc} getIBSMUN
Coleta o total do IBSUF para item do XML
/*/
method getIBSMUN() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()
	
	if type("oXml:" + ::pathIBSMUN()) == "C"
		cRet := &("oXml:" + ::pathIBSMUN())
	else
		cRet := '0'
	endif

return (cRet)

/*/{Protheus.doc} getCBS
Coleta o total do CBS para item do XML
/*/
method getCBS() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()
	
	if type("oXml:" + ::pathCBS()) == "C"
		cRet := &("oXml:" + ::pathCBS())
	else
		cRet := '0'
	endif

return (cRet)

/*/{Protheus.doc} getBaseIBSCBS
Coleta a base de cálculo do IBS/CBS do item do XML (gIBSCBS/vBC)
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 17/11/2026
/*/
method getBaseIBSCBS() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()
	
	if type("oXml:" + ::pathBaseIBSCBS()) == "C"
		cRet := &("oXml:" + ::pathBaseIBSCBS())
	else
		cRet := '0'
	endif

return (cRet)


/*/{Protheus.doc} hasIBSCBS
Indica se o item do XML traz o grupo IBSCBS (CST e cClassTrib).
Notas anteriores à obrigatoriedade podem vir sem o grupo:
ausência não deve ser tratada como valor zero.
Para saber se há valores de IBS/CBS no item, usar hasGIBSCBS.
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 17/11/2026
/*/
method hasIBSCBS() class DHLTaxes
	private oXml := ::getXml()
return (type("oXml:" + ::pathIBSCBS()) == "O")


/*/{Protheus.doc} hasGIBSCBS
Indica se o item do XML traz o grupo gIBSCBS (valores de IBS UF, IBS Mun e CBS).
Pela tabela de CST v1.71, não trazem gIBSCBS: CST 400, 410 e 820 (sem grupo),
620 (gIBSCBSMono), 800 (gTransfCred), 810 (gCredPresIBSZFM) e 811 (gAjusteCompet).
Ex.: débito 03 (CST 811) e débito 07 (CST 410).
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 17/11/2026
/*/
method hasGIBSCBS() class DHLTaxes
	private oXml := ::getXml()
return (type("oXml:" + ::pathGIBSCBS()) == "O")


/*/{Protheus.doc} getCstIBSCBS
Coleta o CST do IBS/CBS do item do XML
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 17/11/2026
/*/
method getCstIBSCBS() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()

	if type("oXml:" + ::pathCstIBSCBS()) == "C"
		cRet := &("oXml:" + ::pathCstIBSCBS())
	endif

return (cRet)


/*/{Protheus.doc} getClassTrib
Coleta o cClassTrib do item do XML
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 17/11/2026
/*/
method getClassTrib() class DHLTaxes
	local cRet := ""
	private oXml := ::getXml()

	if type("oXml:" + ::pathClassTrib()) == "C"
		cRet := &("oXml:" + ::pathClassTrib())
	endif

return (cRet)

/*/{Protheus.doc} getQuant
Coleta a quantidade do item do XML

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
@return Caracter Quantidade do item do XML
/*/
method getQuant() class DHLTaxes
	local cPath := "_PROD:_QCOM:TEXT"
	local cRet	:= ""
	private oXml := ::getXml()
	
	if type("oXml:" + cPath) == "U"
		cRet := '0'
	else
		cRet := &("oXml:" + cPath)
	endif

return (cRet)


method pathImcs00() class DHLTaxes
return "_IMPOSTO:_ICMS:_ICMS00:_VICMS:TEXT"


method pathImcs10() class DHLTaxes
return "_IMPOSTO:_ICMS:_ICMS10:_VICMS:TEXT"


method pathImcs20() class DHLTaxes
return "_IMPOSTO:_ICMS:_ICMS20:_VICMS:TEXT"


method pathImcs51() class DHLTaxes
return "_IMPOSTO:_ICMS:_ICMS51:_VICMS:TEXT"


method pathImcs70() class DHLTaxes
return "_IMPOSTO:_ICMS:_ICMS70:_VICMS:TEXT"


method pathImcs90() class DHLTaxes
return "_IMPOSTO:_ICMS:_ICMS90:_VICMS:TEXT"

// Ajuste Reforma 2027 - 17/11/2026
// @author Jônatas Fraidemberge Andriani
// Leiaute NT 2025.002 v1.53 (det/imposto):
// IBSCBS/{CST, cClassTrib, gIBSCBS/{vBC, gIBSUF/vIBSUF, gIBSMun/vIBSMun, vIBS, gCBS/vCBS}}
method pathIBSUF() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_GIBSCBS:_GIBSUF:_VIBSUF:TEXT"

method pathIBSMUN() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_GIBSCBS:_GIBSMUN:_VIBSMUN:TEXT"

method pathCBS() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_GIBSCBS:_GCBS:_VCBS:TEXT"

method pathBaseIBSCBS() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_GIBSCBS:_VBC:TEXT"

method pathIBSCBS() class DHLTaxes
return "_IMPOSTO:_IBSCBS"

method pathGIBSCBS() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_GIBSCBS"

method pathCstIBSCBS() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_CST:TEXT"

method pathClassTrib() class DHLTaxes
return "_IMPOSTO:_IBSCBS:_CCLASSTRIB:TEXT"
/*/{Protheus.doc} validTaxes
Valida Total e Impostos 

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method validTaxes(nLinha) class DHLTaxes
	default nLinha := 0

	::validTotal(nLinha)
	::validIcms(nLinha)
	::validIpi(nLinha)	
return


/*/{Protheus.doc} validTotal
Validação de Total do Produto

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method validTotal(nLinha) class DHLTaxes
	local nDif 		:= 0  
	local nValTot	:= 0
	
	if nLinha > 0
		nValTot := gdFieldGet("D1_TOTAL", nLinha)
		nDif := abs(nValTot - SD1->D1_ZZTOTAL)
	else
		nDif := abs(SD1->D1_TOTAL - SD1->D1_ZZTOTAL)
	endif
	if nDif > ::getValorToler()
		::setError(.T.)
		::addMsgError(SD1->D1_ITEM, "TOT", "Item "+SD1->D1_ITEM+" (C): Valor XML " + alltrim(Transform( SD1->D1_ZZTOTAL, "@E 9,999,999,999,999.99")) + ;
			" Valor Sistema " + alltrim(Transform(nValTot,"@E 9,999,999,999,999.99")))
	endif
return


/*/{Protheus.doc} validIcms
Validação de ICMS

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method validIcms(nLinha) class DHLTaxes
	local nDif 		:= 0  
	local nValIcms	:= 0
	
	if nLinha > 0
		nValIcms := gdFieldGet("D1_VALICM", nLinha)
		nDif := abs(nValIcms - SD1->D1_ZZVLICM)
	else
		nDif := abs(SD1->D1_VALICM - SD1->D1_ZZVLICM)
	endif
	
	if nDif > ::getValorToler()
		::setError(.T.)
		::addMsgError(SD1->D1_ITEM, "ICM", "Item "+SD1->D1_ITEM+" (B): Valor XML " + alltrim(Transform( SD1->D1_ZZVLICM, "@E 9,999,999,999,999.99")) + ;
			" Valor Sistema " + alltrim(Transform(nValIcms, "@E 9,999,999,999,999.99")))
	endif
return


/*/{Protheus.doc} validIpi
Validação de IPI

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method validIpi(nLinha) class DHLTaxes
	local nDif 		:= 0  
	local nValIpi	:= 0
	
	if nLinha > 0
		nValIpi	:= gdFieldGet("D1_VALIPI", nLinha)
		nDif := abs(nValIpi - SD1->D1_ZZVLIPI)
	else
		nDif := abs(SD1->D1_VALIPI - SD1->D1_ZZVLIPI)
	endif
	
	if nDif > ::getValorToler()
		::setError(.T.)
		::addMsgError(SD1->D1_ITEM, "IPI", "Item "+SD1->D1_ITEM+" (A): Valor XML " + alltrim(Transform( SD1->D1_ZZVLIPI, "@E 9,999,999,999,999.99")) + ;
			" Valor Sistema " + alltrim(Transform(nValIpi, "@E 9,999,999,999,999.99")))
	endif
return


/*/{Protheus.doc} validIbsCbs
Compara IBS UF, IBS Município e CBS do XML (gravados pelo ProcTaxes) com o
calculado pelo Configurador de Tributos. Usa tolerância própria (ZZ_TOLIBSC).
Não valida: item sem grupo IBSCBS no XML (CST vazio) e CST cujos valores vêm
em outros grupos: 620 (monofásico), 800 (transf. crédito), 810 (crédito presumido ZFM)
e 811 (ajuste de competência). CST 400/410/820: o esperado no sistema é zero.
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 23/11/2026
/*/
method validIbsCbs(cItem, cCst, nXmlUF, nXmlMun, nXmlCbs, nSysUF, nSysMun, nSysCbs) class DHLTaxes
	local aComp	:= {}
	local nI	:= 0

	cCst := alltrim(cCst)

	if empty(cCst) .or. (cCst $ "620|800|810|811")
		return
	endif

	aadd(aComp, {"IBU", "D", "IBS UF"       , nXmlUF , nSysUF })
	aadd(aComp, {"IBM", "E", "IBS Município", nXmlMun, nSysMun})
	aadd(aComp, {"CBS", "F", "CBS"          , nXmlCbs, nSysCbs})

	for nI := 1 to len(aComp)
		if abs(aComp[nI,4] - aComp[nI,5]) > ::nTolIbsCbs
			::lErrIbsCbs := .T.
			::addMsgError(cItem, aComp[nI,1], "Item "+alltrim(cItem)+" ("+aComp[nI,2]+"): "+aComp[nI,3]+;
				" Valor XML " + alltrim(Transform(aComp[nI,4], "@E 9,999,999,999,999.99")) + ;
				" Valor Sistema " + alltrim(Transform(aComp[nI,5], "@E 9,999,999,999,999.99")))
		endif
	next nI
return


/*/{Protheus.doc} hasErrIbsCbs
Indica se a validação de IBS/CBS encontrou diferença.
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 23/11/2026
/*/
method hasErrIbsCbs() class DHLTaxes
return (::lErrIbsCbs)


/*/{Protheus.doc} hasCpsIBSCBS
Indica se os campos D1_ZZCSTIB, D1_ZZIBSUF, D1_ZZIBSMU e D1_ZZVLCBS existem no SX3.
Permite subir os fontes antes da criação dos campos.
Ajuste Reforma 2027

@author Jônatas Fraidemberge Andriani
@since 23/11/2026
/*/
method hasCpsIBSCBS() class DHLTaxes
	local aCpos	:= {"D1_ZZCSTIB", "D1_ZZIBSUF", "D1_ZZIBSMU", "D1_ZZVLCBS"}
	local lRet	:= .T.
	local nI	:= 0

	for nI := 1 to len(aCpos)
		if empty(GetSx3Cache(aCpos[nI], "X3_CAMPO"))
			lRet := .F.
			exit
		endif
	next nI
return (lRet)


/*/{Protheus.doc} setMsgError
Estrutura mensagem de erro para mostrar ao usuário

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method setMsgError() class DHLTaxes
	local cMsg		:= ""
	local cMsgAux	:= ""
	local nI		:= 0 
	local aMsgs 	:= ::getArrayError()
	local lIpi		:= ascan(aMsgs, { |x| alltrim(x[2]) == "IPI"}) > 0
	local lIcm  	:= ascan(aMsgs, { |x| alltrim(x[2]) == "ICM"}) > 0
	local lTot		:= ascan(aMsgs, { |x| alltrim(x[2]) == "TOT"}) > 0
	local lIbsCbs	:= ascan(aMsgs, { |x| alltrim(x[2]) $ "IBU|IBM|CBS"}) > 0	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
	
	if ::hasError() .or. ::hasErrIbsCbs()	//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
		if lIpi 
			cMsg := "VALOR IPI(A)"
		endif
		if lIcm
			if empty(cMsg)
				cMsg := "VALOR ICMS(B)"
			else
				cMsg += " e/ou VALOR ICMS(B)"
			endif
		endif
		if lTot
			if empty(cMsg)
				cMsg := "VALOR TOTAL(C)"
			else
				cMsg += " e/ou VALOR TOTAL(C)"
			endif
		endif
		//Ajuste Reforma 2027 - 23/11/2026 - @author Jônatas Fraidemberge Andriani
		if lIbsCbs
			if empty(cMsg)
				cMsg := "VALOR IBS/CBS(D/E/F)"
			else
				cMsg += " e/ou VALOR IBS/CBS(D/E/F)"
			endif
		endif
		
		cMsg += " do(s) item(ns)"
		
		for nI:=1 to len(aMsgs)
			if !(alltrim(aMsgs[nI,1]) $ cMsg)
				cMsg 	+= alltrim(aMsgs[nI,1]) + ", "
			endif
			cMsgAux	+= alltrim(aMsgs[nI,3]) + CRLF
		next nI
		
		cMsg += "estão com diferenças. " + CRLF + CRLF + cMsgAux
		
		::cMsg := cMsg
	endif
return  


method getMsgError() class DHLTaxes
return (::cMsg)


/*/{Protheus.doc} updStatus
Atualiza status do documento.

@author Thiago Meschiatti
@since 06/04/2016
@version 1.0
/*/
method updStatus() class DHLTaxes
	local oSql	:= IpSqlObject():newIpSqlObject()
	
	oSql:update("SF1", "F1_ZZSTATU = '"+ DHL_DOC_CONFIRMACAO_NEGADA+"' ", "%SF1.XFILIAL% AND F1_DOC = '"+SF1->F1_DOC+"' "+;
								   " AND F1_SERIE = '"+SF1->F1_SERIE+"' AND F1_FORNECE = '"+SF1->F1_FORNECE+"' AND F1_LOJA = '"+SF1->F1_LOJA+"'")
return
