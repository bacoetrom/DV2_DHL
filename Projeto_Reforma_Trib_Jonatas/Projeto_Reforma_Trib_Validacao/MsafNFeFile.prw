#include "totvs.ch"
#include "rwmake.ch"
#include "dhl.ch"

#define ATTRIBUTE_NAME  1
#define ATTRIBUTE_VALUE 2 

/*/{Protheus.doc} MsafNfeFile

Monta o arquivo da Invoice Issue
	
@author Winston Dellano de Castro
@since 29/10/2014
/*/
class MsafNfeFile
	
	data cFile
	data aTags
	
	method newMsafNfeFile() constructor
	
	method addTag()
	method createTxt()
	
endClass


/*/{Protheus.doc} newMsafNfeFile

Objeto que representa o arquivo da Invoice Issue
	
@author Winston Dellano de Castro
@since 29/10/2014

@param oNFeTags, Object, Objeto do tipo MsafNfeFile
/*/
method newMsafNfeFile(oNFeTags) class MsafNfeFile
		
	::cFile := ""
	::aTags := {}
	
	if (ValType(oNFeTags) == "O")
		::addTag(oNFeTags)
	endIf

return


/*/{Protheus.doc} addTag

Adiciona um objeto tag
	
@author Winston Dellano de Castro
@since 29/10/2014

@param oTags, Object, Objeto do tipo MsafNFeTag
/*/
method addTag(oTags) class MsafNfeFile 
	aAdd(::aTags,oTags)
return


/*/{Protheus.doc} createTxt

Cria um arquivo txt com as tags disponNodebilizadas
	
@author Winston Dellano de Castro
@since 29/10/2014
/*/
method createTxt(cType,cInvoice,cSeries) class MsafNfeFile

	local lRet	  := .T.
	local nNode := 1
	
	for nNode := 1 to Len(::aTags)
		::cFile += writeTag(::aTags[nNode])
	next nNode
	
	lRet := createFile(::cFile, cType, cInvoice, cSeries)
	
return lRet


/**
* Grava os campos do arquivo texto
**/
static function writeTag(oTags)

	local oUtils	:= IpUtilsObject():newIpUtilsObject()
	local aValues   := oTags:getNodes()
	local xValue    := nil 
	local nNode     := 1
	local cTag      := ""
	local cNameTag  := oTags:getTagName()
	local lWithOpen := withOpen(cNameTag)
	local lWithEnd  := withEnd(cNameTag)
		
	if lWithOpen
		cTag += "--"+cNameTag+"_ini--;"+CRLF
	endif
	
	for nNode := 1 to Len(aValues)
		xValue := aValues[nNode][1]
		if (ValType(xValue) == "O")
			cTag += Alltrim(writeTag(xValue))
		else
			xValue := aValues[nNode][ATTRIBUTE_VALUE]
			if (ValType(xValue) == "N" .and. xValue == 0)
				cTag += DHL_NFE_FORMAT_ZERO+';'+CRLF
			else
				// INICIO Pablo Regis 28/11/2026 - saneia o valor antes de gravar a linha
				cTag += clearTxtField(oUtils:strAnyType(aValues[nNode][ATTRIBUTE_VALUE]))+';'+CRLF
				// FIM Pablo Regis 28/11/2026
			endIf	
		endIf
	next nNode
	
	if lWithEnd
		cTag += "--"+cNameTag+"_fim--;"+CRLF
	endif
	
return cTag


/*/{Protheus.doc} clearTxtField
Saneia o valor de um campo antes de gravar a linha do TXT posicional.

Decodifica as entidades XML que chegam do XML de origem e remove qualquer ";"
residual. No TXT do integrador o ";" e o terminador de campo: um ";" no meio
do valor faz o integrador ler dois campos e deslocar o bloco inteiro.

A decodificacao vem ANTES da remocao porque a propria entidade termina em ";"
(ex.: "&#39;") - o que se quer e o caractere literal, nao o descarte.

@type		Static Function
@author		Pablo Regis
@since		28/11/2026
@param		cValue, character, valor bruto do campo
@return		character, valor pronto para a linha do TXT
/*/
static function clearTxtField(cValue)

	local cRet := ""

	if ValType(cValue) == "C"
		cRet := cValue
		cRet := StrTran(cRet, "&#39;" , "'")
		cRet := StrTran(cRet, "&apos;", "'")
		cRet := StrTran(cRet, "&quot;", '"')
		cRet := StrTran(cRet, "&#34;" , '"')
		cRet := StrTran(cRet, "&lt;"  , "<")
		cRet := StrTran(cRet, "&gt;"  , ">")
		cRet := StrTran(cRet, "&amp;" , "&")	// por ultimo: evita redecodificar
		cRet := StrTran(cRet, ";"     , "")	// nenhum ";" sobra dentro do valor
		cRet := AllTrim(cRet)
	else
		cRet := cValue
	endIf

return cRet

/**
* Verifica se deve gravar "_ini" na tag
**/
static function withOpen(cNameTag)

	local lReturn := .T.

	if Empty(cNameTag) .or. Alltrim(cNameTag) == "arquivo"
		lReturn := .F.
	else
		lReturn := .T.
	endif
	
return lReturn


/**
* Verifica se deve gravar "_fim" na tag
**/
static function withEnd(cNameTag)

	local lReturn := .T.

	if Empty(cNameTag)
		lReturn := .F.
	else
		lReturn := .T.
	endif
	
return lReturn


/**
* Função responsável pela criação do arquivo final	
**/
static function createFile(cFile,cType,cInvoice,cSeries)

	local cPrefix	:= ""
	local cCnpj		:= SM0->M0_CGC
	local oLog		:= DHLLogManager():newDHLLogManager()
	local oSqlUtil	:= IpSqlObject():newIpSqlObject()
	local oFile		:= IpFileObject():newIpFileObject("")
	local oUtils	:= IpUtilsObject():newIpUtilsObject()
	local cDir		:= AllTrim(oSqlUtil:getFieldValue("SZ1","Z1_DIREXP","Z1_FILIAL = '%SZ1.FILIAL%' AND %SZ1.NOTDEL% AND SZ1.Z1_CODIGO = '" + APP_MASTERSAF_NFE + "'"))
	local cDate		:= DtoS(dDataBase)
	local cTime		:= StrTran(Time(),":","")
	local cFileName	:= ""
	local lRet		:= .T.
	local cXmlSrc := ""
	
	if cType == DHL_NFE_GENERATE_INVOICE
		cPrefix	:= "NFE"
	elseif cType == DHL_NFE_GENERATE_CANCELLATION
		cPrefix	:= "CAN"
	elseif cType == DHL_NFE_GENERATE_INUTILIZATION
		cPrefix	:= "INU"
	endIf
	
	cFileName	:= cPrefix + "_" + Alltrim(cCnpj) + "_" + cDate + "_" +cTime + "_"+Alltrim(cInvoice)+"_"+Alltrim(cSeries)+".txt"

	// INICIO Pablo Regis 30/11/2026 - grava o XML-fonte ao lado do TXT, com o mesmo
	// nome-base, para conferencia do mapeamento XML -> TXT (leiaute DFe 4.19).
	// DESLIGADO por padrao: para ligar, cadastrar o ZZ_XMLCONF no SX6 como logico .T.
	// Ine'rte no CAN e no INU, que nao fazem parse de XML e nao tem o oXmlUtil.
	// Parametro de ativação ou desativação do trecho de criação do XML Gerado pelo Protheus
	If SuperGetMV( "ZZ_GERXMLP", .F., .F. ) 
		If Type("oXmlUtil") == "O"
			cXmlSrc := oXmlUtil:getXml()
		EndIf

		If !Empty(cXmlSrc)
			If !MemoWrite(oUtils:concatDirectory(cDir, FileNoExt(cFileName) + ".xml"), cXmlSrc)
				FWLogMsg("WARN", , "BusinessObject", funName(), "", "01", ;
				"Falha ao gravar o XML de conferencia da nota " + AllTrim(cInvoice) + ;
				" serie " + AllTrim(cSeries) + " em " + AllTrim(cDir), 0, 0, {})
			EndIf
		EndIf
	EndIf
	// FIM Pablo Regis 30/11/2026
	
	oFile:setFile(oUtils:concatDirectory(cDir, cFileName))
	
	lRet	:= oFile:writeLine(cFile)
	
	if !(lRet)
		oLog:start(APP_MASTERSAF_NFE, DHL_EXPORTACAO,cDir + cFileName )
		oLog:fail("Criação do Arquivo", "Erro ao criar arquivo")
	endIf
	
return lRet

