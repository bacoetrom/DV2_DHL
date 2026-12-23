
//TODO Concluir implementação dos Valores da tag Icms_Tot

#include "totvs.ch"
#include "dhl.ch"

/*
* INICIO Pablo Regis 21/11/2026 - nomes dos marcadores novos do TXT Mastersaf.
* Isolados aqui porque o leiaute posicional 2027 ainda nao foi recebido: a
* confirmacao vira alteracao de 1 token em 1 lugar, nao cacada por literais.
*
* ALTERADO Pablo Regis 27/11/2026 - o leiaute oficial CHEGOU: planilha
* ONESOURCEDFE_Layout_NFe_NFCe_4_00v4_19.xlsx, aba "Envio NFe_NFCe - 4.00 -DFe
* 4.19", documentada em plan/Layout_Envio_NFe_NFCe_4.00_DFe_4.19.md. Todas as
* grafias abaixo passaram a ser conferidas contra ela, e nao mais inferidas.
*   - DFeReferenciado (325i): a grafia do ajuste Agility ("dfe_referenciado")
*     estava ERRADA. O leiaute grava --DFeReferenciado_ini--.
*   - vProdLiqTot (326a): nao e bloco, e CAMPO do grupo total. O define foi
*     retirado porque campo inline nao tem marcador.
*/
#define MSA_TAG_DFEREF      "DFeReferenciado"    // 325i  - leiaute DFe 4.19
#define MSA_TAG_IS          "IS"
#define MSA_TAG_ISTOT       "ISTot"
#define MSA_TAG_AJUSTCOMP   "gAjusteCompet"
#define MSA_TAG_ESTCRED     "gEstornoCred"
#define MSA_TAG_ICMSPREV   "ICMS_Previsto"      // 245b.01 - leiaute DFe 4.19
#define MSA_TAG_SEQLIQ      "sequencia_XML_liq"  // 110.01 - leiaute DFe 4.19
/* FIM Pablo Regis 21/11/2026 */


#define EMPTY_VALUE 			Space(1)    

Static nTIPIDevol	:= 0
 
/*/{Protheus.doc} ProcMsaNFe

Geração dos Arquivos Mastersaf NFe
	
@author Winston Dellano de Castro / Diego de Angelo
@since 20/10/2014

@param cKey		, String	, Chave da NFE
@param cType	, String	, Informa o tipo (1=Saída e 2=Entrada)
@param cSeries	, String	, Série da Nota 
@param cInvoice	, String	, Documento 
@param cCustSupl, String	, Cliente / Fornecedor
@param cBranch	, String	, Loja
/*/
user function ProcMsaNFe(oXml, cKey, cType, cSeries, cInvoice, cCustSupl, cBranch)
	
	local lRet			:= .T.
	local lSerCont		:= aScan(separa(GetNewPar("ZZ_SERCONT", ""), ";"), {|x| x == upper(alltrim(cSeries))}) > 0
	local cTxtFile   	:= ""
	local dDataRTC		:= SuperGetMv('MV_RTC55',.f.,stod('20260105')) //Data de imlantação da reforma tributária em produção
	
	private cTypeInv	:= cType
	private oTxtFile 	:= nil
	private oArquivo 	:= MsafNFeTag():newMsafNFeTag("arquivo")
	private oXmlUtil	:= oXml
	private cKeyInv		:= cKey
	private cNrInvoice	:= cInvoice
	private cNrSeries	:= cSeries
	private cCodSupCust	:= cCustSupl
	private cCodBranch	:= cBranch
	private	nVOutros	:= 0
	private oDetProd	:= Nil
	private lRefTribCo	:= dDataBase >= dDataRTC
	private lRtcVOutro	:= SuperGetMv("ZZ_RCOVOUT", .F., .T.)
	private aRtcIbsCbs	:= {}
	// INICIO Pablo Regis 15/12/2026 - origem do IBS/CBS somado ao vOutro.
	// AG2 continua lendo da SZA/SZB (IP_040 enviado pelo SAP). As demais
	// filiais passam a ler vIBSUF, vIBSMun e vCBS das tags do proprio XML.
	private lRtcSZB		:= (FwUnitBusiness() == DHL_BUSINESSUNIT_AG2)
	// FIM Pablo Regis 15/12/2026
	// INICIO Pablo Regis 18/12/2026 - codigos do tributo lidos UMA vez (SonarQube G2).
	// O DoICMSPrev() chamava GetNewPar a cada item. Mesmo padrao ja adotado no
	// ProcRCOMsa e no ProcRSymbMsa.
	//   ZZ_TRIBPRE: codigo do imposto proprio do ICMS previsto no XML do padrao novo
	//               (pacote DSERTSS1-45525), default "ICMSPREVISTOPAGTOANTECIP".
	//   ZZ_TRIBICM: codigo do ICMS, usado no fallback do caminho antigo.
	private cRtcTaxIcm	:= GetNewPar("ZZ_TRIBICM", "ICMS")
	private cRtcTaxIcmP	:= GetNewPar("ZZ_TRIBPRE", "ICMSPREVISTOPAGTOANTECIP")
	// FIM Pablo Regis 18/12/2026

	cTxtFile := "" //ajuste Denis Dias | 10/06/2018 - anterior sem atribuição
	// INICIO Pablo Regis 18/11/2026 - Auditoria de tags da Reforma Tributaria, controle
	// compensatorio da PREMISSA-01 do plano. Nao altera o XML nem o TXT: apenas registra
	// em log a tag esperada que nao veio do XmlNfeSef. Inerte antes da data de MV_RTC55
	// U_DHLRtcTagAudit(oXmlUtil, cNrInvoice, cNrSeries)
	// FIM Pablo Regis 18/11/2026

		// unica vez (usado na tag vOutro do item e no total vOutro do ICMSTot)
	// INICIO Pablo Regis 15/12/2026 - so a AG2 consulta SZA/SZB. Nas demais
	// filiais o aRtcIbsCbs fica vazio e a leitura vem do XML (RtcIbsCbsXml)
	if lRefTribCo .and. lRtcVOutro .and. lRtcSZB
		aRtcIbsCbs := RcoIbsCbs(cNrInvoice, cNrSeries)
	endif
	// FIM Pablo Regis 15/12/2026

	if !lSerCont
		mountTags()     		                                      	
	
		oTxtFile := MsafNfeFile():newMsafNfeFile(oArquivo)
		
		lRet := oTxtFile:createTxt(DHL_NFE_GENERATE_INVOICE, cNrInvoice, cNrSeries)
	endif

	if lRet
		recordKeyNfe()
	endIf
	
return lRet

/**
* Cria as Instancias do MsafNFetag que representam o xml da nota fiscal
**/
Static Function MountTags()

	SetPrvt("oNota,oVersao,oInf_NFe,oIde,oX_Contingencia,oNfReferenciada,oRef_NFe,oRef_NFP,oRefCTe,oRef_ECF,oEmit,OX_Emitente,oCRT,oAvulsa,oDeST,oEnder_Dest,oIndIEDest,oRetirada,oXIE_Emitente,oEmitEnder,oXIE_Emitente,oIcms_st10,oIcms_st70,oContExt")
	SetPrvt("oEntrega,oAut_XML,oTotal,oIcms_Tot,oIssqn_Tot,oRet_Trib,oInf_Transporte,oTransp,oTransporta,oRet_Transp,oX_Transp_Diversos,oVeic_Transp,oReboque,oVagao,oSeqXML,oRastroProd,oIcms90_icms")
	SetPrvt("oVolume,oLacre,oCobr,oFat,oDuplicata,oPag,oCard,oInf_Adic,oUso_livre_c,oUso_livre_f,oProc_referenciado,oExporta,oCompra,oCana,oCana_forn_diario,oCana_deducao,oIcms_psn201")
	//SetPrvt("oVolume,oLacre,oPag,oCard,oInf_Adic,oUso_livre_c,oUso_livre_f,oProc_referenciado,oExporta,oCompra,oCana,oCana_forn_diario,oCana_deducao,oIcms_psn201")
	SetPrvt("oTotDed,oParam_gerais,oContingencia_externa,oUsuarioEmitente,oItem_nota,oDet,oProd,oNve,oEXTIPI,oDi,oAdi,oDet_Export,oExport_Ind,oXPed,oProd_especifico,oVeic_Prod,oMedicamento,oTroco")
	SetPrvt("oArmamento,oComb,oCide,oEncerrante,oNRecopi,oImpostos,oICMS,oIcms_00,oIcms_10,oIcms_20,oX_icms20_deson,oIcms_30,oX_icms30_deson,oIcms_40,oX_icms40_deson,oIcms_51,oIcms_60")
	SetPrvt("oX_icms60_retido,oIcms_70,oX_icms70_deson,oIcms_90,oX_icms90_icms,oX_icms90_icmsst,oX_icms90_deson,oIcms_Part,oIcms_st,oIcms_sn101,oIcms_sn102,oIcms_sn201")
	SetPrvt("oIcms_sn202,oIcms_sn500,oX_sn500_retido,oIcms_sn900,oX_sn900_icms,oX_sn900_icmsst,oX_sn900_credito,oIcmsUf,oIPI,oIpi_trib,oX_ipi_aliq,oX_ipi_unid,oIpi_nt,oII,oPIS")
	SetPrvt("oPis_aliq,oPis_qtde,oPis_nt,oPis_outr,oX_pis_percent,oX_pis_valor,oPISST,oPis_st,oX_pisst_percent,oX_pisst_valor,oCOFINS,oCofins_aliq,oCofins_qtde,oPisst_valorf")
	SetPrvt("oCofins_nt,oCofins_outr,oX_cofinsoutr_percent,oX_cofinsoutr_valor,oCOFINSST,oCofins_st,oX_cofinsst_percent,oX_cofinsst_valor,oISSQN,oImposto_devol,oIpi_devol,oInf_adicionais,oCofinsst_valorf,oPag_valorf,oDetPag, oxIcms_st, oSeq_IcmsSt")
	SetPrvt("oInf_RespTec, oSeq_RespTec")
	SetPrvt("oIBSCBS,ogIBSCBS,ogIBSUF,ogIBSUFDif,ogIBSUFDevTrib,ogIBSUFRed,ogIBSMu,ogIBSMuDif,ogIBSMuDevTrib,ogIBSMuRed,ogCBS,ogCBSDif,ogCBSDevTrib,ogCBSRed,ogTribRegular,ogIBSCredPres,ogCBSCredPres,ogTribCompraGov,ogIBSCBSMon,ogMonPadrao,ogMonReten,ogMonRet,ogIBCBMonAttrib,ogTransfCred,ogCredPresIBSZFM,oIBSCBSTot,ogIBSTot,ogIBSUFTot,ogIBSMuTot,ogIBSTotAttrib,ogCBSTot,ogMonTot,ovNFTot,oIcms_02,oXIcmsSt10Des,oIcms_15,oIcms_53,oIcms_61,oXIcmsSt70Des,oXIcmsSt90Des,oIcmsParAttrib,oPBio,oObsItem,oObsCont,oObsFisco,ovItem,oIS,ogAjusteCompet,ogEstornoCred,oICMSPrevAnt,oDfe_referenciado,oSeqXmlLiq,ogEstCredTot,ovProdLiqTot,oISTot")
	// INICIO Pablo Regis 27/11/2026 - blocos novos do leiaute DFe 4.19.
	// ogMonDif saiu da lista: o gMonoDif foi removido do leiaute 4.19.
	SetPrvt("oSIBSMono,oSCBSMono,ogIBSMonoAdRem,ogIBSMonoAdVal,ogCBSMonoAdRem,ogCBSMonoAdVal,ogpBioDif")
	SetPrvt("oSCredPres,ogCredPresOper,oSeqSeletivo,ogPgtoVinc,ogPgto")
	// FIM Pablo Regis 27/11/2026
		
	DoNota()
	DoVersaoLayout()
	DoInfNFe()
	DoParamGerais()
	DoContingenciaExterna() 
	DoSeqContExt()
	DoIde()
	DoXContingencia()
	// INICIO Pablo Regis 02/12/2026 - DoAllRef() passou a ser chamado DENTRO do
	// DoAllRefDet(). O DoAllRef nao foi alterado: o DoAllRefDet delega a ele
	// sempre que o XML traz <ide><NFRef>, e so monta o grupo por conta propria
	// quando a referencia vier no item, em <det><DFeReferenciado>.
	DoAllRefDet()
	// FIM Pablo Regis 02/12/2026
	DoEmit()
	DoEndEmit()			//Alterado por Denis Dias | 10/06/2018 - Alterada a posição de chamada da function para montagem direta dos dados
	DoSeqEndEmit()		//Alterado por Denis Dias | 15/06/2018 - Alterada a posição de chamada da function para montagem direta dos dados
	DoXEmitente()
	DoCRT()
	DoAvulsa()
	DoDeST()
	DoEnderDest()
	DoIndIEDest()
	DoRetirada()
	DoEntrega()
	DoAutXML()
	DoDetProd() 		//Alterado por Denis Dias | 10/06/2018 - Alterada a posição de chamada da function para montagem direta dos dados
	DoTotal()
	DoIcmsTot()
	DoIssqnTot()
	DoRetTrib()
	// INICIO Pablo Regis 18/11/2026 - ISTot vem depois do ICMSTot e antes do IBSCBSTot (NT)
	If lRefTribCo   // INICIO Pablo Regis 21/11/2026 - gate de vigencia
		DoISTot()
	EndIf           // FIM Pablo Regis 21/11/2026
	// FIM Pablo Regis 18/11/2026
	DoIBSCBSTot()
	DogIBSTot()
	DogIBSUFTot()
	DogIBSMuTot()
	DogIBSTotAttrib()
	DogCBSTot()
	DogMonTot()
	// INICIO Pablo Regis 22/11/2026 - gEstornoCred de TOTAL (355.29e), dentro do IBSCBSTot
	If lRefTribCo
		DogEstCTot()
	EndIf
	// FIM Pablo Regis 22/11/2026
	DovNFTot()
	// INICIO Pablo Regis 22/11/2026 - leiaute DFe 4.19: vProdLiqTot (326a) vem DEPOIS do
	// vNFTot (355.30) e fora do icms_Tot. O fornecedor alertou que a posicao
	// mudou em relacao a previa de 15/10/2026, quando ficava no fim do icms_Tot.
	If lRefTribCo
		DovProdLiq()
	EndIf
	// FIM Pablo Regis 22/11/2026
	DoInfTransporte()
	DoTransp()
	DoTransporta()
	DoRetTransp()
	DoTranspDiversos()
	DoVeicTransp()
	DoReboque()
	DoVagao()
	DoVolume()
	DoCobr() 
	DoFat()	
	DoDuplicata()
	DoPag()
	DoDetPag()
	DoSeqPag()
	DoCard()
	//DoTroco() 	//Adicionado por Denis Dias | 10/06/2018
	// INICIO Pablo Regis 27/11/2026 - NT 2026.006 v1.00, Vinculacao com a
	// Transacao de Pagamento. Leiaute DFe 4.19: o gPgtoVinc (398.50, 0-1) e
	// filho direto de nota, entre o infIntermed e o inf_Adic.
	// O infIntermed (398.4x, 0-1) continua NAO implementado - e lacuna
	// pre-existente, anterior a reforma, e nao requisito da NT 2026.006. Como
	// o gPgtoVinc e bloco nomeado e opcional, a ausencia do infIntermed nao
	// desloca nada: o que importa e vir antes do inf_Adic.
	// Campos preparatorios: sem exigencia de preenchimento em producao em 2026,
	// ativacao prevista com o split payment em 2027. Sob o gate de vigencia
	// para nao alterar o TXT atual.
	If lRefTribCo
		DoGPgVinc()
		DoGPgto()
	EndIf
	// FIM Pablo Regis 27/11/2026
	DoInfAdic()
	If .F. //GetNewPar("MV_RESPTEC", .F.)
		DoInfRespTec()
		DoSeqRTec()
	EndIf	
	DoUsoCLivre()
	DoUsoFLivre()
	DoProcReferenciado()
	DoExporta()
	DoCompra()
	DoCana()
	DoCanaFornDiario()
	DoTotMesAttrib()
	DoCanaDeducao()
	DoTotDedAttrib()
	//DoUsuarioEmitente()	
		
return

/**
* Instancia o objeto que representa a tag "nota"
**/ 
static function DoNota()
	
	oNota := MsafNFeTag():newMsafNFeTag("nota")
	
	oArquivo:addElementNode(oNota)

return

/**
* Instancia o objeto que representa a tag "versao_Layout_DFe"
*/ 
static function DoVersaoLayout()	
	
	oVersao := MsafNFeTag():newMsafNFeTag("versao_Layout_DFe")
	
	oVersao:setAttributeValue("versaoLayoutDFe", DHL_NFE_LAYOUT)
	
	oNota:addElementNode(oVersao)

return

/**
* Instancia o objeto que representa a tag "inf_NFe"
*/ 
static function DoInfNFe()	
	
	oInf_NFe := MsafNFeTag():newMsafNFeTag("inf_NFe")
	
	oInf_NFe:setAttributeValue("versao", DHL_NFE_VERSION)
	oInf_NFe:setAttributeValue("id", "NFe" + AllTrim(cKeyInv)+CalcDigit(cKeyInv))	
	
	oNota:addElementNode(oInf_NFe)

return

/**
* Instancia o objeto que representa a tag "ide"
*/ 
static function DoIde()	
	
	local cMunFG     := AllTrim(SM0->M0_CODMUN)
	local cTpImp     := "1"
	local cTpEmis    := GetNewPar("ZZ_TPEMIS", "1")
	local cTpAmb     := GetNewPar("ZZ_TPAMB", "2")
	local cFinNfe    := getFinNfe()
	local cIndPres   := ""   // INICIO Pablo Regis 21/11/2026 - PREMISSA-01
	local cProcEmi	 := "0"
	local cMod		 := "55"
	local cDv        := CalcDigit(cKeyInv)
		
 	oIde := MsafNFeTag():newMsafNFeTag("ide")
		
	oIde:setAttributeValue("cUF"		,	retValueAttribute("infnfe:_ide:_cUF:text")		)
	oIde:setAttributeValue("cNF"		,	retValueAttribute("infnfe:_ide:_cNF:text")		)
	oIde:setAttributeValue("natOp"		,	retValueAttribute("infnfe:_ide:_natOp:text")		)
	oIde:setAttributeValue("mod"		,	cMod )
	oIde:setAttributeValue("serie"		,	retValueAttribute("infnfe:_ide:_serie:text")		)
	oIde:setAttributeValue("nNF"		,	retValueAttribute("infnfe:_ide:_nNF:text")		)
	oIde:setAttributeValue("dhEmi"		,	retValueAttribute("infnfe:_ide:_dhEmi:text")		)
	oIde:setAttributeValue("dhSaiEnt"	,	retValueAttribute("infnfe:_ide:_dhSaiEnt:text")	)
	oIde:setAttributeValue("dPrevEntrega",	retValueAttribute("infnfe:_ide:_dPrevEntrega:text")	) // Agility 27/07/2026
	oIde:setAttributeValue("tpNF"		,	iif(retValueAttribute("infnfe:_ide:_tpNF:text") $ '2', '0', retValueAttribute("infnfe:_ide:_tpNF:text")))
	oIde:setAttributeValue("idDest"		,	retValueAttribute("infnfe:_ide:_idDest:text")		)
	oIde:setAttributeValue("cMunFG"		,	cMunFG )
	oIde:setAttributeValue("cMunFGIBS"	,	retValueAttribute("infnfe:_ide:_cMunFGIBS:text") )   // INICIO Pablo Regis 21/11/2026 - PREMISSA-01: le do XML
	oIde:setAttributeValue("tpImp"		,	cTpImp )
	oIde:setAttributeValue("tpEmis"		,	cTpEmis	)
	oIde:setAttributeValue("cDV"		,	cDv )
	oIde:setAttributeValue("tpAmb"		,	cTpAmb )
	oIde:setAttributeValue("finNfe"		,	cFinNfe )
	// INICIO Pablo Regis 21/11/2026 - PREMISSA-01: o XML vem pronto do nfesefaz, que ja emite
	// tpNFDebito/tpNFCredito com padl(aNota[11],2,'0') e gate lRefTribCo (nfesefaz.prw:7782-7792).
	// O mapper apenas le; ir a SF1/SF2 duplicaria a regra e quebraria o gate de vigencia.
	oIde:setAttributeValue("tpNFDebito"	,	retValueAttribute("infnfe:_ide:_tpNFDebito:text")	)
	oIde:setAttributeValue("tpNFCredito",	retValueAttribute("infnfe:_ide:_tpNFCredito:text")	)
	// FIM Pablo Regis 21/11/2026
	oIde:setAttributeValue("indFinal"	,	retValueAttribute("infnfe:_ide:_indFinal:text")	)
	// INICIO Pablo Regis 21/11/2026 - PREMISSA-01: o nfesefaz ja emite indPres (retIndPres).
	// Fallback "0" preserva o comportamento de nota sem a tag.
	cIndPres := retValueAttribute("infnfe:_ide:_indPres:text")
	If Empty(cIndPres)
		cIndPres := "0"
	EndIf
	oIde:setAttributeValue("indPres"	,	cIndPres )
	// FIM Pablo Regis 21/11/2026
	oIde:setAttributeValue("indIntermed",	retValueAttribute("infnfe:_ide:_indIntermed:text") )   // INICIO Pablo Regis 21/11/2026 - PREMISSA-01: le do XML
	oIde:setAttributeValue("procEmi"	,	cProcEmi	)
	oIde:setAttributeValue("verProc"	,	retValueAttribute("infnfe:_ide:_verProc:text")	)
	oIde:setAttributeValue("cIndOp",EMPTY_VALUE) //Analisar

	oNota:addElementNode(oIde)

return

/**
 * Coleta o Código referente a Finalidade da NF
 */
static function getFinNfe()
	
	local cFinNfe := "1"	
	local cTipoNf := if ((cTypeInv == DHL_NFE_INVOICE_INFLOW), SF1->F1_TIPO, SF2->F2_TIPO)
	
	if (cTipoNf == "D") 
		if (cTypeInv == DHL_NFE_INVOICE_OUTFLOW)
			if alltrim(SD2->D2_CF) $ getnewpar("MV_DEVCFOP", "")
				cFinNfe := "1"
			else
				cFinNfe := "4"
			endif
		endif
	elseIf (cTipoNf $ "CIP")
		cFinNfe := "2"
	// INICIO Pablo Regis 18/11/2026 - finNFe 5 (credito) e 6 (debito), definicao da area fiscal.
	// A finalidade vem de F2_TIPO/F1_TIPO e o subtipo de F2_TPCOMPL/F1_TPCOMPL.
	// Convencao ja usada no nfesefaz.prw, linhas 1203, 4526 e 4897.
	elseIf (cTipoNf == "5")   // nota de credito, documento de entrada (SF1)
		cFinNfe := "5"
	elseIf (cTipoNf == "6")   // nota de debito
		cFinNfe := "6"
	// FIM Pablo Regis 18/11/2026
	else
		// INICIO Pablo Regis 18/11/2026 - finNFe 3 (ajuste) estava restrito a AG2, mas o fluxo
		// atende varias unidades (SPL, REV, REP, AGL, PKG, MUL). A lista de unidades que podem
		// emitir nota de ajuste passa a vir de ZZ_FINAJUS, default = so AG2, portanto sem
		// mudanca de comportamento. Apontado pela area fiscal: 'getfinnfe: ajuste so na ag2'
		if FWUnitBusiness() $ GetNewPar("ZZ_FINAJUS", DHL_BUSINESSUNIT_AG2)
		// FIM Pablo Regis 18/11/2026
			
			if SF2->F2_ZZTPNF == AJUSTE_FISCAL //Ajuste Denis Dias | 10/06/2018 - anterior = F2_ZZTPNF
				cFinNfe := "3"
			endIf
			
		endIf

	//Emerson Holanda 03/05/19 - Ajuste para emissao de notas de retorno de sacarias, pois so existe CFOP de devolução e o retorno é feito com tipo normal.
	If alltrim(SD2->D2_CF) $ "5921/6921"
		cFinNfe := "4" //devolução
	EndIf


	endIf
	
return cFinNfe

 * Calculo do DV da NFe
 */
static function CalcDigit(cChave)
	
	local nResto	:= 0
	local nSoma		:= 0
	local nDv 		:= 0
	local nMult		:= 2
	local cString	:= AllTrim(cChave)	
	Local nI        := 0	
	
	for nI := Len(cString) to 1 step -1		
		nSoma += (Val(SubStr(cString, nI, 1)) * nMult)
		if (nMult == 9)
			nMult := 2
		else
			nMult++				
		endIf													
	next nI	
	
	nResto := Mod(nSoma, 11)
	nDv	   := (11 - nResto)
	
	if (nDv >= 10)
		nDv := 0
	endIf	
	
return AllTrim(Str(nDv))

/**
* Instancia o objeto que representa a tag "x_contingencia"
*/ 
static function DoXContingencia()
	
	oX_Contingencia := MsafNFeTag():newMsafNFeTag("x_contingencia")

	oX_Contingencia:setAttributeValue("dhCont",EMPTY_VALUE)
	oX_Contingencia:setAttributeValue("xJust",EMPTY_VALUE)
	
	oIde:addElementNode(oX_Contingencia)

return

/**
* Instancia o objeto que representa a tag "emit"
*/ 
static function DoEmit()
	
	cCnpj	:= retValueAttribute("infNfe:_emit:_CNPJ:text")
	oEmit := MsafNFeTag():newMsafNFeTag("emit")

	oEmit:setAttributeValue("CNPJ"		,cCnpj											)
	oEmit:setAttributeValue("CPF"		,retValueAttribute("infNfe:_emit:_CPF:text"))
	oEmit:setAttributeValue("xNome"		,retValueAttribute("infNfe:_emit:_Nome:text"))
	oEmit:setAttributeValue("xFant"		,retValueAttribute("infNfe:_emit:_Nome:text"))		
	
	oNota:addElementNode(oEmit)
		
return

/**
* Instancia o objeto que representa a tag "ender_Emit"
*/ 
static function DoEndEmit()
	cCnpj	:= retValueAttribute("infNfe:_emit:_CNPJ:text")
	oEmitEnder := MsafNFeTag():newMsafNFeTag("ender_Emit")

	//Alterado por Denis Dias | 10/06/2018 - nova tag --ender_Emit_ini--;
	oEmitEnder := MsafNFeTag():newMsafNFeTag("ender_Emit")
	oEmitEnder:setAttributeValue("xLgr"		,retValueAttribute("infNfe:_emit:_enderEmit:_Lgr:text")	)
	oEmitEnder:setAttributeValue("nro"		,retValueAttribute("infNfe:_emit:_enderEmit:_nro:text")		)
	oEmitEnder:setAttributeValue("xCpl"		,retValueAttribute("infNfe:_emit:_enderEmit:_Cpl:text")	)
	oEmitEnder:setAttributeValue("xBairro"	,retValueAttribute("infNfe:_emit:_enderEmit:_Bairro:text")	)
	oEmitEnder:setAttributeValue("cMun"		,retValueAttribute("infNfe:_emit:_enderEmit:_cMun:text")	)
	oEmitEnder:setAttributeValue("xMun"		,retValueAttribute("infNfe:_emit:_enderEmit:_Mun:text")	)
	oEmitEnder:setAttributeValue("UF"		,retValueAttribute("infNfe:_emit:_enderEmit:_UF:text")		)
	oEmitEnder:setAttributeValue("CEP"		,retValueAttribute("infNfe:_emit:_enderEmit:_CEP:text")		)
	oEmitEnder:setAttributeValue("cPais"		,retValueAttribute("infNfe:_emit:_enderEmit:_cPais:text")	)
	oEmitEnder:setAttributeValue("xPais"		,retValueAttribute("infNfe:_emit:_enderEmit:_Pais:text")	)
	oEmitEnder:setAttributeValue("fone"		,retValueAttribute("infNfe:_emit:_enderEmit:_fone:text")	)

	//Alterado por Denis Dias | 10/06/2018 --ender_Emit_ini--;
	oEmit:addElementNode(oEmitEnder)
return

/**
* Instancia o objeto que representa a tag "ender_Emit - Sequencia"
*/ 
static function DoSeqEndEmit() 
	oSeqXML := MsafNFeTag():newMsafNFeTag(" ")
	
	//Alterado por Denis Dias | 15/06/2018 --ender_Emit_ini--;
	oSeqXML:setAttributeValue("IE"		,retValueAttribute("infNfe:_emit:_IE:text")	)
	oSeqXML:setAttributeValue("IEST"	,retValueAttribute("infNfe:_emit:_IEST:text"))
	
	oEmit:addElementNode(oSeqXML)	
return 

/**
* Instancia o objeto que representa a tag "x_emitente" 
**/ 
static function DoXEmitente()
	
	oX_Emitente := MsafNFeTag():newMsafNFeTag("x_emitente")

	oX_Emitente:setAttributeValue("IM"		,retValueAttribute("infNfe:_emit:_IM:text")	)
	oX_Emitente:setAttributeValue("CNAE"	,retValueAttribute("infNfe:_emit:_CNAE:text")	)
	
	oEmit:addElementNode(oX_Emitente)

return

/**
* Instancia o objeto que representa o atributo "CRT"
*/ 
static function DoCRT()
	
	oCRT := MsafNFeTag():newMsafNFeTag("")

	oCRT:setAttributeValue("CRT",retValueAttribute("infNfe:_emit:_CRT:text"))
	
	oEmit:addElementNode(oCRT)

return

/**
* Instancia o objeto que representa a tag "avulsa" 
**/ 
static function DoAvulsa()
	
	oAvulsa := MsafNFeTag():newMsafNFeTag("avulsa")

	oAvulsa:setAttributeValue("CNPJ",EMPTY_VALUE)
	oAvulsa:setAttributeValue("xOrgao",EMPTY_VALUE)
	oAvulsa:setAttributeValue("matr",EMPTY_VALUE)
	oAvulsa:setAttributeValue("xAgente",EMPTY_VALUE)
	oAvulsa:setAttributeValue("fone",EMPTY_VALUE)
	oAvulsa:setAttributeValue("UF",EMPTY_VALUE)
	oAvulsa:setAttributeValue("nDAR",EMPTY_VALUE)
	oAvulsa:setAttributeValue("dEmi",EMPTY_VALUE)
	oAvulsa:setAttributeValue("vDAR",EMPTY_VALUE)
	oAvulsa:setAttributeValue("repEmi",EMPTY_VALUE)
	oAvulsa:setAttributeValue("dPag",EMPTY_VALUE)
	
	oNota:addElementNode(oAvulsa)

return

/**
* Instancia o objeto que representa a tag "dest"
**/ 
static function DoDeST()
	
	oDeST := MsafNFeTag():newMsafNFeTag("dest")

	oDeST:setAttributeValue("CNPJ",retValueAttribute("infNfe:_dest:_CNPJ:text"))
	oDeST:setAttributeValue("CPF",retValueAttribute("infNfe:_dest:_CPF:text"))
	oDeST:setAttributeValue("idEstrangeiro",retValueAttribute("infNfe:_dest:_idEstrangeiro:text"))
	oDeST:setAttributeValue("xNome",retValueAttribute("infNfe:_dest:_Nome:text"))
	
	oNota:addElementNode(oDeST)

return

/**
* Instancia o objeto que representa a tag "ender_Dest"
**/ 
static function DoEnderDest()
	
	oEnder_Dest := MsafNFeTag():newMsafNFeTag("ender_Dest")

	oEnder_Dest:setAttributeValue("xLgr"	,retValueAttribute("infNfe:_dest:_enderDest:_Lgr:text")	)
	oEnder_Dest:setAttributeValue("nro"		,retValueAttribute("infNfe:_dest:_enderDest:_nro:text")		)
	oEnder_Dest:setAttributeValue("xCpl"	,retValueAttribute("infNfe:_dest:_enderDest:_Cpl:text")	)
	oEnder_Dest:setAttributeValue("xBairro"	,retValueAttribute("infNfe:_dest:_enderDest:_Bairro:text")	)
	
	/*Art. 32 da Constituição Federal*/
	if(retValueAttribute("infNfe:_dest:_enderDest:_UF:text") == "DF")
		oEnder_Dest:setAttributeValue("cMun"	,"5300108"	)
	else
		oEnder_Dest:setAttributeValue("cMun"	,retValueAttribute("infNfe:_dest:_enderDest:_cMun:text")	)
	endif
	
	oEnder_Dest:setAttributeValue("xMun"	,retValueAttribute("infNfe:_dest:_enderDest:_Mun:text")	)
	oEnder_Dest:setAttributeValue("UF"		,retValueAttribute("infNfe:_dest:_enderDest:_UF:text")		)
	oEnder_Dest:setAttributeValue("CEP"		,retValueAttribute("infNfe:_dest:_enderDest:_CEP:text")		)
	oEnder_Dest:setAttributeValue("cPais"	,retValueAttribute("infNfe:_dest:_enderDest:_cPais:text")	)
	oEnder_Dest:setAttributeValue("xPais"	,retValueAttribute("infNfe:_dest:_enderDest:_Pais:text")	)
	oEnder_Dest:setAttributeValue("fone"	,retValueAttribute("infNfe:_dest:_enderDest:_fone:text")	)
	
	oDeST:addElementNode(oEnder_Dest)

return

/**
* Instancia o objeto que representa o atributo "indIEDest"
*/ 
static function DoIndIEDest()
	
	oIndIEDest := MsafNFeTag():newMsafNFeTag("")

	oIndIEDest:setAttributeValue("indIEDest",retValueAttribute("infNfe:_dest:_indIEDest:text"))
	oIndIEDest:setAttributeValue("IE",retValueAttribute("infNfe:_dest:_IE:text"))
	oIndIEDest:setAttributeValue("ISUF",retValueAttribute("infNfe:_dest:_IESUF:text"))
	oIndIEDest:setAttributeValue("IM",retValueAttribute("infNfe:_dest:_IM:text"))
	oIndIEDest:setAttributeValue("email",retValueAttribute("infNfe:_dest:_email:text"))
	
	oDeST:addElementNode(oIndIEDest)

return

/**
* Instancia o objeto que representa a tag "retirada"
**/ 
static function DoRetirada()
	
	oRetirada := MsafNFeTag():newMsafNFeTag("retirada")

	oRetirada:setAttributeValue("CNPJ"		,retValueAttribute("infNfe:_retirada:_CNPJ:text"))
	oRetirada:setAttributeValue("CPF"		,retValueAttribute("infNfe:_retirada:_CPF:text"))
	oRetirada:setAttributeValue("xNome"		,retValueAttribute("infNfe:_retirada:_Nome:text"))
	oRetirada:setAttributeValue("xLgr"		,retValueAttribute("infNfe:_retirada:_Lgr:text"))
	oRetirada:setAttributeValue("nro"		,retValueAttribute("infNfe:_retirada:_nro:text"))
	oRetirada:setAttributeValue("xCpl"		,retValueAttribute("infNfe:_retirada:_Cpl:text"))
	oRetirada:setAttributeValue("xBairro"	,retValueAttribute("infNfe:_retirada:_Bairro:text"))
	oRetirada:setAttributeValue("cMun"		,retValueAttribute("infNfe:_retirada:_cMun:text"))
	oRetirada:setAttributeValue("xMun"		,retValueAttribute("infNfe:_retirada:_Mun:text"))
	oRetirada:setAttributeValue("UF"		,retValueAttribute("infNfe:_retirada:_UF:text"))
	oRetirada:setAttributeValue("CEP"		,retValueAttribute("infNfe:_retirada:_CEP:text"))
	oRetirada:setAttributeValue("cPais"		,retValueAttribute("infNfe:_retirada:_cPais:text"))
	oRetirada:setAttributeValue("xPais"		,retValueAttribute("infNfe:_retirada:_Pais:text"))
	oRetirada:setAttributeValue("fone"		,retValueAttribute("infNfe:_retirada:_fone:text"))
	oRetirada:setAttributeValue("email"		,retValueAttribute("infNfe:_retirada:_email:text"))
	oRetirada:setAttributeValue("IE"		,retValueAttribute("infNfe:_retirada:_IE:text"))
	
	oNota:addElementNode(oRetirada)

return

/**
* Instancia o objeto que representa a tag "entrega"
**/ 
static function DoEntrega()
	
	oEntrega := MsafNFeTag():newMsafNFeTag("entrega")

	oEntrega:setAttributeValue("CNPJ"		,retValueAttribute("infNfe:_entrega:_CNPJ:text"))
	oEntrega:setAttributeValue("CPF"		,retValueAttribute("infNfe:_entrega:_CPF:text"))
	oEntrega:setAttributeValue("xNome"		,retValueAttribute("infNfe:_entrega:_Nome:text"))
	oEntrega:setAttributeValue("xLgr"		,retValueAttribute("infNfe:_entrega:_Lgr:text"))
	oEntrega:setAttributeValue("nro"		,retValueAttribute("infNfe:_entrega:_nro:text"))
	oEntrega:setAttributeValue("xCpl"		,retValueAttribute("infNfe:_entrega:_Cpl:text"))
	oEntrega:setAttributeValue("xBairro"	,retValueAttribute("infNfe:_entrega:_Bairro:text")) //Alterado Denis Dias | 10/06/2018 anterior g_xBairro
	oEntrega:setAttributeValue("cMun"		,retValueAttribute("infNfe:_entrega:_cMun:text"))
	oEntrega:setAttributeValue("xMun"		,retValueAttribute("infNfe:_entrega:_Mun:text"))
	oEntrega:setAttributeValue("UF"			,retValueAttribute("infNfe:_entrega:_UF:text"))
	oEntrega:setAttributeValue("CEP"		,retValueAttribute("infNfe:_entrega:_CEP:text"))
	oEntrega:setAttributeValue("cPais"		,retValueAttribute("infNfe:_entrega:_cPais:text"))
	oEntrega:setAttributeValue("xPais"		,retValueAttribute("infNfe:_entrega:_Pais:text"))
	oEntrega:setAttributeValue("fone"		,retValueAttribute("infNfe:_entrega:_fone:text"))
	oEntrega:setAttributeValue("email"		,retValueAttribute("infNfe:_entrega:_email:text"))
	oEntrega:setAttributeValue("IE"			,retValueAttribute("infNfe:_entrega:_IE:text"))
	
	oNota:addElementNode(oEntrega)

return

/**
* Instancia o objeto que representa a tag "aut_XML"
**/ 
static function DoAutXML()
	
	oAut_XML := MsafNFeTag():newMsafNFeTag("aut_XML")

	oAut_XML:setAttributeValue("CNPJ",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / MasterSaf
	oAut_XML:setAttributeValue("CPF",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / MasterSaf
	
	oNota:addElementNode(oAut_XML)

return

/**
* Instancia o objeto que representa a tag "total"
**/ 
static function DoTotal()

	oTotal := MsafNFeTag():newMsafNFeTag("total")

	oNota:addElementNode(oTotal)

return

/**
* Instancia o objeto que representa a tag "icms_Tot"
**/ 
static function DoIcmsTot()
	
	local nI		  := 0
	local nvProd	  := 0
	local nTotTrib	  := 0
	local nFrete	  := 0
	local nSeg		  := 0
	local nDesc		  := 0
	local nII		  := 0
	local nIPI		  := 0
	local nPIS		  := 0  
	local nIPIDevol   := 0
	local nFCPST	  := 0
	local nNf		  := 0
	local nCOFINS	  := 0
	local nOutro	  := 0
	local lFormatZero := .T.
	local aItens	  := retArrayAtribute("infNfe:_det")	
	local oUtils	  := IpUtilsObject():newIpUtilsObject()
	local cFinNfe    := getFinNfe()
	local nvICMSDeson := 0
	local xVbc		  := 0
	local xVICMS      := 0
	local nJ		  := 0
	local cAliq		  := ""
	Local nIbsCbs     := 0
	private oDetNfe   := nil	
	
	for nI := 1 to Len(aItens)
		oDetNfe := aItens[nI]
		if fTypeVar("oDetNfe:_prod:_vProd:text") <> "U"
			nvProd  += Val(oDetNfe:_prod:_vProd:text)		
		endIf	 
	next nI	
	
	// INICIO NT 2019.001	
	
	for nI := 1 to Len(aItens)
		oDetNfe := aItens[nI]
		if fTypeVar("oDetNfe:_IMPOSTO") == "A"
			for nJ := 1 to len(oDetNfe:_IMPOSTO)
				if fTypeVar("oDetNfe:_IMPOSTO["+cValToChar(nJ)+"]:_CODIGO") == "O"
					if oDetNfe:_IMPOSTO[nJ]:_CODIGO:TEXT $ "ICMS/ICMSST"
						if isIcmsDeson(oDetNfe, @cAliq)
							if cAliq == "50"
								nvICMSDeson  += Val(oDetNfe:_imposto[nJ]:_Tributo:_valor:text)
							else
								if fTypeVar("oDetNfe:_imposto["+cValToChar(nJ)+"]:_Tributo:_vICMSDeson") = "O"
									nvICMSDeson  += Val(oDetNfe:_imposto[nJ]:_Tributo:_vICMSDeson:text)
								endIf
							endIf
						endIf
						if oDetNfe:_IMPOSTO[nJ]:_CODIGO:TEXT $ "ICMS"
							xVbc         += val(oDetNfe:_imposto[nJ]:_Tributo:_vbc:text)
							if fTypeVar("oDetNfe:_imposto["+cValToChar(nJ)+"]:_Tributo:_VALOR") = "O"
								xVICMS       += val(oDetNfe:_imposto[nJ]:_Tributo:_VALOR:text)
							endif
						endIf
					endIf
				endIf
			next nJ
		elseIf fTypeVar("oDetNfe:_IMPOSTO") == "O"
			if fTypeVar("oDetNfe:_IMPOSTO:_CODIGO") == "O"
				if oDetNfe:_IMPOSTO:_CODIGO:TEXT $ "ICMS/ICMSST"
					if isIcmsDeson(oDetNfe, @cAliq)
						if cAliq == "50"
							nvICMSDeson  += Val(oDetNfe:_imposto:_Tributo:_valor:text)
						else
							if fTypeVar("oDetNfe:_imposto:_Tributo:_vICMSDeson") = "O"
								nvICMSDeson  += Val(oDetNfe:_imposto:_Tributo:_vICMSDeson:text)
							endIf
						endIf
					endIf
					if oDetNfe:_IMPOSTO:_CODIGO:TEXT $ "ICMS"
						xVbc         += val(oDetNfe:_imposto:_Tributo:_vbc:text)
						if fTypeVar("oDetNfe:_imposto:_Tributo:_VALOR") = "O"
							xVICMS       += val(oDetNfe:_imposto:_Tributo:_VALOR:text)
						endIf
					endIf
				endIf
			endif
		endIf
	next nI
	
	// FIM NT 2019.001
	
	if (cTypeInv == DHL_NFE_INVOICE_OUTFLOW)
		nTotTrib := SF2->F2_TOTIMP
		nFrete	 := SF2->F2_FRETE
		nSeg	 := SF2->F2_SEGURO
		nDesc    := SF2->F2_DESCONT
		nII		 := 0
		nIPI	 := if (SF4->F4_DESTACA $ 'N', 0,SF2->F2_VALIPI)
		nPIS	 := SF2->F2_VALIMP6
		nCOFINS	 := SF2->F2_VALIMP5
		nOutro	 := 0 
		If cFinNfe == "1"
			nIPIDevol := 0
		Else 
			nIPIDevol:= SF2->F2_VALIPI   //Adicionado por Denis Dias | 20/06/2018
		EndIf
		nFCPST	 := 0
		nNf		 := 0
	else
		nFrete	 := 0
		nSeg	 := 0
		nDesc    := 0
		nII		 := 0
		nIPI	 := 0
		nPIS	 := 0
		nCOFINS	 := 0
		nOutro	 := 0
		nIPIDevol:= 0
		nFCPST   := val(retValueAttribute("infNfe:_total:_vFCPST:text", lFormatZero))
		nNf		 := val(retValueAttribute("infNfe:_total:_vNF:text", lFormatZero))
		
		if .T. // (FWUnitBusiness() == DHL_BUSINESSUNIT_REV)
			if (SF1->F1_FORMUL == 'S')
				nPIS	 := SF1->F1_VALIMP6
				nCOFINS	 := SF1->F1_VALIMP5
			endif
		endif
	endIf	
	
	oIcms_Tot := MsafNFeTag():newMsafNFeTag("icms_Tot")

	//oIcms_Tot:setAttributeValue("vBC"		,retValueAttribute("infNfe:_total:_vBC:text", lFormatZero))
	//oIcms_Tot:setAttributeValue("vICMS"		,retValueAttribute("infNfe:_total:_vICMS:text", lFormatZero))
	
	oIcms_Tot:setAttributeValue("vBC"		,oUtils:strAnyType(if( nvICMSDeson>0, 0, xVbc), "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vICMS"		,oUtils:strAnyType(if( nvICMSDeson>0, 0, xVICMS), "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vICMSDeson",oUtils:strAnyType(nvICMSDeson, "@R 999999999999.99"))
	
	//NT2019 001
	/*
	for nI := 1 to Len(aItens)
	oDetNfe := aItens[nI]
	if isIcmsDeson(oDetNfe)
			oIcms_Tot:setAttributeValue("vICMSDeson", cValToChar(nvICMSDeson))
		else
			oIcms_Tot:setAttributeValue("vICMSDeson", cValToChar("0.00"))
		endIf
	next nI
	*/
	
	
	//NT2019 001
	
	
	
	//Adicionado por Denis Dias | 10/06/2018
	oIcms_Tot:setAttributeValue("vFCP"	,retValueAttribute("infNfe:_total:_vFCP:text", lFormatZero))	
	oIcms_Tot:setAttributeValue("vFCPUFDest"	,retValueAttribute("infNfe:_total:_vFCPUFDest:text", lFormatZero))
	oIcms_Tot:setAttributeValue("vICMSUFDest"	,retValueAttribute("infNfe:_total:_vICMSUFDest:text", lFormatZero))
	//Adicionado por Denis Dias | 10/06/2018               
	
	oIcms_Tot:setAttributeValue("vICMSUFRemet"	,retValueAttribute("infNfe:_total:_vICMSUFRemet:text", lFormatZero))
	
	oIcms_Tot:setAttributeValue("vBCST"		,retValueAttribute("infNfe:_total:_vBCST:text", lFormatZero))
	oIcms_Tot:setAttributeValue("vST"		,retValueAttribute("infNfe:_total:_vICMSST:text", lFormatZero))

	//Adicionado por Denis Dias | 10/06/2018
	oIcms_Tot:setAttributeValue("vFCPST"		,retValueAttribute("infNfe:_total:_vFCPST:text", lFormatZero))
	oIcms_Tot:setAttributeValue("vFCPSTRet"		,retValueAttribute("infNfe:_total:_vFCPSTRet:text", lFormatZero))
	//Adicionado por Denis Dias | 10/06/2018

	oIcms_Tot:setAttributeValue("qBCMono"		,retValueAttribute("infNfe:_total:_qBCMono:text", 		lFormatZero))
	oIcms_Tot:setAttributeValue("vICMSMono"		,retValueAttribute("infNfe:_total:_vICMSMono:text",		lFormatZero))
	oIcms_Tot:setAttributeValue("qBCMonoReten"	,retValueAttribute("infNfe:_total:_qBCMonoReten:text",	lFormatZero))
	oIcms_Tot:setAttributeValue("vICMSMonoReten",retValueAttribute("infNfe:_total:_vICMSMonoReten:text",lFormatZero))
	oIcms_Tot:setAttributeValue("qBCMonoRet"	,retValueAttribute("infNfe:_total:_qBCMonoRet:text",	lFormatZero))
	oIcms_Tot:setAttributeValue("vICMSMonoRet"	,retValueAttribute("infNfe:_total:_vICMSMonoRet:text",	lFormatZero))
	oIcms_Tot:setAttributeValue("vProd"		,oUtils:strAnyType(nvProd, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vFrete"	,oUtils:strAnyType(nFrete, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vSeg"		,oUtils:strAnyType(nSeg, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vDesc"		,oUtils:strAnyType(nDesc, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vII"		,oUtils:strAnyType(nII, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vIPI"		,oUtils:strAnyType(nIPI, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vIPIDevol"	,oUtils:strAnyType(nIPIDevol, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vPIS"		,oUtils:strAnyType(nPIS, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vCOFINS"	,oUtils:strAnyType(nCOFINS, "@R 999999999999.99"))
	oIcms_Tot:setAttributeValue("vOutro"	,oUtils:strAnyType(getNVOutros(), "@R 999999999999.99"))
	nIbsCbs := val(getNVOutros())
	
	If nFCPST > 0 .AND. nIbsCbs > 0
		nNf	:= val(retValueAttribute("infNfe:_total:_vNF:text", lFormatZero))
		oIcms_Tot:setAttributeValue("vNF"	,oUtils:strAnyType(nNf + nFCPST + nIbsCbs, "@R 999999999999.99"))
	ElseIf nIbsCbs > 0
		nNf	:= val(retValueAttribute("infNfe:_total:_vNF:text", lFormatZero))
		oIcms_Tot:setAttributeValue("vNF"	,oUtils:strAnyType(nNf + nIbsCbs, "@R 999999999999.99"))
	Else
		oIcms_Tot:setAttributeValue("vNF"	,retValueAttribute("infNfe:_total:_vNF:text", lFormatZero))
	EndIf
	/*
	If nFCPST > 0
		oIcms_Tot:setAttributeValue("vNF"	,oUtils:strAnyType(nNf + nFCPST, "@R 999999999999.99"))
	Else
		oIcms_Tot:setAttributeValue("vNF"	,retValueAttribute("infNfe:_total:_vNF:text", lFormatZero))
	EndIf*/

	oIcms_Tot:setAttributeValue("vTotTrib"	,oUtils:strAnyType(nTotTrib, "@R 999999999999.99"))
	
	oTotal:addElementNode(oIcms_Tot)

return

/**retValueAttribute("infNfe:_total:_vNF:text", lFormatZero)
* Instancia o objeto que representa a tag "issqn_Tot"
**/ 
static function DoIssqnTot()
	
	oIssqn_Tot := MsafNFeTag():newMsafNFeTag("issqn_Tot")

	oIssqn_Tot:setAttributeValue("vServ",0) 
	oIssqn_Tot:setAttributeValue("vBC",0)
	oIssqn_Tot:setAttributeValue("vISS",0)
	oIssqn_Tot:setAttributeValue("vPIS",0)
	oIssqn_Tot:setAttributeValue("vCOFINS",0)
	oIssqn_Tot:setAttributeValue("dCompet",EMPTY_VALUE)
	oIssqn_Tot:setAttributeValue("vDeducao",0)
	oIssqn_Tot:setAttributeValue("vOutro",0)
	oIssqn_Tot:setAttributeValue("vDescIncond",0)
	oIssqn_Tot:setAttributeValue("vDescCond",0)
	oIssqn_Tot:setAttributeValue("vISSRet",0)
	oIssqn_Tot:setAttributeValue("cRegTrib",EMPTY_VALUE)
	
	oTotal:addElementNode(oIssqn_Tot)

return

/**
* Instancia o objeto que representa a tag "ret_Trib"
**/ 
static function DoRetTrib()
	
	oRet_Trib := MsafNFeTag():newMsafNFeTag("ret_Trib")

	oRet_Trib:setAttributeValue("vRetPIS",0)
	oRet_Trib:setAttributeValue("vRetCOFINS",0)
	oRet_Trib:setAttributeValue("vRetCSLL",0)
	oRet_Trib:setAttributeValue("vBCIRRF",0)
	oRet_Trib:setAttributeValue("vIRRF",0)
	oRet_Trib:setAttributeValue("vBCRetPrev",0)
	oRet_Trib:setAttributeValue("vRetPrev",0)
	
	oTotal:addElementNode(oRet_Trib)

return

/**
* Instancia o objeto que representa a tag "inf_Transporte"
**/ 
static function DoInfTransporte()
	
	oInf_Transporte := MsafNFeTag():newMsafNFeTag("inf_transporte")
	
	oNota:addElementNode(oInf_Transporte)

return

/**
* Instancia o objeto que representa a tag "transp"
**/ 
static function DoTransp()
	
	oTransp := MsafNFeTag():newMsafNFeTag("transp")

	oTransp:setAttributeValue("modFrete",retValueAttribute("infNfe:_transp:_modFrete:text"))
	
	oInf_Transporte:addElementNode(oTransp)

return

/**
* Instancia o objeto que representa a tag "transporta"
**/ 
static function DoTransporta()
	
	oTransporta := MsafNFeTag():newMsafNFeTag("transporta")

	oTransporta:setAttributeValue("CNPJ"	,retValueAttribute("infNfe:_transp:_transporta:_CNPJ:text")) 
	oTransporta:setAttributeValue("CPF"	,retValueAttribute("infNfe:_transp:_transporta:_CPF:text"))
	oTransporta:setAttributeValue("xNome"	,retValueAttribute("infNfe:_transp:_transporta:_Nome:text"))
	oTransporta:setAttributeValue("IE"		,retValueAttribute("infNfe:_transp:_transporta:_IE:text"))
	oTransporta:setAttributeValue("xEnder"	,retValueAttribute("infNfe:_transp:_transporta:_Ender:text"))
	oTransporta:setAttributeValue("xMun"	,retValueAttribute("infNfe:_transp:_transporta:_Mun:text"))
	oTransporta:setAttributeValue("UF"		,retValueAttribute("infNfe:_transp:_transporta:_UF:text"))
	
	oInf_Transporte:addElementNode(oTransporta)

return

/**
* Instancia o objeto que representa a tag "ret_Transp"
**/ 
static function DoRetTransp()
	
	oRet_Transp := MsafNFeTag():newMsafNFeTag("ret_Transp")

	oRet_Transp:setAttributeValue("vServ", retValueAttribute("infNfe:_transp:_retTransp:_vServ:text"))
	oRet_Transp:setAttributeValue("vBCRet", retValueAttribute("infNfe:_transp:_retTransp:_vBCRet:text"))
	oRet_Transp:setAttributeValue("pICMSRet", retValueAttribute("infNfe:_transp:_retTransp:_pICMSRet:text"))
	oRet_Transp:setAttributeValue("vICMSRet", retValueAttribute("infNfe:_transp:_retTransp:_vICMSRet:text"))
	oRet_Transp:setAttributeValue("CFOP", retValueAttribute("infNfe:_transp:_retTransp:_CFOP:text"))
	oRet_Transp:setAttributeValue("cMunFG", retValueAttribute("infNfe:_transp:_retTransp:_cMunFG:text"))
	
	oInf_Transporte:addElementNode(oRet_Transp)

return

/**
* Instancia o objeto que representa a tag "x_Transp_Diversos"
**/ 
static function DoTranspDiversos()
	
	oX_Transp_Diversos := MsafNFeTag():newMsafNFeTag("x_transp_diversos")
	
	oInf_Transporte:addElementNode(oX_Transp_Diversos)

return

/**
* Instancia o objeto que representa a tag "veic_Transp"
**/ 
static function DoVeicTransp()
	
	local cPlaca := ""//if (cTypeInv == DHL_NFE_INVOICE_INFLOW, SF1->F1_PLACA, SF2->F2_ZZPLACA)
	local cUF    := " "

	if cFilAnt == AGE_MONDELEZ
		if cTypeInv == DHL_NFE_INVOICE_OUTFLOW
			getInfVeiculo(@cPlaca, @cUF)
		endIf
	endif
	
	cPlaca := StrTran(cPlaca, Space(1), "")
	cPlaca := StrTran(cPlaca, "-", "")
	
	oVeic_Transp := MsafNFeTag():newMsafNFeTag("veic_Transp")

	oVeic_Transp:setAttributeValue("placa"	, cPlaca)
	oVeic_Transp:setAttributeValue("UF"		,cUF)
	oVeic_Transp:setAttributeValue("RNTC"	,EMPTY_VALUE)
	
	oX_Transp_Diversos:addElementNode(oVeic_Transp)

return

/**
* Instancia o objeto que representa a tag "reboque"
**/ 
static function DoReboque()
	local aAttribute	:= retArrayAttribute("infNfe:_transp:_reboque")
	Local nI  := 0
	
	if isEmpty(aAttribute)
		oReboque := MsafNFeTag():newMsafNFeTag("reboque")

		oReboque:setAttributeValue("placa"	,EMPTY_VALUE)
		oReboque:setAttributeValue("UF"		,EMPTY_VALUE)	
		oReboque:setAttributeValue("RNTC"	,EMPTY_VALUE)
	endIf
		
	for nI := 1 to len(aAttribute)
		oReboque := MsafNFeTag():newMsafNFeTag("reboque")

		oReboque:setAttributeValue("placa"	,aAttribute[nI]:_placa:text)
		oReboque:setAttributeValue("UF"		,aAttribute[nI]:_UF:text)	
		oReboque:setAttributeValue("RNTC"	,aAttribute[nI]:_RNTC:text)
	next nI
	
	oX_Transp_Diversos:addElementNode(oReboque)

return

/**
* Instancia o objeto que representa o atributo "vagao"
*/ 
static function DoVagao()
	
	oVagao := MsafNFeTag():newMsafNFeTag("")

	oVagao:setAttributeValue("vagao",EMPTY_VALUE)
	oVagao:setAttributeValue("balsa",EMPTY_VALUE)
	
	oInf_Transporte:addElementNode(oVagao)

return

/**
* Instancia o objeto que representa a tag "volume"
**/ 
static function DoVolume()
	
	local aAttribute  := retArrayAttribute("infNfe:_transp:_vol")
	local cMarca	  := if (cTypeInv == DHL_NFE_INVOICE_INFLOW, SF1->F1_ZZMARCA, SF2->F2_ZZMARCA)
	Local nI := 0
	
	if isEmpty(aAttribute)
		oVolume := MsafNFeTag():newMsafNFeTag("volume")
		oVolume:setAttributeValue("qVol"	,EMPTY_VALUE)	
		oVolume:setAttributeValue("esp"		,EMPTY_VALUE)	
		oVolume:setAttributeValue("marca"	,EMPTY_VALUE)
		oVolume:setAttributeValue("nVol"	,EMPTY_VALUE)	
		oVolume:setAttributeValue("pesoL"	,EMPTY_VALUE)
		oVolume:setAttributeValue("pesoB"	,EMPTY_VALUE)
		DoLacre()
	endIf
		
	for nI := 1 to len(aAttribute)
	
		oVolume := MsafNFeTag():newMsafNFeTag("volume")
	
		oVolume:setAttributeValue("qVol"	, getObjectProperty(aAttribute[nI], "_qVol:text"))	
		oVolume:setAttributeValue("esp"		, getObjectProperty(aAttribute[nI], "_esp:text"))	
		oVolume:setAttributeValue("marca"	, cMarca)
		oVolume:setAttributeValue("nVol"	, getObjectProperty(aAttribute[nI], "_nVol:text"))	
		oVolume:setAttributeValue("pesoL"	, getObjectProperty(aAttribute[nI], "_pesoL:text"))
		oVolume:setAttributeValue("pesoB"	, getObjectProperty(aAttribute[nI], "_pesoB:text"))
		
		DoLacre()
		
	next nI
	
	oInf_Transporte:addElementNode(oVolume)

return

/**
* Instancia o objeto que representa a tag "lacre"
**/ 
static function DoLacre()
	
	oLacre := MsafNFeTag():newMsafNFeTag("lacre")

	oLacre:setAttributeValue("nLacre",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL
	
	oVolume:setAttributeValue(oLacre)

return

/**
* Instancia o objeto que representa a tag "cobr"
**/ 
static function DoCobr()
	
	oCobr := MsafNFeTag():newMsafNFeTag("cobr")
	
	oNota:addElementNode(oCobr)

return

/**
* Instancia o objeto que representa a tag "fat"
**/ 
static function DoFat()
	
	local lFormatZero	:= .T.
	local nTotal		:= retValueAttribute("infNfe:_total:_vNF:text", lFormatZero)
	local nDesc			:= retValueAttribute("infNfe:_total:_vDesc:text", lFormatZero)
	local nLiq			:= Val(nTotal) - Val(nDesc)
	local oUtils	    := IpUtilsObject():newIpUtilsObject() 
	local aAttribute    := retArrayAttribute("infNfe:_cobr:_dup")
	
	oFat := MsafNFeTag():newMsafNFeTag("fat")
	
	If (len(aAttribute) > 0 .And. !Empty(SF2->F2_DUPL))
		/*oFat:setAttributeValue("nFat",retValueAttribute("infnfe:_ide:_cNF:text"))
		oFat:setAttributeValue("vOrig",oUtils:strAnyType(nTotal, "@R 999999999999.99"))
		oFat:setAttributeValue("vDesc",oUtils:strAnyType(nDesc, "@R 999999999999.99"))
		oFat:setAttributeValue("vLiq", oUtils:strAnyType(nLiq, "@R 999999999999.99"))*/		
		
		oFat:setAttributeValue("nFat",retValueAttribute("infNfe:_cobr:_fat:_nFatura:text", lFormatZero))
		oFat:setAttributeValue("vOrig",retValueAttribute("infNfe:_cobr:_fat:_vOriginal:text", lFormatZero))
		oFat:setAttributeValue("vDesc",retValueAttribute("infNfe:_cobr:_fat:_vDesconto:text", lFormatZero))
		oFat:setAttributeValue("vLiq",retValueAttribute("infNfe:_cobr:_fat:_vLiquido:text", lFormatZero))
	Else
		oFat:setAttributeValue("nFat", EMPTY_VALUE)
		oFat:setAttributeValue("vOrig",EMPTY_VALUE)
		oFat:setAttributeValue("vDesc",EMPTY_VALUE)
		oFat:setAttributeValue("vLiq", EMPTY_VALUE)		
	EndIf
		
/*	If (FwUnitBusiness() == DHL_BUSINESSUNIT_AG2)
		oFat:setAttributeValue("nFat",	EMPTY_VALUE)
		oFat:setAttributeValue("vOrig",EMPTY_VALUE)
		oFat:setAttributeValue("vDesc",EMPTY_VALUE)
		oFat:setAttributeValue("vLiq", EMPTY_VALUE)
	Else                                   
		///////////////////////////////////////////////////////////////////////////////////
		//| Autor | Denis Dias | 04/07/2018 | Solicitação do Alberto em sala
		//| Somente gera as tags de Fatura se for PKG caso contrário não deve gerar
		///////////////////////////////////////////////////////////////////////////////////
		If( len(aAttribute) > 0 .And. FWUnitBusiness() != DHL_BUSINESSUNIT_PKG )
			oFat:setAttributeValue("nFat",retValueAttribute("infnfe:_ide:_cNF:text"))
			oFat:setAttributeValue("vOrig",oUtils:strAnyType(nTotal, "@R 999999999999.99"))
			oFat:setAttributeValue("vDesc",oUtils:strAnyType(nDesc, "@R 999999999999.99"))
			oFat:setAttributeValue("vLiq", oUtils:strAnyType(nLiq, "@R 999999999999.99"))
		Else
			oFat:setAttributeValue("nFat", EMPTY_VALUE)
			oFat:setAttributeValue("vOrig",EMPTY_VALUE)
			oFat:setAttributeValue("vDesc",EMPTY_VALUE)
			oFat:setAttributeValue("vLiq", EMPTY_VALUE)	
		EndIf
	EndIf
	*/
	
	
	oCobr:addElementNode(oFat)

return

/**
* Instancia o objeto que representa a tag "duplicata"
**/ 
static function DoDuplicata()
	
	local cVDup		  := ""
	local aAttribute  := retArrayAttribute("infNfe:_cobr:_dup")
	Local nI 		  := 0
	
	if isEmpty(aAttribute)
		oDuplicata := MsafNFeTag():newMsafNFeTag("duplicata")
		oDuplicata:setAttributeValue("nDup"	 , EMPTY_VALUE)
		oDuplicata:setAttributeValue("dVenc" , EMPTY_VALUE)
		oDuplicata:setAttributeValue("vDup"	 , EMPTY_VALUE)
	endIf
	
	for nI	:= 1 to len(aAttribute)
		
		oDuplicata := MsafNFeTag():newMsafNFeTag("duplicata")
		//oDuplicata:setAttributeValue("nDup"	 , aAttribute[nI]:_Dup:text)
		oDuplicata:setAttributeValue("nDup"	 , "00" + cValToChar(nI))
		oDuplicata:setAttributeValue("dVenc" , aAttribute[nI]:_dtVenc:text)
		
		cVDup := aAttribute[nI]:_vDup:text
		oDuplicata:setAttributeValue("vDup", if(Val(cVDup) > 0, cVDup, EMPTY_VALUE))
	
	next nI
			
	oCobr:addElementNode(oDuplicata)

return

/**
* Instancia o objeto que representa a tag "pag"
**/ 
static function DoPag()
	
	oPag := MsafNFeTag():newMsafNFeTag("pag")

	oNota:addElementNode(oPag)

return

/**
* Instancia o objeto que representa a tag "pag"
**/ 
static function DoDetPag()
	local aAttribute  	:= retArrayAttribute("infNfe:_pag:_detPag")
	local cvPag 		:= replace(Transform(SF2->F2_VALBRUT,"@E 9999999.99"),",",".")
	
	if !Empty(SF2->F2_DUPL)	
		if isEmpty(aAttribute)
			oDetPag := MsafNFeTag():newMsafNFeTag("detPag")
			oDetPag:setAttributeValue("indPag", "0")
			oDetPag:setAttributeValue("tPag", "15")			
			oDetPag:setAttributeValue("vPag", cvPag)
			oDetPag:setAttributeValue("xPag", EMPTY_VALUE)
			oDetPag:setAttributeValue("dPag", EMPTY_VALUE)
		endif   			
	Else
		if isEmpty(aAttribute)
			oDetPag := MsafNFeTag():newMsafNFeTag("detPag")
			oDetPag:setAttributeValue("indPag", EMPTY_VALUE)
			oDetPag:setAttributeValue("tPag", "90")			
			oDetPag:setAttributeValue("vPag","0")
			oDetPag:setAttributeValue("xPag", EMPTY_VALUE)
			oDetPag:setAttributeValue("dPag", EMPTY_VALUE)
		endif   		
	EndIf	
			
	oPag:addElementNode(oDetPag)

return

/**
* Instancia o objeto que representa a tag "card"
**/ 
static function DoCard()
	
	oCard := MsafNFeTag():newMsafNFeTag("card")
	
	oCard:setAttributeValue("tpIntegra",EMPTY_VALUE)
	oCard:setAttributeValue("CNPJ",EMPTY_VALUE)
	oCard:setAttributeValue("tBand",EMPTY_VALUE)
	oCard:setAttributeValue("cAut",EMPTY_VALUE)
	oCard:setAttributeValue("CNPJReceb",EMPTY_VALUE)
	oCard:setAttributeValue("idTermpag",EMPTY_VALUE)
	
	oDetPag:addElementNode(oCard)

return 

/**
* Instancia o objeto que representa a tag "pag"
**/ 
static function DoSeqPag()
	local lFormatZero := .F.
	local cTax		  := "pag"
	local cAliq		  := "" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetPag, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetPag, "aliquota","tributo")
	
	oPag_valorf := MsafNFeTag():newMsafNFeTag(" ")
                                                                                         
	oPag_valorf:setAttributeValue("vTroco",retValTax(cTax,cAliq, oDetPag, "valor","tributo")) 
	
	oPag:addElementNode(oPag_valorf)
	
return   

/**
* Instancia o objeto que representa a tag "inf_Adic"
**/ 
static function DoInfAdic()

	Local cMsg := ""
	
	oInf_Adic := MsafNFeTag():newMsafNFeTag("inf_Adic")
	
	If (FwUnitBusiness() == DHL_BUSINESSUNIT_AG2)
		cMsg += retValueAttribute("infNfe:_infAdic:_fisco:text") + " "
		cMsg += retValueAttribute("infNfe:_infAdic:_cpl:text")
		
		if len(cMsg) > 1999
			oInf_Adic:setAttributeValue("infAdFisco",substr(cMsg, 1, 1999))
			oInf_Adic:setAttributeValue("infCpl", substr(cMsg, 2000, len(cMsg)))
		else 			
			oInf_Adic:setAttributeValue("infAdFisco",cMsg)
			oInf_Adic:setAttributeValue("infCpl", "")
		endIf
		
	Else
		oInf_Adic:setAttributeValue("infAdFisco",retValueAttribute("infNfe:_infAdic:_fisco:text"))
		oInf_Adic:setAttributeValue("infCpl",retValueAttribute("infNfe:_infAdic:_cpl:text"))
	EndIf
	
	oNota:addElementNode(oInf_Adic)

return

/**
* Instancia o objeto que representa a tag "inf_Adic"
**/ 
static function DoInfRespTec()

	Local cMsg := ""
	
	oInf_RespTec := MsafNFeTag():newMsafNFeTag("infRespTec")
	
	oInf_RespTec:setAttributeValue("CNPJ",retValueAttribute("infNfe:_infRespTec:_CNPJ:text"))
	oInf_RespTec:setAttributeValue("xContato",retValueAttribute("infNfe:_infRespTec:_contato:text"))
	oInf_RespTec:setAttributeValue("email",retValueAttribute("infNfe:_infRespTec:_email:text"))
	oInf_RespTec:setAttributeValue("fone",retValueAttribute("infNfe:_infRespTec:_fone:text"))
	
	
	oNota:addElementNode(oInf_RespTec)

return

/**
* Instancia o objeto que representa a sequencia da tag "icms_st"
**/ 
static function DoSeqRTec()
	oSeq_RespTec := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	oSeq_RespTec:setAttributeValue("idCSRT", retValueAttribute("infNfe:_infRespTec:_idCSRT:text")) 
	oSeq_RespTec:setAttributeValue("hashCSRT", retValueAttribute("infNfe:_infRespTec:_hashCSRT:text")) 
	
	oInf_RespTec:addElementNode(oSeq_RespTec)
	
Return

/**
* Instancia o objeto que representa a tag "uso_livre_c"
**/ 
static function DoUsoCLivre()

	Local cMsg1 := "" //Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto
	Local cMsg2 := "" //Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto

	oUso_livre_c := MsafNFeTag():newMsafNFeTag("uso_livre_c")

//Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto (já gravada no XML pelo NFESEFAZ.prw) - INÍCIO
	If (FwUnitBusiness() == DHL_BUSINESSUNIT_AG2)
		cMsg1 := retValueAttribute("infNfe:_infAdic:_obsCont:_xCampo:text")
		cMsg2 := retValueAttribute("infNfe:_infAdic:_obsCont:_xTexto:text")
		
		oUso_livre_c:setAttributeValue("xCampo",cMsg1)
		oUso_livre_c:setAttributeValue("xTexto",cMsg2)
		
	Else

//Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto (já gravada no XML pelo NFESEFAZ.prw) - FINAL

		oUso_livre_c:setAttributeValue("xCampo",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
		oUso_livre_c:setAttributeValue("xTexto",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf

//Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto (já gravada no XML pelo NFESEFAZ.prw) - INÍCIO
	EndIf
//Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto (já gravada no XML pelo NFESEFAZ.prw) - FINAL

	oInf_Adic:addElementNode(oUso_livre_c)

return

/**
* Instancia o objeto que representa a tag "uso_livre_f"
**/ 
static function DoUsoFLivre()
	
	oUso_livre_f := MsafNFeTag():newMsafNFeTag("uso_livre_f")

	oUso_livre_f:setAttributeValue("xCampo",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oUso_livre_f:setAttributeValue("xTexto",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	
	oInf_Adic:addElementNode(oUso_livre_f)

return

/**
* Instancia o objeto que representa a tag "proc_referenciado"
**/ 
static function DoProcReferenciado()

	local nI := 0
	local aAttribute	:=  retArrayAttribute("infNfe:_infAdic:_procRef")

	if isEmpty(aAttribute)
		oProc_referenciado := MsafNFeTag():newMsafNFeTag("proc_referenciado")

		oProc_referenciado:setAttributeValue("nProc"		,EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
		oProc_referenciado:setAttributeValue("indProc"	,EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
		oProc_referenciado:setAttributeValue("tpAto"	,EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
		
		oInf_Adic:addElementNode(oProc_referenciado)
	endIf
		
	for nI := 1 to len(aAttribute)
	
		oProc_referenciado := MsafNFeTag():newMsafNFeTag("proc_referenciado")

		oProc_referenciado:setAttributeValue("nProc"		,getObjectProperty(aAttribute[nI], "_nProc:text"))
		oProc_referenciado:setAttributeValue("indProc"	,getObjectProperty(aAttribute[nI], "_indProc:text"))
		oProc_referenciado:setAttributeValue("tpAto"	,getObjectProperty(aAttribute[nI], "_tpAto:text"))
		
		oInf_Adic:addElementNode(oProc_referenciado)
	next nI
	
return

/**
* Instancia o objeto que representa a tag "exporta"
**/ 
static function DoExporta()
	
	oExporta := MsafNFeTag():newMsafNFeTag("exporta")

	oExporta:setAttributeValue("UFSaidaPais",retValueAttribute("infNfe:_exporta:_UFEmbarq:text"))//TODO Tag Diferente do nfesefaz
	oExporta:setAttributeValue("xLocExporta",retValueAttribute("infNfe:_exporta:_locembarq:text"))//TODO Tag Diferente do nfesefaz
	oExporta:setAttributeValue("xLocDespacho",retValueAttribute("infNfe:_exporta:_locdespacho:text"))//TODO Tag Diferente do nfesefaz
	
	oNota:addElementNode(oExporta)

return

/**
* Instancia o objeto que representa a tag 
**/ 
static function DoCompra()
	
	oCompra := MsafNFeTag():newMsafNFeTag("compra")

	oCompra:setAttributeValue("xNEmp", retValueAttribute("infNfe:_compra:_nEmp:text"))
	oCompra:setAttributeValue("xPed",retValueAttribute("infNfe:_compra:_Pedido:text"))
	oCompra:setAttributeValue("xCont",retValueAttribute("infNfe:_compra:_Contrato:text"))
	
	oNota:addElementNode(oCompra)

return

/**
* Instancia o objeto que representa a tag "cana"
**/ 
static function DoCana()
	
	oCana := MsafNFeTag():newMsafNFeTag("cana")

	oCana:setAttributeValue("safra",EMPTY_VALUE)
	oCana:setAttributeValue("ref",EMPTY_VALUE)
	
	oNota:addElementNode(oCana)

return

/**
* Instancia o objeto que representa a tag "cana_forn_diario"
**/ 
static function DoCanaFornDiario()
	
	oCana_forn_diario := MsafNFeTag():newMsafNFeTag("cana_forn_diario")

	oCana_forn_diario:setAttributeValue("dia",EMPTY_VALUE)
	oCana_forn_diario:setAttributeValue("qtde",EMPTY_VALUE)
	
	oCana:addElementNode(oCana_forn_diario)

return

/**
* Instancia o objeto que representa o atributo "qTotMes"
*/ 
static function DoTotMesAttrib()
	
	oTotMes := MsafNFeTag():newMsafNFeTag("")

	oTotMes:setAttributeValue("qTotMes",EMPTY_VALUE)
	oTotMes:setAttributeValue("qTotAnt",EMPTY_VALUE)
	oTotMes:setAttributeValue("qTotGer",EMPTY_VALUE)
	
	oCana:addElementNode(oTotMes)

return

/**
* Instancia o objeto que representa a tag "cana_deducao"
**/ 
static function DoCanaDeducao()
	
	oCana_deducao := MsafNFeTag():newMsafNFeTag("cana_deducao")

	oCana_deducao:setAttributeValue("xDed",EMPTY_VALUE)
	oCana_deducao:setAttributeValue("vDed",EMPTY_VALUE)
	
	oCana:addElementNode(oCana_deducao)

return

/**
* Instancia o objeto que representa o atributo "vFor"
*/ 
static function DoTotDedAttrib()
	
	oTotDed := MsafNFeTag():newMsafNFeTag("")

	oTotDed:setAttributeValue("vFor",EMPTY_VALUE)
	oTotDed:setAttributeValue("vTotDed",EMPTY_VALUE)
	oTotDed:setAttributeValue("vLiqFor",EMPTY_VALUE)
	
	oCana:addElementNode(oTotDed)

return

/**
* Instancia o objeto que representa a tag "param_gerais"
**/ 
static function DoParamGerais()
	
	oParam_gerais := MsafNFeTag():newMsafNFeTag("param_gerais")

	oParam_gerais:setAttributeValue("dsImpressora",EMPTY_VALUE) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oParam_gerais:setAttributeValue("numeroEmbarque",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oParam_gerais:setAttributeValue("nrItens",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	
	oNota:addElementNode(oParam_gerais)

return

/**
* Instancia o objeto que representa a tag "contingencia_externa" 	
**/ 
static function DoContingenciaExterna()
	
	oContingencia_externa := MsafNFeTag():newMsafNFeTag("contingencia_externa")

	oContingencia_externa:setAttributeValue("flag_conting_ext",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oContingencia_externa:setAttributeValue("Dt_Ent_Cont",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oContingencia_externa:setAttributeValue("Dt_Sai_Cont",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oContingencia_externa:setAttributeValue("Mot_Cont_ext",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oContingencia_externa:setAttributeValue("cEvento"	,EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	
	oParam_gerais:addElementNode(oContingencia_externa)   
	
return 

/**
* Instancia o objeto que representa o atributo "contingencia_externa" - sequencia
*/ 
static function DoSeqContExt()                                                   
	oContExt := MsafNFeTag():newMsafNFeTag("")
	
	//Alterado por Denis Dias | 15/06/2018 --contingencia_externa--;
	oContExt:setAttributeValue("usuarioEmitente","")
	oContExt:setAttributeValue("campoUsoInterno","")
	oContExt:setAttributeValue("enviaPrinter","")
	oContExt:setAttributeValue("nomenclaturaArquivos","")
	
	oParam_gerais:addElementNode(oContExt)
return

/**
* Instancia o objeto que representa o atributo "usuarioEmitente"
*/ 
static function DoUsuarioEmitente()
	
	oUsuarioEmitente := MsafNFeTag():newMsafNFeTag("")

	oUsuarioEmitente:setAttributeValue("usuarioEmitente",EMPTY_VALUE)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	
	oParam_gerais:addElementNode(oUsuarioEmitente)

return

/**
* Instancia o objeto que representa a tag "item_nota"
**/ 
static function DoItemNota()
	
	oItem_nota := MsafNFeTag():newMsafNFeTag("item_nota")
	
	oNota:addElementNode(oItem_nota)

return

/**
* Instancia o objeto que representa a tag "det"
**/ 
static function DoDet(oDetProd)
		
	oDet := MsafNFeTag():newMsafNFeTag("det")
	
	oDet:setAttributeValue("nItem",validTagValue("oDetProd:_nItem:text"))
	
	oItem_nota:addElementNode(oDet)
	
return

/**
* Instancia o objeto que representa a tag "prod"
**/ 
static function DoProd()
	
	Local lFormatAccent := .f.

	oProd := MsafNFeTag():newMsafNFeTag("prod")

	oProd:setAttributeValue("cProd"	,validTagValue("oDetProd:_prod:_cProd:text"))
	oProd:setAttributeValue("cEAN"	,validTagValue("oDetProd:_prod:_EAN:text"))
	oProd:setAttributeValue("cBarra",validTagValue("oDetProd:_prod:_cBarra:text"))
	
	If (FWUnitBusiness() == DHL_BUSINESSUNIT_AG2)
		oProd:setAttributeValue("xProd"	,validTagValue("oDetProd:_prod:_Prod:text"),,lFormatAccent)
	Else
		oProd:setAttributeValue("xProd"	,validTagValue("oDetProd:_prod:_Prod:text"))
	EndIf
	oProd:setAttributeValue("NCM"	,validTagValue("oDetProd:_prod:_NCM:text"))

	// INICIO Pablo Regis 27/11/2026 - o DoSeqLiq() SAIU daqui.
	// A intencao era o bloco 110.01 ser o ultimo elemento do prod, mas chamar
	// de dentro do DoProd() produzia o oposto: o DoProd() roda ANTES de DoNve,
	// DoSeqXML, DoEXTIPI, DoDi, DoDetExport, DoXPed, DoRastro, DoProdEspecifico
	// e DoObsItem - todos com oProd:addElementNode() - entao o bloco saia como
	// PRIMEIRO filho, logo depois do NCM, deslocando os valores inline do
	// EXTIPI. A chamada foi para o DoDetProd(), depois do DoObsItem().
	// FIM Pablo Regis 27/11/2026
	oDet:addElementNode(oProd)  //Alterado por Denis Dias 16/06/2018

return

/**
* Instancia o objeto que representa a tag "nve"
**/ 
static function DoNve()
	
	oNve := MsafNFeTag():newMsafNFeTag("nve")
	
	oNve:setAttributeValue("NVE",validTagValue("oDetProd:_prod:_NVE:text"))
	
	oProd:addElementNode(oNve)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML"
  Alterado por Denis Dias | 10/06/2018 | tag adicionada pois não existia para a nova versão 4.0
**/
static function DoSeqXML()
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	oSeqXML:setAttributeValue("CEST",validTagValue("oDetProd:_prod:_CEST:text"))
	oSeqXML:setAttributeValue("indEscala",validTagValue("oDetProd:_prod:_indEscala:text"))
	oSeqXML:setAttributeValue("CNPJFab",validTagValue("oDetProd:_prod:_CNPJFab:text"))
	
	oProd:addElementNode(oSeqXML)
return

/**
* Instancia o objeto que representa o atributo "EXTIPI"
*/ 
static function DoEXTIPI()
	
	Local _cOutro	:= ""

	oEXTIPI := MsafNFeTag():newMsafNFeTag("")
		
	oEXTIPI:setAttributeValue("cBenef"		,validTagValue("oDetProd:_prod:_cBenef:text"))  //Alterado por Denis Dias | 15/06/2018 - Alterado para cBenef conforme Doc. MasterSAF 4.0
	oEXTIPI:setAttributeValue("tpCredPresIBSZFM"		,validTagValue("oDetProd:_prod:_tpCredPresIBSZFM:text"))
	oExTIPI:setAttributeValue("EXTIPI"		,validTagValue("oDetProd:_prod:_EXTIPI:text"))
	oEXTIPI:setAttributeValue("CFOP"		,validTagValue("oDetProd:_prod:_CFOP:text"))
	oEXTIPI:setAttributeValue("uCom"		,validTagValue("oDetProd:_prod:_uCom:text"))
	oEXTIPI:setAttributeValue("qCom"		,validTagValue("oDetProd:_prod:_qCom:text"))
	oEXTIPI:setAttributeValue("vUnCom"		,validTagValue("oDetProd:_prod:_vUnCom:text"))
	oEXTIPI:setAttributeValue("vProd"		,validTagValue("oDetProd:_prod:_vProd:text"))
	// INICIO Pablo Regis 21/11/2026 - vUnComLiq/vProdLiq REMOVIDOS deste bloco.
	// O EXTIPI e bloco EXISTENTE: inserir campo no meio desloca 14 posicoes de
	// TODAS as notas. Religar somente quando o leiaute Mastersaf 2027 confirmar
	// o offset. As funcoes de leitura permanecem no fonte.
	// FIM Pablo Regis 21/11/2026
	oEXTIPI:setAttributeValue("cEANTrib"	,validTagValue("oDetProd:_prod:_eantrib:text"))
	oEXTIPI:setAttributeValue("cBarraTrib"	,validTagValue("oDetProd:_prod:_barratrib:text"))
	oEXTIPI:setAttributeValue("uTrib"		,validTagValue("oDetProd:_prod:_uTrib:text"))
	oEXTIPI:setAttributeValue("qTrib"		,validTagValue("oDetProd:_prod:_qTrib:text"))
	oEXTIPI:setAttributeValue("vUnTrib"		,validTagValue("oDetProd:_prod:_vUnTrib:text"))
	oEXTIPI:setAttributeValue("vFrete"		,validTagValue("oDetProd:_prod:_vFrete:text"))
	oEXTIPI:setAttributeValue("vSeg"		,validTagValue("oDetProd:_prod:_vSeg:text"))
	oEXTIPI:setAttributeValue("vDesc"		,validTagValue("oDetProd:_prod:_vDesc:text"))
	// oEXTIPI:setAttributeValue("vOutro"		,validTagValue("oDetProd:_prod:_vOutro:text"))
	_cOutro	:= getVOutroItem()

	If Val(_cOutro) == 0
		oEXTIPI:setAttributeValue("vOutro"		, EMPTY_VALUE )
	Else
		oEXTIPI:setAttributeValue("vOutro"		, _cOutro )
	EndIf
	


	
	oEXTIPI:setAttributeValue("indTot"		,validTagValue("oDetProd:_prod:_indTot:text"))
	oEXTIPI:setAttributeValue("indBemMovelUsado",validTagValue("oDetProd:_prod:_indBemMovelUsado:text"))
	
	oProd:addElementNode(oEXTIPI)

return

/**
* Instancia o objeto que representa a tag "di" 
**/ 
static function DoDi()
	
	oDi := MsafNFeTag():newMsafNFeTag("di")
	
	oDi:setAttributeValue("nDi"				,validTagValue("oDetProd:_prod:_DI:_nDi:text"))
	oDi:setAttributeValue("dDi"				,validTagValue("oDetProd:_prod:_DI:_dtDi:text"))
	oDi:setAttributeValue("xLocDesemb"		,validTagValue("oDetProd:_prod:_DI:_LocDesemb:text"))
	oDi:setAttributeValue("UFDesemb"		,validTagValue("oDetProd:_prod:_DI:_UFDesemb:text"))
	oDi:setAttributeValue("dDesemb"			,validTagValue("oDetProd:_prod:_DI:_dtDesemb:text"))
	oDi:setAttributeValue("tpViaTransp"		,validTagValue("oDetProd:_prod:_DI:_viaTransp:text"))
	oDi:setAttributeValue("vAFRMM"			,validTagValue("oDetProd:_prod:_DI:_AFRMM:text"))
	oDi:setAttributeValue("tpIntermedio"	,validTagValue("oDetProd:_prod:_DI:_intermedio:text"))
	oDi:setAttributeValue("CNPJ"			,validTagValue("oDetProd:_prod:_DI:_CNPJ:text"))
	oDi:setAttributeValue("CPF"				,validTagValue("oDetProd:_prod:_DI:_CPF:text"))
	oDi:setAttributeValue("UFTerceiro"		,validTagValue("oDetProd:_prod:_DI:_UfTerceiro:text"))
	oDi:setAttributeValue("cExportador"		,validTagValue("oDetProd:_prod:_DI:_Exportador:text"))

	oProd:addElementNode(oDi)

return

/**
* Instancia o objeto que representa a tag "adi"
**/ 
static function DoAdi()
	
	oAdi := MsafNFeTag():newMsafNFeTag("adi")

	oAdi:setAttributeValue("nAdicao"		,validTagValue("oDetProd:_prod:_di:_adicao:_Adicao:text"))
	oAdi:setAttributeValue("nSeqAdic"		,validTagValue("oDetProd:_prod:_di:_adicao:_SeqAdic:text"))
	oAdi:setAttributeValue("cFabricante"	,validTagValue("oDetProd:_prod:_di:_adicao:_Fabricante:text"))
	oAdi:setAttributeValue("vDescDi"		,validTagValue("oDetProd:_prod:_di:_adicao:_vDescDI:text"))
	oAdi:setAttributeValue("nDraw"			,validTagValue("oDetProd:_prod:_di:_adicao:_draw:text"))
	
	oDi:addElementNode(oAdi)

return

/**
* Instancia o objeto que representa a tag "det_Export"
**/ 
static function DoDetExport(cDraw)
	
	oDet_Export := MsafNFeTag():newMsafNFeTag("det_Export")

	oDet_Export:setAttributeValue("nDraw",validTagValue("oDetProd:_prod:_detExport:_draw:text"))
	
	oProd:addElementNode(oDet_Export)

return

/**
* Instancia o objeto que representa a tag "export_Ind"
**/ 
static function DoExportInd()
	
	oExport_Ind := MsafNFeTag():newMsafNFeTag("export_Ind")
	
	oExport_Ind:setAttributeValue("nRE"		,validTagValue("oDetProd:_prod:_detExport:_exportInd:_nre:text"))
	oExport_Ind:setAttributeValue("chNFe"		,validTagValue("oDetProd:_prod:_detExport:_exportInd:_chnfe:text"))
	oExport_Ind:setAttributeValue("qExport"	,validTagValue("oDetProd:_prod:_detExport:_exportInd:_qExport:text"))
	
	oDet_Export:addElementNode(oExport_Ind)

return

/**
* Instancia o objeto que representa o atributo "xPed"
*/ 
static function DoXPed()
	
	oXPed := MsafNFeTag():newMsafNFeTag("")

	oXPed:setAttributeValue("xPed"		,validTagValue("oDetProd:_prod:_xPed:text"))
	oXPed:setAttributeValue("nItemPed"	,validTagValue("oDetProd:_prod:_nItemPed:text"))
	oXPed:setAttributeValue("nFCI"		,validTagValue("oDetProd:_prod:_nFCI:text"))
	
	oProd:addElementNode(oXPed)

return

/**
* Instancia o objeto que representa a tag "rastro"
  Adicionado por Denis Dias | 10/06/2018 - tag rastro - rastreabilidade do produto NFe 4.0
**/ 
static function DoRastro()
	
	oRastroProd := MsafNFeTag():newMsafNFeTag("rastro")
	oRastroProd:setAttributeValue("nLote"		,validTagValue("oDetProd:_prod:_rastro:_nLote:text"))
	oRastroProd:setAttributeValue("qLote"		,validTagValue("oDetProd:_prod:_rastro:_qLote:text"))
	oRastroProd:setAttributeValue("dFab"		,validTagValue("oDetProd:_prod:_rastro:_dFab:text"))
	oRastroProd:setAttributeValue("dVal"		,validTagValue("oDetProd:_prod:_rastro:_dVal:text"))
	oRastroProd:setAttributeValue("cAgreg"		,validTagValue("oDetProd:_prod:_rastro:_cAgreg:text"))
	
	oProd:addElementNode(oRastroProd)

return

/**
* Instancia o objeto que representa a tag "prod_especifico"
**/ 
static function DoProdEspecifico()
	
	oProd_especifico := MsafNFeTag():newMsafNFeTag("prod_especifico")
	
	oProd:addElementNode(oProd_especifico)

return

/**
* Instancia o objeto que representa a tag "veic_Prod"
**/ 
static function DoVeicProd()
	
	oVeic_Prod := MsafNFeTag():newMsafNFeTag("veic_Prod")
	
	oVeic_Prod:setAttributeValue("tpOp"	,validTagValue("oDetProd:_prod:_veicProd:_tpOp:text"))
	oVeic_Prod:setAttributeValue("chassi"	,validTagValue("oDetProd:_prod:_veicProd:_chassi:text"))
	oVeic_Prod:setAttributeValue("cCor"	,validTagValue("oDetProd:_prod:_veicProd:_cCor:text"))
	oVeic_Prod:setAttributeValue("xcor"	,validTagValue("oDetProd:_prod:_veicProd:_xCor:text"))
	oVeic_Prod:setAttributeValue("pot"		,validTagValue("oDetProd:_prod:_veicProd:_pot:text"))
	oVeic_Prod:setAttributeValue("cilin"	,validTagValue("oDetProd:_prod:_veicProd:_Cilin:text"))
	oVeic_Prod:setAttributeValue("pesoL"	,validTagValue("oDetProd:_prod:_veicProd:_pesol:text"))
	oVeic_Prod:setAttributeValue("pesoB"	,validTagValue("oDetProd:_prod:_veicProd:_pesob:text"))
	oVeic_Prod:setAttributeValue("nSerie"	,validTagValue("oDetProd:_prod:_veicProd:_nserie:text"))
	oVeic_Prod:setAttributeValue("tpComb"	,validTagValue("oDetProd:_prod:_veicProd:_tpComb:text"))
	oVeic_Prod:setAttributeValue("nMotor"	,validTagValue("oDetProd:_prod:_veicProd:_nmotor:text"))
	oVeic_Prod:setAttributeValue("CMT"		,validTagValue("oDetProd:_prod:_veicProd:_CMT:text"))
	oVeic_Prod:setAttributeValue("dist"	,validTagValue("oDetProd:_prod:_veicProd:_dist:text"))
	oVeic_Prod:setAttributeValue("anoMod"	,validTagValue("oDetProd:_prod:_veicProd:_anomod:text"))
	oVeic_Prod:setAttributeValue("anoFab"	,validTagValue("oDetProd:_prod:_veicProd:_anofab:text"))
	oVeic_Prod:setAttributeValue("tpPint"	,validTagValue("oDetProd:_prod:_veicProd:_tppint:text"))
	oVeic_Prod:setAttributeValue("tpVeic"	,validTagValue("oDetProd:_prod:_veicProd:_tpveic:text"))
	oVeic_Prod:setAttributeValue("espveic"	,validTagValue("oDetProd:_prod:_veicProd:_espvei:text"))
	oVeic_Prod:setAttributeValue("VIN"		,validTagValue("oDetProd:_prod:_veicProd:_vin:text"))
	oVeic_Prod:setAttributeValue("condVeic",validTagValue("oDetProd:_prod:_veicProd:_condvei:text"))
	oVeic_Prod:setAttributeValue("cMod"	,validTagValue("oDetProd:_prod:_veicProd:_cMod:text"))
	oVeic_Prod:setAttributeValue("cCorDENATRAN",validTagValue("oDetProd:_prod:_veicProd:_cCorDENATRAN:text"))
	oVeic_Prod:setAttributeValue("lota"	,validTagValue("oDetProd:_prod:_veicProd:_Lota:text"))
	oVeic_Prod:setAttributeValue("tpRest"	,validTagValue("oDetProd:_prod:_veicProd:_tpRest:text"))
	
	oProd_especifico:addElementNode(oVeic_Prod)

return

/**
* Instancia o objeto que representa a tag "medicamento"
**/ 
static function DoMedicamento()
	//Adicionado por Denis Dias | 21/06/2018
	local cProdAnv := validTagValue("oDetProd:_prod:_med:_cProdANVISA:text")
	local vPMC     := ""
	                  
	if( !empty(cProdAnv) )
		vPMC := validTagValue("oDetProd:_prod:_med:_vPMC:text")
	else
		vPMC := EMPTY_VALUE
	endif
	
	oMedicamento := MsafNFeTag():newMsafNFeTag("medicamento")
	//Alterado por Denis Dias | 10/06/2018 - medicamentos - alterado pois agora só são passadas 2 tags
	/*oMedicamento:setAttributeValue("nLote"	,validTagValue("oDetProd:_prod:_med:_Lote:text"))
	oMedicamento:setAttributeValue("qLote"	,validTagValue("oDetProd:_prod:_med:_qLote:text"))
	oMedicamento:setAttributeValue("dFab"	,validTagValue("oDetProd:_prod:_med:_dtFab:text"))
	oMedicamento:setAttributeValue("dVal"	,validTagValue("oDetProd:_prod:_med:_dtVal:text"))
	oMedicamento:setAttributeValue("Vpmc"	,validTagValue("oDetProd:_prod:_med:_vPMC:text"))*/
	
	oMedicamento:setAttributeValue("cProdANVISA"	,cProdAnv) //Emerson Holanda 04/04/22 - Alterada a posição do array

	if !empty(validTagValue("oDetProd:_prod:_med:_MotivoIsencao:text"))
		oMedicamento:setAttributeValue("xMotivoIsencao"	,validTagValue("oDetProd:_prod:_med:_MotivoIsencao:text"))
	else
		if !empty(cProdAnv) 
			oMedicamento:setAttributeValue("xMotivoIsencao"	,"ISENTO")
		else
			oMedicamento:setAttributeValue("xMotivoIsencao"	,EMPTY_VALUE)
		endIf
	endIf
	
	//oMedicamento:setAttributeValue("cProdANVISA"	,cProdAnv)
	oMedicamento:setAttributeValue("vPMC"			,vPMC)
	
	oProd_especifico:addElementNode(oMedicamento)

return

/**
* Instancia o objeto que representa a tag "armamento"
**/ 
static function DoArmamento()
	
	oArmamento := MsafNFeTag():newMsafNFeTag("armamento")

	oArmamento:setAttributeValue("tpArma"	,validTagValue("oDetProd:_prod:_arma:_tpArma:text"))
	oArmamento:setAttributeValue("nSerie"	,validTagValue("oDetProd:_prod:_arma:_nSerie:text"))
	oArmamento:setAttributeValue("nCano"	,validTagValue("oDetProd:_prod:_arma:_nCano:text"))
	oArmamento:setAttributeValue("descr"	,validTagValue("oDetProd:_prod:_arma:_descr:text"))
	
	oProd_especifico:addElementNode(oArmamento)

return

/**
* Instancia o objeto que representa a tag "comb"
**/ 
static function DoComb()
	
	oComb := MsafNFeTag():newMsafNFeTag("comb")
	oComb:setAttributeValue("cProdANP"	,validTagValue("oDetProd:_prod:_comb:_cprodanp:text"))

	// Alterado por Denis Dias | 10/06/2018 - tags adicionadas
	oComb:setAttributeValue("descANP"	,validTagValue("oDetProd:_prod:_comb:_descanp:text"))
	oComb:setAttributeValue("pGLP"		,validTagValue("oDetProd:_prod:_comb:_pglp:text"))
	oComb:setAttributeValue("pGNn"		,validTagValue("oDetProd:_prod:_comb:_pgnn:text"))
	oComb:setAttributeValue("pGNi"		,validTagValue("oDetProd:_prod:_comb:_pgni:text"))
	oComb:setAttributeValue("vPart"		,validTagValue("oDetProd:_prod:_comb:_vpart:text"))	
	// Alterado por Denis Dias | 10/06/2018 - tags adicionadas

	oComb:setAttributeValue("CODIF"		,validTagValue("oDetProd:_prod:_comb:_codif:text"))
	oComb:setAttributeValue("qTemp"		,validTagValue("oDetProd:_prod:_comb:_qTemp:text"))
	oComb:setAttributeValue("UFCons"	,validTagValue("oDetProd:_prod:_comb:_ICMSCONS_:UFCons:text"))
	
	oProd_especifico:addElementNode(oComb)

return

/**
* Instancia o objeto que representa a tag "cide"
**/ 
static function DoCide()	
	
	oCide := MsafNFeTag():newMsafNFeTag("cide")

	oCide:setAttributeValue("qbCprod", nil)
	oCide:setAttributeValue("vAliqProd", nil)
	oCide:setAttributeValue("vCIDE", nil)
	
	oComb:addElementNode(oCide)

return

/**
* Instancia o objeto que representa a tag "encerrante"
**/ 
static function DoEncerrante()	
	
	oEncerrante := MsafNFeTag():newMsafNFeTag("encerrante")

	oEncerrante:setAttributeValue("nBico", nil)
	oEncerrante:setAttributeValue("nBomba", nil)
	oEncerrante:setAttributeValue("nTanque", nil)
	oEncerrante:setAttributeValue("vEncIni", nil)
	oEncerrante:setAttributeValue("vEncFim", nil)
	
	oComb:addElementNode(oEncerrante)

return

/**
* Instancia o objeto que representa o atributo "pBio" do nó "comb" 
*/ 
static function DoPBio()
	
	oPBio := MsafNFeTag():newMsafNFeTag("")

	oPBio:setAttributeValue("pBio",EMPTY_VALUE)
	
	oComb:addElementNode(oPBio)

return

/**
* Instancia o objeto que representa o atributo "nRECOPI"
*/ 
static function DoNRecopi()
	
	oNRecopi := MsafNFeTag():newMsafNFeTag("")

	oNRecopi:setAttributeValue("nRECOPI",EMPTY_VALUE)
	
	oProd_especifico:addElementNode(oNRecopi)

return

/**
* Instancia o objeto que representa a tag "obsItem"
**/ 
static function DoObsItem()
	
	oObsItem := MsafNFeTag():newMsafNFeTag("obsItem")
	
	oProd:addElementNode(oObsItem)

return

/**
* Instancia o objeto que representa a tag "obsCont"
**/ 
static function DoObsCont()
	
	oObsCont := MsafNFeTag():newMsafNFeTag("obsCont")

	oObsCont:setAttributeValue("xCampo", EMPTY_VALUE)
	oObsCont:setAttributeValue("xTexto", EMPTY_VALUE)
	
	oObsItem:addElementNode(oObsCont)

return

/**
* Instancia o objeto que representa a tag "obsFisco"
**/ 
static function DoObsFisco()
	
	oObsFisco := MsafNFeTag():newMsafNFeTag("obsFisco")

	oObsFisco:setAttributeValue("xCampo", EMPTY_VALUE)
	oObsFisco:setAttributeValue("xTexto", EMPTY_VALUE)
	
	oObsItem:addElementNode(oObsFisco)

return

/**
* Instancia o objeto que representa a tag "impostos"
**/ 
static function DoImpostos()
	
	local lFormatZero := .T.
	local nTotTrib	  := if (cTypeInv == DHL_NFE_INVOICE_OUTFLOW, SF2->F2_TOTIMP, 0)
	local oUtils	  := IpUtilsObject():newIpUtilsObject()
	
	oImpostos := MsafNFeTag():newMsafNFeTag("impostos")

	oImpostos:setAttributeValue("vTotTrib", if (nTotTrib > 0, oUtils:strAnyType(nTotTrib, "@R 999999999999.99"), ""))	
	
	oDet:addElementNode(oImpostos)

return


/**
* Instancia o objeto que representa a tag "ICMS"
**/ 
static function DoICMS()
	
	oICMS := MsafNFeTag():newMsafNFeTag("ICMS")
	
	oImpostos:addElementNode(oICMS)

return


/**
 * Instancia o objeto que representa a tag "icms_00"
 */ 
static function DoIcms00(oDetProd)
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "00"

	oIcms_00 := MsafNFeTag():newMsafNFeTag("icms_00")

	oIcms_00:setAttributeValue("orig"	,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_00:setAttributeValue("CST"	,retValTax(cTax, cAliq, oDetProd, "CST","tributo", lFormatZero))
	oIcms_00:setAttributeValue("modBC"	,retValTax(cTax, cAliq, oDetProd, "modBC", "tributo", lFormatZero))
	If cTypeInv == DHL_NFE_INVOICE_OUTFLOW
		If SF2->F2_TIPO $ "I"
			lFormatZero := .t.
			oIcms_00:setAttributeValue("vBC"	,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo", lFormatZero))
			lFormatZero := .f.
		Else
			oIcms_00:setAttributeValue("vBC"	,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
		EndIf
	Else
		oIcms_00:setAttributeValue("vBC"	,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
	EndIf
	oIcms_00:setAttributeValue("pICMS"	,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo")) 
	oIcms_00:setAttributeValue("vICMS"	,retValTax(cTax, cAliq, oDetProd, "valor", "tributo")) 
		
	oICMS:addElementNode(oIcms_00)

return 

                          
/**
* Instancia o objeto que representa a tag "ender_Emit - Sequencia"
*/ 
static function DoSICM00() 
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "00"
  
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("pFCP"	,retValTax(cTax, cAliq, oDetProd, "pFCP", "tributo"))
	oSeqXML:setAttributeValue("vFCP"	,retValTax(cTax, cAliq, oDetProd, "vFCP", "tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_00:addElementNode(oSeqXML)	
	
return


/**
* Instancia o objeto que representa a tag "icms_10"
**/ 
static function DoIcms10()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "10"
	
	oIcms_10 := MsafNFeTag():newMsafNFeTag("icms_10")

	oIcms_10:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_10:setAttributeValue("CST"		,retValTax(cTax, cAliq, oDetProd, "CST", "tributo", lFormatZero))
	oIcms_10:setAttributeValue("modBC"	,retValTax(cTax, cAliq, oDetProd, "modBC", "tributo" , lFormatZero)) 
	oIcms_10:setAttributeValue("vBC"	,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
	oIcms_10:setAttributeValue("pICMS"	,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	oIcms_10:setAttributeValue("vICMS"	,retValTax(cTax, cAliq, oDetProd, "valor", "tributo"))		
	
	oICMS:addElementNode(oIcms_10)

return                 
      

/**
* Instancia o objeto que representa a tag "sequencia_XML_FCP - Sequencia"
*/ 
static function DoSICM10()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "10"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML_FCP")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCP"		,retValTax(cTax, cAliq, oDetProd, "vBCFCP", "tributo"))
	oSeqXML:setAttributeValue("pFCP"		,retValTax(cTax, cAliq, oDetProd, "pFCP", "tributo"))
	oSeqXML:setAttributeValue("vFCP"		,retValTax(cTax, cAliq, oDetProd, "vFCP", "tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_10:addElementNode(oSeqXML)	
	
return



//sequenciass - Alterado por Denis Dias | 15/06/2018
static function DoIcmsst10()
	
	local lFormatZero := .F.
	local cTax		  := "ICMSST"
	local cAliq		  := "10"
	
	oIcms_st10 := MsafNFeTag():newMsafNFeTag(" ")	
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0	
//	oIcms_st10:setAttributeValue("modBCST"	,retValTax(cTax, cAliq, oDetProd, "modBCST", "tributo", lFormatZero)	)
//	oIcms_st10:setAttributeValue("pMVAST"		,retValTax(cTax, cAliq, oDetProd, "pMVAST", "tributo")	)
//	oIcms_st10:setAttributeValue("pRedBCST"	,retValTax(cTax, cAliq, oDetProd, "pRedBCST", "tributo")	)
//	oIcms_st10:setAttributeValue("vBCST"		,retValTax(cTax, cAliq, oDetProd, "vBCST", "tributo")	)
//	oIcms_st10:setAttributeValue("pICMSST"	,retValTax(cTax, cAliq, oDetProd, "pICMSST", "tributo")	)
//	oIcms_st10:setAttributeValue("vICMSST"	,retValTax(cTax, cAliq, oDetProd, "vICMSST", "tributo")	)
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_10:setAttributeValue("modBCST"	,retValTax(cTax, cAliq, oDetProd, "modBC", "tributo" , lFormatZero)) 
	oIcms_10:setAttributeValue("pMVAST"		,retValTax(cTax, cAliq, oDetProd, "pmvast", "cpl")) 
	oIcms_10:setAttributeValue("pRedBCST"	,retValTax(cTax, cAliq, oDetProd, "pRedBC", "tributo"))
	oIcms_10:setAttributeValue("vBCST"		,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
	oIcms_10:setAttributeValue("pICMSST"	,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	oIcms_10:setAttributeValue("vICMSST"	,retValTax(cTax, cAliq, oDetProd, "valor", "tributo"))
	
	oIcms_10:addElementNode(oIcms_st10)

return 


/**
* Instancia o objeto que representa a tag "sequencia_XML_FCP - Sequencia"
*/ 
static function DoSSTICM10()  
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "10" 
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML_FCPST")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST"	,retValTax(cTax, cAliq, oDetProd, "vBCFCPST", "tributo"))
	oSeqXML:setAttributeValue("pFCPST"		,retValTax(cTax, cAliq, oDetProd, "pFCPST", "tributo"))
	oSeqXML:setAttributeValue("vFCPST"		,retValTax(cTax, cAliq, oDetProd, "vFCPST", "tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_st10:addElementNode(oSeqXML)	
	
return

/**
* Instancia o objeto que representa a tag "x_icmsst10_deson"
*/ 
static function DoXIcmsSt10Des()

	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "10" 
	
	oXIcmsSt10Des := MsafNFeTag():newMsafNFeTag("x_icmsst10_deson")
	
	oXIcmsSt10Des:setAttributeValue("vICMSSTDeson"	,retValTax(cTax, cAliq, oDetProd, "vICMSSTDeson", "tributo"))
	oXIcmsSt10Des:setAttributeValue("motDesICMSST"	,retValTax(cTax, cAliq, oDetProd, "motDesICMSST", "tributo", lFormatZero))
	
	oIcms_10:addElementNode(oXIcmsSt10Des)	
	
return

/**
* Instancia o objeto que representa a tag "icms_20"
**/ 
static function DoIcms20()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "20"
	
	oIcms_20 := MsafNFeTag():newMsafNFeTag("icms_20")

	oIcms_20:setAttributeValue("orig"	,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_20:setAttributeValue("CST"	,retValTax(cTax, cAliq, oDetProd, "CST", "tributo", lFormatZero))
	oIcms_20:setAttributeValue("modBC"	,retValTax(cTax, cAliq, oDetProd, "modBC", "tributo", lFormatZero))
	oIcms_20:setAttributeValue("pRedBC" ,retValTax(cTax, cAliq, oDetProd, "pRedBC", "tributo"))
	oIcms_20:setAttributeValue("vBC"	,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
	oIcms_20:setAttributeValue("pICMS"	,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	oIcms_20:setAttributeValue("vICMS"	,retValTax(cTax, cAliq, oDetProd, "valor", "tributo"))
	
	oICMS:addElementNode(oIcms_20)

return


/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSICM20()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "20"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCP"	,retValTax(cTax, cAliq, oDetProd, "vBCFCP", "tributo"))
	oSeqXML:setAttributeValue("pFCP"	,retValTax(cTax, cAliq, oDetProd, "pFCP", "tributo"))
	oSeqXML:setAttributeValue("vFCP"	,retValTax(cTax, cAliq, oDetProd, "vFCP", "tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_20:addElementNode(oSeqXML)	
	
return


/**
* Instancia o objeto que representa a tag "x_icms20_deson"
**/ 
static function DoIcms20Deson()
	local cTax		:= "ICMS"
	local cAliq		:= "20"
	
	oIcms20_deson := MsafNFeTag():newMsafNFeTag("x_icms20_deson")

	oIcms20_deson:setAttributeValue("vICMSDeson",retValTax(cTax, cAliq, oDetProd, "vICMSDeson","tributo"))
	oIcms20_deson:setAttributeValue("motDesICMS",retValTax(cTax, cAliq, oDetProd, "motDesICMS","tributo"))
	oIcms20_deson:setAttributeValue("indDeduzDeson",retValTax(cTax, cAliq, oDetProd, "indDeduzDeson","tributo"))
	
	oIcms_20:addElementNode(oIcms20_deson)

return


/**
* Instancia o objeto que representa a tag "icms_30"
**/ 
static function DoIcms30()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "30"
	
	oIcms_30 := MsafNFeTag():newMsafNFeTag("icms_30")

	//oIcms_30:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	//oIcms_30:setAttributeValue("CST"		,retValTax(cTax, cAliq, oDetProd, "CST","tributo", lFormatZero))
	//oIcms_30:setAttributeValue("modBCST"	,retValTax(cTax, cAliq, oDetProd, "modBCST","tributo", lFormatZero))
	//oIcms_30:setAttributeValue("pMVAST"	,retValTax(cTax, cAliq, oDetProd, "pMVAST","tributo"))
	//oIcms_30:setAttributeValue("pRedBCST"	,retValTax(cTax, cAliq, oDetProd, "pRedBCST","tributo"))
	//oIcms_30:setAttributeValue("vBCST"	,retValTax(cTax, cAliq, oDetProd, "vBCST","tributo"))
	//oIcms_30:setAttributeValue("pICMSST"	,retValTax(cTax, cAliq, oDetProd, "aliquota","tributo"))
	//oIcms_30:setAttributeValue("vICMSST"	,retValTax(cTax, cAliq, oDetProd, "valor","tributo"))

	oIcms_30:setAttributeValue("orig"		,retValTax("ICMS", cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_30:setAttributeValue("CST"		,retValTax("ICMSST", cAliq, oDetProd, "CST","tributo", lFormatZero))
	oIcms_30:setAttributeValue("modBCST"	,retValTax("ICMSST", cAliq, oDetProd, "modBC","tributo", lFormatZero))
	oIcms_30:setAttributeValue("pMVAST"		,retValTax("ICMSST", cAliq, oDetProd, "pmvast","cpl"))
	oIcms_30:setAttributeValue("pRedBCST"	,retValTax("ICMSST", cAliq, oDetProd, "pRedBC","tributo"))
	oIcms_30:setAttributeValue("vBCST"		,retValTax("ICMSST", cAliq, oDetProd, "vBC","tributo"))
	oIcms_30:setAttributeValue("pICMSST"	,retValTax("ICMSST", cAliq, oDetProd, "aliquota","tributo"))
	oIcms_30:setAttributeValue("vICMSST"	,retValTax("ICMSST", cAliq, oDetProd, "valor","tributo"))

	oICMS:addElementNode(oIcms_30)

return


/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSICM30()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "30"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST"	,retValTax(cTax, cAliq, oDetProd, "vBCFCPST", "tributo"))
	oSeqXML:setAttributeValue("pFCPST"		,retValTax(cTax, cAliq, oDetProd, "pFCPST", "tributo"))
	oSeqXML:setAttributeValue("vFCPST"		,retValTax(cTax, cAliq, oDetProd, "vFCPST", "tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_30:addElementNode(oSeqXML)	
	
return


/**
* Instancia o objeto que representa a tag "x_icms30_deson"
**/ 
static function DoIcms30Deson()
	
	local cTax	:= "ICMS"
	local cAliq	:= "30"
	
	oIcms30_deson := MsafNFeTag():newMsafNFeTag("x_icms30_deson")

	oIcms30_deson:setAttributeValue("vICMSDeson",retValTax(cTax, cAliq, oDetProd, "vICMSDeson","tributo"))
	oIcms30_deson:setAttributeValue("motDesICMS",retValTax(cTax, cAliq, oDetProd, "motDesICMS","tributo"))
	oIcms30_deson:setAttributeValue("indDeduzDeson",retValTax(cTax, cAliq, oDetProd, "indDeduzDeson","tributo"))
	
	oIcms_30:addElementNode(oIcms30_deson)

return


/**
* Instancia o objeto que representa a tag "icms_40"
**/ 
static function DoIcms40()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "40,41,50"
	
	oIcms_40 := MsafNFeTag():newMsafNFeTag("icms_40")

	oIcms_40:setAttributeValue("orig"	,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_40:setAttributeValue("CST"	,retValTax(cTax, cAliq, oDetProd, "CST", "tributo", lFormatZero))
	
	oICMS:addElementNode(oIcms_40)

return


/**
* Instancia o objeto que representa a tag "x_icms40_deson"
**/ 
static function DoIcms40Deson()
	
	local cTax		 := "ICMS"
	local cAliq		 := "40,41,50" 
	local cEstCBENEF := SuperGetMV("ZZ_CBENEF", ,"")

	If FWUNITBUSINESS() <> "SPL" //Emerson Holanda 24/01/2023 - Nao efetuar a desoneracao para essa unidade de negocio Oracle	
		oIcms40_deson := MsafNFeTag():newMsafNFeTag("x_icms40_deson")	
		
		oIcms40_deson:setAttributeValue("vICMSDeson",retValTax(cTax, cAliq, oDetProd, "valor","tributo"))	
		oIcms40_deson:setAttributeValue("motDesICMS",retValTax(cTax, cAliq, oDetProd, "motDesICMS","tributo"))
		oIcms40_deson:setAttributeValue("indDeduzDeson",retValTax(cTax, cAliq, oDetProd, "indDeduzDeson","tributo"))
		
		oIcms_40:addElementNode(oIcms40_deson)
	EndIf
return


/**
* Instancia o objeto que representa a tag "icms_51"
**/ 
static function DoIcms51()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "51" 
	
	oIcms_51 := MsafNFeTag():newMsafNFeTag("icms_51")

	oIcms_51:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_51:setAttributeValue("CST"		,retValTax(cTax, cAliq, oDetProd, "CST", "tributo", lFormatZero))
	oIcms_51:setAttributeValue("modBC"		,retValTax(cTax, cAliq, oDetProd, "modBC", "tributo", lFormatZero))
	oIcms_51:setAttributeValue("pRedBC"		,retValTax(cTax, cAliq, oDetProd, "pRedBC", "tributo"))
	oIcms_51:setAttributeValue("cBenefRBC"	,retValTax(cTax, cAliq, oDetProd, "cBenefRBC", "tributo", lFormatZero))
	oIcms_51:setAttributeValue("vBC"		,retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
	oIcms_51:setAttributeValue("pICMS"		,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	oIcms_51:setAttributeValue("vICMSOp"	,retValTax(cTax, cAliq, oDetProd, "vICMSOp", "tributo"))
	oIcms_51:setAttributeValue("pDif"		,retValTax(cTax, cAliq, oDetProd, "pDif", "tributo"))
	oIcms_51:setAttributeValue("vICMSDif"	,retValTax(cTax, cAliq, oDetProd, "vICMSDif", "tributo"))
	oIcms_51:setAttributeValue("vICMS"		,retValTax(cTax, cAliq, oDetProd, "valor", "tributo"))

	oICMS:addElementNode(oIcms_51)

return


/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSICM51()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "51"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCP"		,retValTax(cTax, cAliq, oDetProd, "vBCFCP", "tributo"))
	oSeqXML:setAttributeValue("pFCP"		,retValTax(cTax, cAliq, oDetProd, "pFCP", "tributo"))
	oSeqXML:setAttributeValue("vFCP"		,retValTax(cTax, cAliq, oDetProd, "vFCP", "tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_51:addElementNode(oSeqXML)	
	
return

/**
* Instancia o objeto que representa a tag "sequencia_XML_FCP_diferido"
*/ 
static function DoSICM51Dif()   
	
	local cTax		  := "ICMS"
	local cAliq		  := "51"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML_FCP_diferido")
	
	oSeqXML:setAttributeValue("pFCPDif"		,retValTax(cTax, cAliq, oDetProd, "pFCPDif", "tributo"))
	oSeqXML:setAttributeValue("vFCPDif"		,retValTax(cTax, cAliq, oDetProd, "vFCPDif", "tributo"))
	oSeqXML:setAttributeValue("vFCPEfet"	,retValTax(cTax, cAliq, oDetProd, "vFCPEfet", "tributo"))
	
	oIcms_51:addElementNode(oSeqXML)	
	
return

/**
* Instancia o objeto que representa a tag "icms_53"
**/ 
static function DoIcms53()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "53" 
	
	oIcms_53 := MsafNFeTag():newMsafNFeTag("icms_53")

	oIcms_53:setAttributeValue("orig"			,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_53:setAttributeValue("CST"			,retValTax(cTax, cAliq, oDetProd, "CST", "tributo", lFormatZero))
	oIcms_53:setAttributeValue("qBCMono"		,retValTax(cTax, cAliq, oDetProd, "qBCMono", "tributo"))
	oIcms_53:setAttributeValue("adRemICMS"		,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	oIcms_53:setAttributeValue("vICMSMonoOp"	,retValTax(cTax, cAliq, oDetProd, "vICMSMonoOp", "tributo"))
	oIcms_53:setAttributeValue("pDif"			,retValTax(cTax, cAliq, oDetProd, "pDif", "tributo"))
	oIcms_53:setAttributeValue("vICMSMonoDif"	,retValTax(cTax, cAliq, oDetProd, "vICMSMonoDif", "tributo"))
	oIcms_53:setAttributeValue("vICMSMono"		,retValTax(cTax, cAliq, oDetProd, "valor", "tributo"))

	oICMS:addElementNode(oIcms_53)

return

/**
* Instancia o objeto que representa a tag "icms_60"
**/ 
static function DoIcms60()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMS"
	local cAliq			:= "60" 
	
	oIcms_60 := MsafNFeTag():newMsafNFeTag("icms_60")

	oIcms_60:setAttributeValue("orig",retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_60:setAttributeValue("CST",retValTax(cTax, cAliq, oDetProd, "CST","tributo", lFormatZero))		

	oICMS:addElementNode(oIcms_60)

return

/**
* Instancia o objeto que representa a tag "x_icms60_retido"
**/ 
static function DoIcms60Retido()
		
	local cTax	:= "ICMS"
	local cAliq	:= "60" 
	
	oIcms60_retido := MsafNFeTag():newMsafNFeTag("x_icms60_retido")

	oIcms60_retido:setAttributeValue("vBCSTRet"			,retValTax(cTax, cAliq, oDetProd, "vBCSTRet","tributo"))
	oIcms60_retido:setAttributeValue("pST"				,retValTax(cTax, cAliq, oDetProd, "pST","tributo"))
	oIcms60_retido:setAttributeValue("vICMSSubstituto"	,retValTax(cTax, cAliq, oDetProd, "vICMSSubstituto","tributo"))
	oIcms60_retido:setAttributeValue("vICMSSTRet"		,retValTax(cTax, cAliq, oDetProd, "vICMSSTRet","tributo"))

	oIcms_60:addElementNode(oIcms60_retido)

return 

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSICM60()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "60"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPSTRet"	,retValTax(cTax, cAliq, oDetProd, "vBCFCPSTRet","tributo"))
	oSeqXML:setAttributeValue("pFCPSTRet"	,retValTax(cTax, cAliq, oDetProd, "pFCPSTRet","tributo"))
	oSeqXML:setAttributeValue("vFCPSTRet"	,retValTax(cTax, cAliq, oDetProd, "vFCPSTRet","tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_60:addElementNode(oSeqXML)	
	
return

/**
* Instancia o objeto que representa a tag "icms_61"
**/ 
static function DoIcms61()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "61" 
	
	oIcms_61 := MsafNFeTag():newMsafNFeTag("icms_61")

	oIcms_61:setAttributeValue("orig"			,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_61:setAttributeValue("CST"			,retValTax(cTax, cAliq, oDetProd, "CST", "tributo", lFormatZero))
	oIcms_61:setAttributeValue("qBCMonoRet"		,retValTax(cTax, cAliq, oDetProd, "qBCMonoRet", "tributo"))
	oIcms_61:setAttributeValue("adRemICMSRet"	,retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	oIcms_61:setAttributeValue("vICMSMonoRet"	,retValTax(cTax, cAliq, oDetProd, "valor", "tributo"))

	oICMS:addElementNode(oIcms_61)

return

/**
* Instancia o objeto que representa a tag "icms_70"
**/ 
static function DoIcms70()
	
	local lFormatZero  := .F.
	local cTax		   := "ICMS"
	local cAliq		   := "70" 
	
	oIcms_70 := MsafNFeTag():newMsafNFeTag("icms_70")

	oIcms_70:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_70:setAttributeValue("CST"		,retValTax(cTax, cAliq, oDetProd, "CST","tributo", lFormatZero))
	oIcms_70:setAttributeValue("modBC"		,retValTax(cTax, cAliq, oDetProd, "modBC","tributo", lFormatZero))
	oIcms_70:setAttributeValue("pRedBC"		,retValTax(cTax, cAliq, oDetProd, "pRedBC","tributo")) 
	oIcms_70:setAttributeValue("vBC"		,retValTax(cTax, cAliq, oDetProd, "vBC","tributo")) 
	oIcms_70:setAttributeValue("pICMS"		,retValTax(cTax, cAliq, oDetProd, "aliquota","tributo")) 
	oIcms_70:setAttributeValue("vICMS"		,retValTax(cTax, cAliq, oDetProd, "valor","tributo")) 

	oICMS:addElementNode(oIcms_70)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSICM70()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "70"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML_FCP")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCP"		,retValTax(cTax, cAliq, oDetProd, "vBCFCP","tributo")) 
	oSeqXML:setAttributeValue("pFCP"		,retValTax(cTax, cAliq, oDetProd, "pFCP","tributo")) 
	oSeqXML:setAttributeValue("vFCP"		,retValTax(cTax, cAliq, oDetProd, "vFCP","tributo")) 
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_70:addElementNode(oSeqXML)	
	
return    

/**
* Instancia o objeto que representa os atributos da tag "icms_70"
*/ 
static function DoIcmsst70()
	
	local lFormatZero  := .F.
	local cTax		   := "ICMSST"
	local cAliq		   := "70" 
	
	oIcms_st70 := MsafNFeTag():newMsafNFeTag(" ")

	oIcms_st70:setAttributeValue("modBCST"	,retValTax(cTax, cAliq, oDetProd, "modBCST","tributo"))
	oIcms_st70:setAttributeValue("pMVAST"		,retValTax(cTax, cAliq, oDetProd, "pMVAST","tributo"))
	oIcms_st70:setAttributeValue("pRedBCST"	,retValTax(cTax, cAliq, oDetProd, "pRedBCST","tributo"))
	oIcms_st70:setAttributeValue("vBCST"		,retValTax(cTax, cAliq, oDetProd, "vBCST","tributo"))
	oIcms_st70:setAttributeValue("pICMSST"	,retValTax(cTax, cAliq, oDetProd, "pICMSST","tributo"))
	oIcms_st70:setAttributeValue("vICMSST"	,retValTax(cTax, cAliq, oDetProd, "vICMSST","tributo"))

	oIcms_70:addElementNode(oIcms_st70)

return
 
/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSSTI70()   
	local lFormatZero := .F.
	local cTax		  := "ICMSST"
	local cAliq		  := "70"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML_FCPST")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST"	,retValTax(cTax, cAliq, oDetProd, "vBCFCPST","tributo")) 
	oSeqXML:setAttributeValue("pFCPST"		,retValTax(cTax, cAliq, oDetProd, "pFCPST","tributo")) 
	oSeqXML:setAttributeValue("vFCPST"		,retValTax(cTax, cAliq, oDetProd, "vFCPST","tributo")) 	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_st70:addElementNode(oSeqXML)	
	
return    

/**
* Instancia o objeto que representa a tag "x_icms70_deson"
**/ 
static function DoIcms70Deson()
	
	local cTax	:= "ICMS"
	local cAliq	:= "70" 
	
	oIcms70_deson := MsafNFeTag():newMsafNFeTag("x_icms70_deson")

	oIcms70_deson:setAttributeValue("vICMSDeson",retValTax(cTax, cAliq, oDetProd, "vICMSDeson","tributo"))
	oIcms70_deson:setAttributeValue("motDesICMS",retValTax(cTax, cAliq, oDetProd, "motDesICMS","tributo"))
	oIcms70_deson:setAttributeValue("indDeduzDeson",retValTax(cTax, cAliq, oDetProd, "indDeduzDeson","tributo"))
	
	oIcms_70:addElementNode(oIcms70_deson)

return

/**
* Instancia o objeto que representa a tag "x_icmsst70_deson"
*/ 
static function DoXIcmsSt70Des()

	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "70" 
	
	oXIcmsSt70Des := MsafNFeTag():newMsafNFeTag("x_icmsst70_deson")
	
	oXIcmsSt70Des:setAttributeValue("vICMSSTDeson"	,retValTax(cTax, cAliq, oDetProd, "vICMSSTDeson", "tributo"))
	oXIcmsSt70Des:setAttributeValue("motDesICMSST"	,retValTax(cTax, cAliq, oDetProd, "motDesICMSST", "tributo", lFormatZero))
	
	oIcms_70:addElementNode(oXIcmsSt70Des)	
	
return

/**
* Instancia o objeto que representa a tag "icms_90"
**/ 
static function DoIcms90()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMS"
	local cAliq			:= "90" 
	
	oIcms_90 := MsafNFeTag():newMsafNFeTag("icms_90")

	oIcms_90:setAttributeValue("orig"	,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_90:setAttributeValue("CST"	,retValTax(cTax, cAliq, oDetProd, "CST","tributo", lFormatZero))
	
	oICMS:addElementNode(oIcms_90)

return

/**
* Instancia o objeto que representa a tag "x_icms90_icms"
**/ 
static function DoIcms90Icms()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMS"
	local cAliq			:= "90" 
		
	oIcms90_icms := MsafNFeTag():newMsafNFeTag("x_icms90_icms")

	oIcms90_icms:setAttributeValue("modBC"	,retValTax(cTax, cAliq, oDetProd, "modBC","tributo", lFormatZero))
	oIcms90_icms:setAttributeValue("vBC"	,retValTax(cTax, cAliq, oDetProd, "vBC","tributo"))
	oIcms90_icms:setAttributeValue("pRedBC",retValTax(cTax, cAliq, oDetProd, "pRedBC","tributo")) 
	oIcms90_icms:setAttributeValue("pICMS"	,retValTax(cTax, cAliq, oDetProd, "aliquota","tributo")) 
	oIcms90_icms:setAttributeValue("vICMS"	,retValTax(cTax, cAliq, oDetProd, "valor","tributo"))
	
	oIcms_90:addElementNode(oIcms90_icms)

return    

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSICM90()   
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "90"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCP"	,retValTax(cTax, cAliq, oDetProd, "vBCFCP","tributo")) 
	oSeqXML:setAttributeValue("pFCP"	,retValTax(cTax, cAliq, oDetProd, "pFCP","tributo")) 
	oSeqXML:setAttributeValue("vFCP"	,retValTax(cTax, cAliq, oDetProd, "vFCP","tributo")) 	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms90_icms:addElementNode(oSeqXML)	
	
return   

/**
* Instancia o objeto que representa a tag "x_icms90_icmsst"
**/ 
static function DoIcms90STIcms()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSST"
	local cAliq			:= "90" 
	
	oIcms90_icmsst := MsafNFeTag():newMsafNFeTag("x_icms90_icmsst")

	oIcms90_icmsst:setAttributeValue("modBCST"	,retValTax(cTax, cAliq, oDetProd, "modBC","tributo", lFormatZero))
	oIcms90_icmsst:setAttributeValue("pMVAST"		,retValTax(cTax, cAliq, oDetProd, "pMVAST","cpl"))
	oIcms90_icmsst:setAttributeValue("pRedBCST"	,retValTax(cTax, cAliq, oDetProd, "pRedBC","tributo"))
	oIcms90_icmsst:setAttributeValue("vBCST"		,retValTax(cTax, cAliq, oDetProd, "vBC","tributo"))
	oIcms90_icmsst:setAttributeValue("pICMSST"	,retValTax(cTax, cAliq, oDetProd, "aliquota","tributo"))
	oIcms90_icmsst:setAttributeValue("vICMSST"	,retValTax(cTax, cAliq, oDetProd, "valor","tributo"))

	oIcms_90:addElementNode(oIcms90_icmsst)

return
     
/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSSTI90()   
	local lFormatZero := .F.
	local cTax		  := "ICMSST"
	local cAliq		  := "90"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST"	,retValTax(cTax, cAliq, oDetProd, "vBCFCPST","tributo")) 
	oSeqXML:setAttributeValue("pFCPST"	,retValTax(cTax, cAliq, oDetProd, "pFCPST","tributo")) 
	oSeqXML:setAttributeValue("vFCPST"	,retValTax(cTax, cAliq, oDetProd, "vFCPST","tributo")) 	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms90_icmsst:addElementNode(oSeqXML)	
	
return  

/**
* Instancia o objeto que representa a tag "x_icms90_deson"
**/ 
static function DoIcms90Deson()
	
	local cTax	:= "ICMS"
	local cAliq	:= "90" 
	
	oIcms90_deson := MsafNFeTag():newMsafNFeTag("x_icms90_deson")

	oIcms90_deson:setAttributeValue("vICMSDeson",retValTax(cTax, cAliq, oDetProd, "vICMSDeson","tributo"))
	oIcms90_deson:setAttributeValue("motDesICMS",retValTax(cTax, cAliq, oDetProd, "motDesICMS","tributo"))
	oIcms90_deson:setAttributeValue("indDeduzDeson",retValTax(cTax, cAliq, oDetProd, "indDeduzDeson","tributo"))
	
	
	oIcms_90:addElementNode(oIcms90_deson)

return

/**
* Instancia o objeto que representa a tag "x_icmsst90_deson"
*/ 
static function DoXIcmsSt90Des()

	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "90" 
	
	oXIcmsSt90Des := MsafNFeTag():newMsafNFeTag("x_icmsst90_deson")
	
	oXIcmsSt90Des:setAttributeValue("vICMSSTDeson"	,retValTax(cTax, cAliq, oDetProd, "vICMSSTDeson", "tributo"))
	oXIcmsSt90Des:setAttributeValue("motDesICMSST"	,retValTax(cTax, cAliq, oDetProd, "motDesICMSST", "tributo", lFormatZero))
	
	oIcms_90:addElementNode(oXIcmsSt90Des)	
	
return

/**
* Instancia o objeto que representa a tag "icms_part"
**/ 
static function DoIcmsPart()
	
	oIcms_Part := MsafNFeTag():newMsafNFeTag("icms_part")

	oIcms_Part:setAttributeValue("orig",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("CST",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf	
	oIcms_Part:setAttributeValue("modBC",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("vBC",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("pRedBC",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("pICMS",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("vICMS",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("modBCST",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("pMVAST",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("pRedBCST",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("vBCST",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("pICMSST",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_Part:setAttributeValue("vICMSST",)//TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	
	oICMS:addElementNode(oIcms_Part)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML"
*/ 
static function DoSIcmsPart()   
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	oSeqXML:setAttributeValue("vBCFCPST",EMPTY_VALUE) 
	oSeqXML:setAttributeValue("pFCPST"	,EMPTY_VALUE) 
	oSeqXML:setAttributeValue("vFCPST"	,EMPTY_VALUE) 	
	
	oIcms_Part:addElementNode(oSeqXML)	
	
return  

/**
* Instancia o objeto que representa os atributos da tag "icms_part"
**/ 
static function DoIcmsParAttrib()
	
	oIcmsParAttrib := MsafNFeTag():newMsafNFeTag("")

	oIcmsParAttrib:setAttributeValue("pBCOp",EMPTY_VALUE)
	oIcmsParAttrib:setAttributeValue("UFST"	,EMPTY_VALUE)
	
	oIcms_Part:addElementNode(oIcmsParAttrib)

return

/**
* Instancia o objeto que representa a tag "icms_st"
**/ 
static function DoIcmsST()
	
	oIcms_st := MsafNFeTag():newMsafNFeTag("icms_st")

	oIcms_st:setAttributeValue("orig",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_st:setAttributeValue("CST",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_st:setAttributeValue("vBCSTRet",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_st:setAttributeValue("pST",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oIcms_st:setAttributeValue("vICMSSubstituto",)
	oIcms_st:setAttributeValue("vICMSSTRet",)
	
	oICMS:addElementNode(oIcms_st)
return

/**
* Instancia o objeto que representa a sequencia da tag "icms_st"
**/ 
static function DoSeqIcmsSt()
	oSeq_IcmsSt := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	oSeq_IcmsSt:setAttributeValue("vBCFCPSTRet",) 
	oSeq_IcmsSt:setAttributeValue("pFCPSTRet",) 
	oSeq_IcmsSt:setAttributeValue("vFCPSTRet",) 
	
	oIcms_st:addElementNode(oSeq_IcmsSt)
	
Return

/**
* Instancia o objeto que representa a tag "icms_st"
**/ 
static function DoXIcmsST()
	oxIcms_st := MsafNFeTag():newMsafNFeTag("")
	
	oxIcms_st:setAttributeValue("vBCSTDest",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	oxIcms_st:setAttributeValue("vICMSSTDest",) //TODO DIEGO - Diogo irá verificar com DHL / Mastersaf
	
	oIcms_st:addElementNode(oxIcms_st)

return

/**
* Instancia o objeto que representa a tag "icms_sn101"
**/ 
static function DoSNIcms101()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSSN"
	local cAliq			:= "101" 
	
	oIcms_sn101 := MsafNFeTag():newMsafNFeTag("icms_sn101")

	oIcms_sn101:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_sn101:setAttributeValue("CSOSN"		,retValTax(cTax, cAliq, oDetProd, "CSOSN","tributo", lFormatZero))
	oIcms_sn101:setAttributeValue("pCredSN"		,retValTax(cTax, cAliq, oDetProd, "pCredSN","tributo"))
	oIcms_sn101:setAttributeValue("vCredICMSSN"	,retValTax(cTax, cAliq, oDetProd, "vCredICMSSN","tributo"))
	
	oICMS:addElementNode(oIcms_sn101)

return

/**
* Instancia o objeto que representa a tag "icms_sn102"
**/ 
static function DoIcmssn102()
	
	local lFormatZero := .F.
	local cTax		  := "ICMSSN"
	local cAliq		  := "102,103,300,400" 
	
	oIcms_sn102 := MsafNFeTag():newMsafNFeTag("icms_sn102")

	oIcms_sn102:setAttributeValue("orig"	,retValTax(cTax, cAliq, oDetProd, "orig", "cpl", lFormatZero))
	oIcms_sn102:setAttributeValue("CSOSN"	,retValTax(cTax, cAliq, oDetProd, "CSOSN","tributo"))
	
	oICMS:addElementNode(oIcms_sn102)

return

/**
* Instancia o objeto que representa a tag "icms_sn201"
**/ 
static function DoSNIcms201()
	
	local lFormatZero := .F.
	local cTax		  := "ICMSSN"
	local cAliq		  := "201" 
	
	oIcms_sn201 := MsafNFeTag():newMsafNFeTag("icms_sn201")

	oIcms_sn201:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig","cpl", lFormatZero))
	oIcms_sn201:setAttributeValue("CSOSN"		,retValTax(cTax, cAliq, oDetProd, "CSOSN","tributo", lFormatZero))
	oIcms_sn201:setAttributeValue("modBCST"	,retValTax(cTax, cAliq, oDetProd, "modBCST","tributo", lFormatZero))
	oIcms_sn201:setAttributeValue("pMVAST"		,retValTax(cTax, cAliq, oDetProd, "pMVAST","tributo"))
	oIcms_sn201:setAttributeValue("pRedBCST"	,retValTax(cTax, cAliq, oDetProd, "pRedBCST","tributo"))
	oIcms_sn201:setAttributeValue("vBCST"		,retValTax(cTax, cAliq, oDetProd, "vBCST","tributo"))
	oIcms_sn201:setAttributeValue("pICMSST"	,retValTax(cTax, cAliq, oDetProd, "aliquota","tributo"))
	oIcms_sn201:setAttributeValue("vICMSST"	,retValTax(cTax, cAliq, oDetProd, "valor","tributo"))	

	oICMS:addElementNode(oIcms_sn201)

return  

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSST201()   
	local lFormatZero := .F.
	local cTax		  := "ICMSSN"
	local cAliq		  := "201" 
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST",retValTax(cTax,cAliq, oDetProd, "vBCFCPST","tributo"))
	oSeqXML:setAttributeValue("pFCPST"	,retValTax(cTax,cAliq, oDetProd, "pFCPST","tributo"))
	oSeqXML:setAttributeValue("vFCPST"	,retValTax(cTax,cAliq, oDetProd, "vFCPST","tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_sn201:addElementNode(oSeqXML)	
	
return  

/**
* Instancia o objeto que representa os atributos da tag tag "icms_sn201"
*/
static function DoS2NIcms201()
	local lFormatZero := .F.
	local cTax		  := "ICMSSN"
	local cAliq		  := "201" 
	
	oIcms_psn201 := MsafNFeTag():newMsafNFeTag(" ") 
	                                                                        
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oIcms_psn201:setAttributeValue("pCredSN"	,retValTax(cTax, cAliq, oDetProd, "pCredSN","tributo"))
	oIcms_psn201:setAttributeValue("vCredICMSSN",retValTax(cTax,cAliq, oDetProd, "vCredICMSSN","tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_sn201:addElementNode(oIcms_psn201)

return

/**
* Instancia o objeto que representa a tag "icms_sn202"
**/ 
static function DoIcmssn202()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSSN"
	local cAliq			:= "202,203" 
	
	oIcms_sn202 := MsafNFeTag():newMsafNFeTag("icms_sn202")

	oIcms_sn202:setAttributeValue("orig"		,retValTax(cTax,cAliq, oDetProd, "orig","cpl", lFormatZero))
	oIcms_sn202:setAttributeValue("CSOSN"		,retValTax(cTax,cAliq, oDetProd, "CSOSN","tributo", lFormatZero))
	oIcms_sn202:setAttributeValue("modBCST"		,retValTax(cTax,cAliq, oDetProd, "modBCST","tributo", lFormatZero))
	oIcms_sn202:setAttributeValue("pMVAST"		,retValTax(cTax,cAliq, oDetProd, "pMVAST","tributo"))
	oIcms_sn202:setAttributeValue("pRedBCST"	,retValTax(cTax,cAliq, oDetProd, "pRedBCST","tributo"))
	oIcms_sn202:setAttributeValue("vBCST"		,retValTax(cTax,cAliq, oDetProd, "vBCST","tributo"))
	oIcms_sn202:setAttributeValue("pICMSST"		,retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	oIcms_sn202:setAttributeValue("vICMSST"		,retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oICMS:addElementNode(oIcms_sn202)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSST202()   
	local lFormatZero := .F.
	local cTax		  := "ICMSSN"
	local cAliq		  := "202,203"  
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST",retValTax(cTax,cAliq, oDetProd, "vBCFCPST","tributo"))
	oSeqXML:setAttributeValue("pFCPST"	,retValTax(cTax,cAliq, oDetProd, "pFCPST","tributo"))
	oSeqXML:setAttributeValue("vFCPST"	,retValTax(cTax,cAliq, oDetProd, "vFCPST","tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_sn202:addElementNode(oSeqXML)	
	
return  

/**
* Instancia o objeto que representa a tag "icms_sn500"
**/ 
static function DoIcmssn500()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSSN"
	local cAliq			:= "500" 
	
	oIcms_sn500 := MsafNFeTag():newMsafNFeTag("icms_sn500")

	oIcms_sn500:setAttributeValue("orig"	,retValTax(cTax,cAliq, oDetProd, "orig","cpl", lFormatZero))	
	oIcms_sn500:setAttributeValue("CSOSN"	,retValTax(cTax,cAliq, oDetProd, "CSOSN","tributo", lFormatZero))
	
	oICMS:addElementNode(oIcms_sn500)

return

/**
* Instancia o objeto que representa a tag "x_sn500_retido"
**/ 
static function DoSn500Retido()
	
	local lFormatZero 	:= .F.
	local cTax	:= "ICMSSN"
	local cAliq	:= "500" 
	
	oSn500_retido := MsafNFeTag():newMsafNFeTag("x_sn500_retido")

	oSn500_retido:setAttributeValue("vBCSTRet"			,retValTax(cTax,cAliq, oDetProd, "vBCSTRet","tributo"))
	oSn500_retido:setAttributeValue("pST"				,retValTax(cTax,cAliq, oDetProd, "pST","cpl", lFormatZero))
	oSn500_retido:setAttributeValue("vICMSSubstituto"	,retValTax(cTax,cAliq, oDetProd, "vICMSSubstituto","tributo"))
	oSn500_retido:setAttributeValue("vICMSSTRet"		,retValTax(cTax,cAliq, oDetProd, "vICMSSTRet","tributo"))

	oIcms_sn500:addElementNode(oSn500_retido)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSST500R()   
	local lFormatZero := .F.
	local cTax	:= "ICMSSN"
	local cAliq	:= "500" 	
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPSTRet"	,retValTax(cTax,cAliq, oDetProd, "vBCFCPSTRet","tributo", lFormatZero))
	oSeqXML:setAttributeValue("pFCPSTRet"	,retValTax(cTax,cAliq, oDetProd, "pFCPSTRet","tributo", lFormatZero))
	oSeqXML:setAttributeValue("vFCPSTRet"	,retValTax(cTax,cAliq, oDetProd, "vFCPSTRet","tributo", lFormatZero))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_sn500:addElementNode(oSeqXML)	
	
return  

/**
* Instancia o objeto que representa a tag "icms_sn900"
**/ 
static function DoIcmssn900()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSSN"
	local cAliq			:= "900" 
	
	oIcms_sn900 := MsafNFeTag():newMsafNFeTag("icms_sn900")

	oIcms_sn900:setAttributeValue("orig"	,retValTax(cTax,cAliq, oDetProd, "orig","cpl", lFormatZero))
	oIcms_sn900:setAttributeValue("CSOSN"	,retValTax(cTax,cAliq, oDetProd, "CSOSN", "tributo", lFormatZero))
	
	oICMS:addElementNode(oIcms_sn900)

return

/**
* Instancia o objeto que representa a tag "x_sn900_icms"
**/ 
static function DoSn900Icms()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSSN"
	local cAliq			:= "900" 	
	
	oSn900_icms := MsafNFeTag():newMsafNFeTag("x_sn900_icms")

	oSn900_icms:setAttributeValue("modBC"	,retValTax(cTax,cAliq, oDetProd, "modBC","tributo", lFormatZero))
	oSn900_icms:setAttributeValue("vBC"	,retValTax(cTax,cAliq, oDetProd, "vBC","tributo"))
	oSn900_icms:setAttributeValue("pRedBC"	,retValTax(cTax,cAliq, oDetProd, "pRedBC","tributo"))
	oSn900_icms:setAttributeValue("pICMS"	,retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	oSn900_icms:setAttributeValue("vICMS"	,retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oIcms_sn900:addElementNode(oSn900_icms)

return

/**
* Instancia o objeto que representa a tag "x_sn900_icmsst"
**/ 
static function DoSTSn900Icms()
	
	local lFormatZero 	:= .F.
	local cTax			:= "ICMSSN"
	local cAliq			:= "900" 
	
	oSn900_icmsst 	:= MsafNFeTag():newMsafNFeTag("x_sn900_icmsst")

	oSn900_icmsst:setAttributeValue("modBCST"	,retValTax(cTax,cAliq, oDetProd, "modBCST","tributo", lFormatZero))
	oSn900_icmsst:setAttributeValue("pMVAST"	,retValTax(cTax,cAliq, oDetProd, "pMVAST","tributo"))
	oSn900_icmsst:setAttributeValue("pRedBCST"	,retValTax(cTax,cAliq, oDetProd, "pRedBCST","tributo"))
	oSn900_icmsst:setAttributeValue("vBCST"		,retValTax(cTax,cAliq, oDetProd, "vBCST","tributo"))
	oSn900_icmsst:setAttributeValue("pICMSST"	,retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	oSn900_icmsst:setAttributeValue("vICMSST"	,retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oIcms_sn900:addElementNode(oSn900_icmsst)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML - Sequencia"
*/ 
static function DoSSn900()   
	local lFormatZero := .F.
	local cTax	:= "ICMSSN"
	local cAliq	:= "900" 	
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	oSeqXML:setAttributeValue("vBCFCPST"	,retValTax(cTax,cAliq, oDetProd, "vBCFCPST","tributo"))
	oSeqXML:setAttributeValue("pFCPST"	,retValTax(cTax,cAliq, oDetProd, "pFCPST","tributo"))
	oSeqXML:setAttributeValue("vFCPST"	,retValTax(cTax,cAliq, oDetProd, "vFCPST","tributo"))
	//sequenciass - Alterado por Denis Dias | 15/06/2018 - FECP tags NFe 4.0
	
	oIcms_sn900:addElementNode(oSeqXML)	
	
return  

/**
* Instancia o objeto que representa a tag "x_sn900_credito"
**/ 
static function DoSn900Credito()

	local cTax	:= "ICMSSN"
	local cAliq	:= "900" 	

	oSn900_credito := MsafNFeTag():newMsafNFeTag("x_sn900_credito")

	oSn900_credito:setAttributeValue("pCredSN"		,retValTax(cTax,cAliq, oDetProd, "pCredSN","tributo"))
	oSn900_credito:setAttributeValue("vCredICMSSN"	,retValTax(cTax,cAliq, oDetProd, "vCredICMSSN","tributo"))
	
	oIcms_sn900:addElementNode(oSn900_credito)

return

/**
* Instancia o objeto que representa a tag "ICMS_UF_Dest;"
**/ 
static function DoIcmsUfDest()

	local cTax	:= "ICMSUFDest"
	local cAliq	:= "" //A COMPLETAR	
	
	oIcmsUf := MsafNFeTag():newMsafNFeTag("ICMS_UF_Dest")

	oIcmsUf:setAttributeValue("vBCUFDest"		, retValTax(cTax,cAliq, oDetProd, "VBC","tributo")) 
	oIcmsUf:setAttributeValue("vBCFCPUFDest"	, retValTax(cTax,cAliq, oDetProd, "vBCFCPUFDest","tributo")) //Adicionado por Denis Dias | 10/06/2018
	oIcmsUf:setAttributeValue("pFCPUFDest"		, retValTax(cTax,cAliq, oDetProd, "pFCPUF","tributo"))
	oIcmsUf:setAttributeValue("pICMSUFDest"		, retValTax(cTax,cAliq, oDetProd, "Aliquota","tributo"))
	oIcmsUf:setAttributeValue("pICMSInter"		, retValTax(cTax,cAliq, oDetProd, "AliquotaInter","tributo"))
	oIcmsUf:setAttributeValue("pICMSInterPart"	, retValTax(cTax,cAliq, oDetProd, "pICMSInter","tributo"))
	oIcmsUf:setAttributeValue("vFCPUFDest"		, retValTax(cTax,cAliq, oDetProd, "ValorFCP","tributo"))
	oIcmsUf:setAttributeValue("vICMSUFDest"		, retValTax(cTax,cAliq, oDetProd, "ValorICMSDes","tributo"))
	oIcmsUf:setAttributeValue("vICMSUFRemet"	, retValTax(cTax,cAliq, oDetProd, "ValorICMSRem","tributo"))
	
	oImpostos:addElementNode(oIcmsUf)

return

/**
* Instancia o objeto que representa a tag "IPI"
**/ 
/*static function DoIPI()

	local cTax	:= "IPI"
	local cAliq	:= "" 	
	local cEnq	:= retValTax(cTax,cAliq, oDetProd, "cenq", "cpl")
	
	if empty(cEnq)
		cEnq := retValTax(cTax,cAliq, oDetProd, "cpl:_cEnq","tributo")
	endif 
	
	oIPI := MsafNFeTag():newMsafNFeTag("IPI")

	oIPI:setAttributeValue("CNPJProd"	, retValTax(cTax,cAliq, oDetProd, "clEnq","tributo"))
	oIPI:setAttributeValue("cSelo"		, retValTax(cTax,cAliq, oDetProd, "cSelo","tributo"))
	oIPI:setAttributeValue("qSelo"		, retValTax(cTax,cAliq, oDetProd, "qSelo","tributo"))
	oIPI:setAttributeValue("cEnq"		, retValTax(cTax,cAliq, oDetProd, "cEnq","cpl"))
	
	oImpostos:addElementNode(oIPI)

return*/

static function DoIPI()

	local cTax	:= "IPI"
	local cAliq	:= "" 	
	local cEnq	:= retValTax(cTax,cAliq, oDetProd, "cenq" , "cpl")
	local clEnq	:= retValTax(cTax,cAliq, oDetProd, "clEnq", "cpl")
	local cSelo	:= retValTax(cTax,cAliq, oDetProd, "cSelo", "cpl")
	local qSelo	:= retValTax(cTax,cAliq, oDetProd, "qSelo", "cpl")
	
	if empty(cEnq)
		cEnq := retValTax(cTax,cAliq, oDetProd, "cpl:_cEnq","tributo")
	endif 
	
	if empty(clEnq)
		clEnq := retValTax(cTax,cAliq, oDetProd, "cpl:_clEnq","tributo")
	endif         
	
	if empty(cSelo)
		cSelo := retValTax(cTax,cAliq, oDetProd, "cpl:_cSelo","tributo")
	endif 
	
	if empty(qSelo)
		qSelo := retValTax(cTax,cAliq, oDetProd, "cpl:_qSelo","tributo")
	endif 
	
	oIPI := MsafNFeTag():newMsafNFeTag("IPI")

	If (FwUnitBusiness() == DHL_BUSINESSUNIT_AG2)		
		oIPI:setAttributeValue("CNPJProd"	, iif(empty(clEnq), "", clEnq))
		oIPI:setAttributeValue("cSelo"		, iif(empty(cSelo), "", cSelo))
		oIPI:setAttributeValue("qSelo"		, iif(empty(qSelo), "", qSelo))
		oIPI:setAttributeValue("cEnq"		, iif(empty(cEnq), "", cEnq)) 
	Else
		oIPI:setAttributeValue("CNPJProd"	, iif(empty(clEnq), "", clEnq))
		oIPI:setAttributeValue("cSelo"		, iif(empty(cSelo), "", cSelo))
		oIPI:setAttributeValue("qSelo"		, iif(empty(qSelo), "", qSelo))
		oIPI:setAttributeValue("cEnq"		, iif(empty(cEnq), "", cEnq)) 
	EndIf
	
	oImpostos:addElementNode(oIPI)

return

/**
* Instancia o objeto que representa a tag "ipi_trib"
**/ 
static function DoIpiTrib()
	
	local lFormatZero := .F.
	local cTax	:= "IPI"
	local cAliq	:= "00,49,50,99" 	
	
	oIpi_trib := MsafNFeTag():newMsafNFeTag("ipi_trib")

	oIpi_trib:setAttributeValue("CST",retValTax(cTax,cAliq, oDetProd, "CST", "tributo", lFormatZero))
	
	oIPI:addElementNode(oIpi_trib)

return

/**
* Instancia o objeto que representa a tag "x_ipi_aliq"
**/ 
static function DoIpiAliq()
	
	local cTax	:= "IPI"
	local cAliq	:= "00,49,50,99" 
	
	oIpi_aliq := MsafNFeTag():newMsafNFeTag("x_ipi_aliq")

	oIpi_aliq:setAttributeValue("vBC"	, retValTax(cTax, cAliq, oDetProd, "vBC", "tributo"))
	oIpi_aliq:setAttributeValue("pIPI"	, retValTax(cTax, cAliq, oDetProd, "aliquota", "tributo"))
	
	oIpi_trib:addElementNode(oIpi_aliq)

return

/**
* Instancia o objeto que representa a tag "x_ipi_unid"
**/ 
static function DoIpiUnid()
	
	local cTax			:= "IPI"
	local cAliq			:= "00,49,50,99" 
	local lFomatzero	:= .t.
	local cQUnid		:= ""
	local cVUnid		:= ""		
	
	if (FWUnitBusiness() == DHL_BUSINESSUNIT_SPL) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_REV) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_REP) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_AG2) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_AGL .and. isRepair())
		lFomatzero := .f.
		// Alteração realizada por Cassiano Ribeiro no dia 05/01/16 - conforme SVN
		cQUnid := iif(retValTax(cTax,cAliq, oDetProd, "aliquota", "tributo", lFomatzero) == '0' .AND. retValTax(cTax,cAliq, oDetProd, "vlTrib", "tributo", lFomatzero) == '0', '', retValTax(cTax,cAliq, oDetProd, "qTrib", "tributo", lFomatzero)) 
		cVUnid := iif(retValTax(cTax,cAliq, oDetProd, "vlTrib", "tributo", lFomatzero)  == '0', '', retValTax(cTax,cAliq, oDetProd, "vlTrib", "tributo", lFomatzero))
	else
		cQUnid := retValTax(cTax,cAliq, oDetProd, "qTrib", "tributo", lFomatzero)
		cVUnid := retValTax(cTax,cAliq, oDetProd, "vlTrib", "tributo", lFomatzero)
	endif
	
	oIpi_unid := MsafNFeTag():newMsafNFeTag("x_ipi_unid")

	oIpi_unid:setAttributeValue("qUnid", cQUnid)
	oIpi_unid:setAttributeValue("vUnid", cVUnid)
	
	oIpi_trib:addElementNode(oIpi_unid)
	oIpi_trib:setAttributeValue("vIPI"	, retValTax(cTax,cAliq, oDetProd, "valor","tributo"))

return

/**
* Instancia o objeto que representa a tag "ipi_nt"
**/ 
static function DoIpiNT()
	
	local lFormatZero := .F.
	local cTax	:= "IPI"
	local cAliq	:= "01,02,03,04,05,51,52,53,54,55" 
	
	oIpi_nt := MsafNFeTag():newMsafNFeTag("ipi_nt")

	oIpi_nt:setAttributeValue("CST",retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	
	oIPI:addElementNode(oIpi_nt)

return

/**
* Instancia o objeto que representa a tag "II"
**/ 
static function DoII()

	local cTax	:= "II"
	local cAliq	:= "" 
		
	oII := MsafNFeTag():newMsafNFeTag("II")

	oII:setAttributeValue("vBC"			,retValTax(cTax,cAliq, oDetProd, "vBC","tributo"))
	oII:setAttributeValue("vDespAdu"	,retValTax(cTax,cAliq, oDetProd, "vDespAdu","cpl"))
	oII:setAttributeValue("vII"			,retValTax(cTax,cAliq, oDetProd, "Valor","tributo"))
	oII:setAttributeValue("vIOF"		,retValTax(cTax,cAliq, oDetProd, "vIOF","cpl"))
	
	oImpostos:addElementNode(oII)

return

/**
* Instancia o objeto que representa a tag "PIS"
**/ 
static function DoPIS()
	
	oPIS := MsafNFeTag():newMsafNFeTag("PIS")

	oImpostos:addElementNode(oPIS)
	
return

/**
* Instancia o objeto que representa a tag "pis_aliq"
**/ 
static function DoPisAliq()
	
	local lFormatZero := .F.
	local cTax	:= "PIS"
	local cAliq	:= "01,02" 
	
	oPis_aliq := MsafNFeTag():newMsafNFeTag("pis_aliq")

	oPis_aliq:setAttributeValue("CST",retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	oPis_aliq:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo", lFormatZero))
	oPis_aliq:setAttributeValue("pPIS",retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")) 
	oPis_aliq:setAttributeValue("vPIS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oPIS:addElementNode(oPis_aliq)

return

/**
* Instancia o objeto que representa a tag "pis_qtde"
**/ 
static function DoPisQtde()
	
	local lFormatZero := .F.
	local cTax		  := "PIS"
	local cAliq		  := "03" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	oPis_qtde := MsafNFeTag():newMsafNFeTag("pis_qtde")

	oPis_qtde:setAttributeValue("CST"		, retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	oPis_qtde:setAttributeValue("qBCProd"	, if(Val(cqBCProd) == 0, "", cqBCProd)) 
	oPis_qtde:setAttributeValue("vAliqProd" , if(Val(cvAliqProd) == 0, "", cvAliqProd)) 
	oPis_qtde:setAttributeValue("vPIS"		, retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oPIS:addElementNode(oPis_qtde)

return

/**
* Instancia o objeto que representa a tag "pis_nt"
**/ 
static function DoPisNT()
	
	local lFormatZero := .F.
	local cTax	:= "PIS"
	local cAliq	:= "04,06,07,08,09" 
	
	oPis_nt := MsafNFeTag():newMsafNFeTag("pis_nt")

	oPis_nt:setAttributeValue("CST", retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	
	oPIS:addElementNode(oPis_nt)

return

/**
* Instancia o objeto que representa a tag "pis_outr"
**/ 
static function DoPisOutr()
	
	local lFormatZero := .F.
	local cTax	:= "PIS"
	local cAliq	:= "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,73,74,75,98" 
	
	oPis_outr := MsafNFeTag():newMsafNFeTag("pis_outr")

	oPis_outr:setAttributeValue("CST", retValTax(cTax,cAliq, oDetProd, "CST", "tributo", lFormatZero)) 
	
	oPIS:addElementNode(oPis_outr)

return

/**
* Instancia o objeto que representa a tag "x_pis_percent"
**/ 
static function DoPisPercent()
	
	local cTax	:= "PIS"
	local cAliq	:= "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,73,74,75,98"
	
	oPis_percent := MsafNFeTag():newMsafNFeTag("x_pis_percent")

	oPis_percent:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo"))
	oPis_percent:setAttributeValue("pPIS",retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	
	oPis_outr:addElementNode(oPis_percent)

return

/**
* Instancia o objeto que representa a tag "x_pis_valor"
**/ 
static function DoPisValor()
	
	local lFormatZero := .F.
	local cTax		  := "PIS"
	local cAliq		  := "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,73,74,75,98" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib", "tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota", "tributo")
	
	if (FWUnitBusiness() == DHL_BUSINESSUNIT_REV) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_PKG) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_MUL)
		if ((cTypeInv == DHL_NFE_INVOICE_INFLOW) .and. (SF1->F1_FORMUL == 'S'))
			cqBCProd 	:= '0'
			cvAliqProd	:= '0'
		endif
	endif
	
	oPis_valor := MsafNFeTag():newMsafNFeTag("x_pis_valor")

	oPis_valor:setAttributeValue("qBCProd", if(Val(cqBCProd) == 0, "", cqBCProd)) 
	oPis_valor:setAttributeValue("vAliqProd", if(Val(cvAliqProd) == 0, "", cvAliqProd))
	
	oPis_outr:addElementNode(oPis_valor)

return  


static function DoSeqPisVl() 
	local lFormatZero := .F.
	local cTax		  := "PIS"
	local cAliq		  := "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,73,74,75,98" 
	
	oSeqXML := MsafNFeTag():newMsafNFeTag(" ")
	
	oSeqXML:setAttributeValue("vPIS", retValTax(cTax,cAliq, oDetProd, "valor", "tributo"))   //Alterado por Denis Dias 15/06/2018
	
	oPis_outr:addElementNode(oSeqXML)
return

/**
* Instancia o objeto que representa a tag "PISST"
**/ 
static function DoPISST()
	
	oPISST := MsafNFeTag():newMsafNFeTag("PISST")
	
	oImpostos:addElementNode(oPISST)

return

/**
* Instancia o objeto que representa a tag "x_pisst_percent"
**/ 
static function DoPisstPercent()
	
	local cTax	:= "PISST"
	local cAliq	:= "" 
	
	oPisst_percent := MsafNFeTag():newMsafNFeTag("x_pisst_percent")

	oPisst_percent:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo")) 
	oPisst_percent:setAttributeValue("pPIS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oPISST:addElementNode(oPisst_percent)

return

/**
* Instancia o objeto que representa a tag "x_pisst_valor"
**/ 
static function DoPisstValor()
	
	local lFormatZero := .F.
	local cTax		  := "PISST"
	local cAliq		  := "" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	oPisst_valor := MsafNFeTag():newMsafNFeTag("x_pisst_valor")

	oPisst_valor:setAttributeValue("qBCProd", if(Val(cqBCProd) == 0, "", cqBCProd))
	oPisst_valor:setAttributeValue("vAliqProd", if(Val(cvAliqProd) == 0, "", cvAliqProd))	
	
	oPISST:addElementNode(oPisst_valor)
                                                                                         
return
       
/**
* Instancia o objeto que representa a tag "seq_pisst_valor"
**/ 
static function DoSeqPisst()
	local lFormatZero := .F.
	local cTax		  := "PISST"
	local cAliq		  := "" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	oPisst_valorf := MsafNFeTag():newMsafNFeTag(" ")
                                                                                         
	oPisst_valorf:setAttributeValue("vPIS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	oPisst_valorf:setAttributeValue("indSomaPISST",EMPTY_VALUE) 
	
	oPISST:addElementNode(oPisst_valorf)
	
return                    

/**
* Instancia o objeto que representa a tag "COFINS"
**/ 
static function DoCOFINS()
	
	oCOFINS := MsafNFeTag():newMsafNFeTag("COFINS")

	oImpostos:addElementNode(oCOFINS)
	
return

/**
* Instancia o objeto que representa a tag "cofins_aliq"
**/ 
static function DoCofinsAliq()
	
	local lFormatZero := .F.
	local cTax	:= "COFINS"
	local cAliq	:= "01,02" 
	
	oCofins_aliq := MsafNFeTag():newMsafNFeTag("cofins_aliq")

	oCofins_aliq:setAttributeValue("CST",retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	oCofins_aliq:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo",lFormatZero))
	oCofins_aliq:setAttributeValue("pCOFINS",retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	oCofins_aliq:setAttributeValue("vCOFINS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oCOFINS:addElementNode(oCofins_aliq)

return

/**
* Instancia o objeto que representa a tag "cofins_qtde"
**/ 
static function DoCofinsQtde()
	
	local lFormatZero := .F.
	local cTax	:= "COFINS"
	local cAliq	:= "03" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	oCofins_qtde := MsafNFeTag():newMsafNFeTag("cofins_qtde")

	oCofins_qtde:setAttributeValue("CST",retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	oCofins_qtde:setAttributeValue("qBCProd", if(Val(cqBCProd) == 0, "", cqBCProd)) 
	oCofins_qtde:setAttributeValue("vAliqProd", if(Val(cvAliqProd) == 0, "", cvAliqProd))
	oCofins_qtde:setAttributeValue("vCOFINS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	
	oCOFINS:addElementNode(oCofins_qtde)

return

/**
* Instancia o objeto que representa a tag "cofins_nt"
**/ 
static function DoCofinsNT()
	
	local lFormatZero := .F.
	local cTax	:= "COFINS"
	local cAliq	:= "04,06,07,08,09" 
		
	oCofins_nt := MsafNFeTag():newMsafNFeTag("cofins_nt")

	oCofins_nt:setAttributeValue("CST", retValTax(cTax,cAliq, oDetProd, "CST","tributo", lFormatZero))
	
	oCOFINS:addElementNode(oCofins_nt)

return

/**
* Instancia o objeto que representa a tag "cofins_outr"
**/ 
static function DoCofinsOutr()
	
	local lFormatZero := .F.
	local cTax		  := "COFINS"
	local cAliq		  := "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,72,73,74,75,98" 
		
	oCofins_outr := MsafNFeTag():newMsafNFeTag("cofins_outr")

	oCofins_outr:setAttributeValue("CST",retValTax(cTax,cAliq, oDetProd, "CST", "tributo", lFormatZero))
	
	oCOFINS:addElementNode(oCofins_outr)

return

/**
* Instancia o objeto que representa a tag "x_cofinsoutr_percent"
**/ 
static function DoCofinsPercentOutr()
	
	local cTax	:= "COFINS"
	local cAliq	:= "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,72,73,74,75,98" 
		
	oCofinsoutr_percent := MsafNFeTag():newMsafNFeTag("x_cofinsoutr_percent")

	oCofinsoutr_percent:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo"))
	oCofinsoutr_percent:setAttributeValue("pCOFINS",retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	
	oCofins_outr:addElementNode(oCofinsoutr_percent)

return

/**
* Instancia o objeto que representa a tag "x_cofinsoutr_valor"
**/ 
static function DoCofinsValorOutr()
	
	local lFormatZero := .F.
	local cTax		  := "COFINS"
	local cAliq		  := "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,72,73,74,75,98"
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	if (FWUnitBusiness() == DHL_BUSINESSUNIT_REV) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_PKG) .or. (FWUnitBusiness() == DHL_BUSINESSUNIT_MUL)
		if ((cTypeInv == DHL_NFE_INVOICE_INFLOW) .and. (SF1->F1_FORMUL == 'S'))
			cqBCProd 	:= '0'
			cvAliqProd	:= '0'
		endif
	endif
		
	oCofinsoutr_valor := MsafNFeTag():newMsafNFeTag("x_cofinsoutr_valor")

	oCofinsoutr_valor:setAttributeValue("qBCProd", if(Val(cqBCProd) == 0, "", cqBCProd)) 
	oCofinsoutr_valor:setAttributeValue("vAliqProd", if(Val(cvAliqProd) == 0, "", cvAliqProd))
	
	oCofins_outr:addElementNode(oCofinsoutr_valor)

return


static function DoSeqCofVl()
	local lFormatZero := .F.
	local cTax		  := "COFINS"
	local cAliq		  := "49,50,51,52,53,54,55,56,60,61,62,63,64,65,66,67,71,72,73,74,75,98"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag(" ")
	
	oSeqXML:setAttributeValue("vCOFINS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))   //Alterado por Denis Dias 15/06/2018
	
	oCofins_outr:addElementNode(oSeqXML)
return

/**
* Instancia o objeto que representa a tag "COFINSST"
**/ 
static function DoCOFINSST()
	
	oCOFINSST := MsafNFeTag():newMsafNFeTag("COFINSST")

	oImpostos:addElementNode(oCOFINSST)
	
return

/**
* Instancia o objeto que representa a tag "x_cofinsst_percent"
**/ 
static function DoStCofPercent()

	local cTax	:= "COFINSST"
	local cAliq	:= "" 
		
	oCofinsst_percent := MsafNFeTag():newMsafNFeTag("x_cofinsst_percent")

	oCofinsst_percent:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo"))
	oCofinsst_percent:setAttributeValue("pCOFINS",retValTax(cTax,cAliq, oDetProd, "aliquota","tributo"))
	
	oCOFINSST:addElementNode(oCofinsst_percent)

return

/**
* Instancia o objeto que representa a tag "x_cofinsst_valor"
**/ 
static function DoStCofValor()
	
	local lFormatZero := .F.
	local cTax		  := "COFINSST"
	local cAliq		  := "" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	oCofinsst_valor := MsafNFeTag():newMsafNFeTag("x_cofinsst_valor")

	oCofinsst_valor:setAttributeValue("qBCProd", if(Val(cqBCProd) == 0, "", cqBCProd))
	oCofinsst_valor:setAttributeValue("vAliqProd", if(Val(cvAliqProd) == 0, "", cvAliqProd))	
	
	oCOFINSST:addElementNode(oCofinsst_valor)

return 

/**
* Instancia o objeto que representa a tag "seq_pisst_valor"
**/ 
static function DoSeqCofst()
	local lFormatZero := .F.
	local cTax		  := "COFINSST"
	local cAliq		  := "" 
	local cqBCProd	  := retValTax(cTax,cAliq, oDetProd, "qTrib","tributo")
	local cvAliqProd  := retValTax(cTax,cAliq, oDetProd, "aliquota","tributo")
	
	oCofinsst_valorf := MsafNFeTag():newMsafNFeTag(" ")
                                                                                         
	oCofinsst_valorf:setAttributeValue("vCOFINS",retValTax(cTax,cAliq, oDetProd, "valor","tributo"))
	oCofinsst_valorf:setAttributeValue("indSomaCOFINSST",EMPTY_VALUE)
	
	oCOFINSST:addElementNode(oCofinsst_valorf)
	
return    

/**
* Instancia o objeto que representa a tag "ISSQN"
**/ 
static function DoISSQN()
	
	oISSQN := MsafNFeTag():newMsafNFeTag("ISSQN")

	oISSQN:setAttributeValue("vBC", "")
	oISSQN:setAttributeValue("vAliq", "")
	oISSQN:setAttributeValue("vISSQN", "")
	oISSQN:setAttributeValue("cMunFG", "")
	oISSQN:setAttributeValue("cListServ", "")
	oISSQN:setAttributeValue("vDeducao", "")
	oISSQN:setAttributeValue("vOutro", "")
	oISSQN:setAttributeValue("vDescIncond", "")
	oISSQN:setAttributeValue("vDescCond", "")
	oISSQN:setAttributeValue("vISSRet", "")
	oISSQN:setAttributeValue("indISS", "")
	oISSQN:setAttributeValue("cServico", "")
	oISSQN:setAttributeValue("cMun", "")
	oISSQN:setAttributeValue("cPais", "")
	oISSQN:setAttributeValue("nProcesso", "")
	oISSQN:setAttributeValue("indIncentivo", "")
	
	oImpostos:addElementNode(oISSQN)

return

/**
* Instancia o objeto que representa a tag "imposto_devol"
**/ 
static function DoImpostoDevol()
	local cTax	:= "_ipidev"
	local cAliq	:= ""
	
	oImposto_devol := MsafNFeTag():newMsafNFeTag("imposto_devol")

	oImposto_devol:setAttributeValue("pDevol", retValTax(cTax,cAliq, oDetProd, "pDevol","tributo"))
	
	oDet:addElementNode(oImposto_devol)

return

/**
* Instancia o objeto que representa a tag "ipi_devol"
**/ 
static function DoIpiDevol()
	local cTax	:= "_ipidev"
	local cAliq	:= ""
	
	oIpi_devol := MsafNFeTag():newMsafNFeTag("ipi_devol")

	oIpi_devol:setAttributeValue("vIPIDevol",retValTax(cTax,cAliq, oDetProd, "vIPIDevol","tributo"))
	
	oImposto_devol:addElementNode(oIpi_devol)

return

/**
* Instancia o objeto que representa a tag "inf_adicionais"
**/ 
static function DoInfAdicionais()
	
	oInf_adicionais := MsafNFeTag():newMsafNFeTag("inf_adicionais")
	
	oInf_adicionais:setAttributeValue("infAdProd",strtran(validTagValue("oDetProd:_infAdProd:text"), '"', ''))
	
	oDet:addElementNode(oInf_adicionais)

return

/**
* Instancia o objeto que representa a tag "vItem"
**/ 
static function DovItem()

	Local _nItem	:= 0
	Local _nValItem	:= 0
	Local aDetXml	:= {}
	local oUtils	:= IpUtilsObject():newIpUtilsObject()

	ovItem 			:= MsafNFeTag():newMsafNFeTag("vItem")
	_nItem			:= Val(validTagValue("oDetProd:_nItem:text"))
	_nValItem		:= Val(getVOutroItem()) +Val(validTagValue("oDetProd:_vItem:text"))

	If !lRtcSZB
		
		aDetXml 	:= retArrayAtribute("infNfe:_det")
		_nValItem 	+= RtcIbsCbsXml(aDetXml[_nItem])

	EndIf

	ovItem:setAttributeValue("vItem", oUtils:strAnyType(_nValItem, "@R 999999999999.99") )
	
	oDet:addElementNode(ovItem)

return

/**
* Função responsável pelo preenchimento dos atributos da tag detalhe.
**/ 
static function DoDetProd()
	local nI		:= 1
	local cNve		:= "" 
	local cItem	:= ""
	local aDet		:= retArrayAtribute("infNfe:_det")
	
	private  oDetProd:= nil	
	
	for nI	:= 1 to len(aDet)
		
		oDetProd := aDet[nI]
		
		DoItemNota()        		
		DoDet()             		
		DoProd()
		DoNve()
		DoSeqXML()   //Alterado por Denis Dias | 10/06/2018 - Adicionada a tag pois não existia - sequencia_XML
		DoEXTIPI()
		DoDi()
		DoAdi()
		DoDetExport()
		DoExportInd()
		DoXPed()
		DoRastro()	//Adicionado por Denis Dias | 10/06/2018 - Adicionada a tag pois não existia - rastro
		DoProdEspecifico()
		DoVeicProd()
		DoMedicamento()
		DoArmamento()
		DoComb()
		DoCide()
		DoEncerrante()
		DoPBio()
		DoNRecopi()
		DoObsItem()
		DoObsCont()
		DoObsFisco()
		// INICIO Pablo Regis 27/11/2026 - bloco 110.01 como ULTIMO elemento do prod.
		// Leiaute DFe 4.19: --sequencia_XML_liq_ini-- vem depois do --obsItem_fim--
		// e imediatamente antes do --prod_fim--. Tem de ficar aqui, e nao dentro do
		// DoProd(), porque o obsItem e o ultimo oProd:addElementNode() do item
		// (DoObsCont/DoObsFisco penduram em oObsItem, nao em oProd).
		If lRefTribCo
			DoSeqLiq()
		EndIf
		// FIM Pablo Regis 27/11/2026
		DoImpostos()
		DoAllTaxes(oDetProd)
		DoInfAdicionais()
		DovItem()	
		// INICIO Pablo Regis 18/11/2026 - DFeReferenciado vem depois do vItem no item (NT)
		If lRefTribCo .And. .F.  // INICIO Pablo Regis 21/11/2026 - gate de vigencia 
			// Retirado no dia 01/12/2026 a pedido da Daniela
			DoDfeRef()
		EndIf           // FIM Pablo Regis 21/11/2026
		// FIM Pablo Regis 18/11/2026
		
	next nI
return

/**
* Função responsável pelo retorna do valor do atributo.
**/
static function retValueAttribute(cString, lFormatZero)
	 
	local cValue 		:= oXmlUtil:getNodeValue(cString)
	default lFormatZero	:= .F.
	
	if lFormatZero
		if Val(cValue) == 0
			cValue := DHL_NFE_FORMAT_ZERO
		endIf
	endIf

return cValue

/*
*	Função responsável pelo retorno do array de atributos.
**/
static function retArrayAttribute(cString)
	local aAttribute	:= {}
	local lExistNode		:= oXmlUtil:existNode(cString)
	
	if lExistNode
		aAttribute	:= oXmlUtil:getNodeArray(cString)
	endIf
	
return aAttribute

/*
*	Função responsável pelo preenchimento dos impostos
**/
static function DoAllTaxes()
	DoICMS(oDetProd)
	// INICIO Pablo Regis 27/11/2026 - o DoICMSPrev() SAIU daqui.
	// Leiaute DFe 4.19: o --ICMS_Previsto_ini-- (245b.01) e o ULTIMO bloco do
	// grupo ICMS, depois do --icms_sn900_fim--. Chamado aqui, logo apos o
	// DoICMS(), saia como PRIMEIRO filho do ICMS. Foi para depois do
	// DoSn900Credito(), que encerra a cadeia do icms_sn900.
	// FIM Pablo Regis 27/11/2026
	DoIcms00(oDetProd)
	DoSICM00()		
	DoIcms02()	
	DoIcms10()	
	DoSICM10()
	DoIcmsst10()
	DoSSTICM10()
	DoXIcmsSt10Des()
	DoIcms15()
	DoSICM15()  
	DoIcms20()	
	DoSICM20()   
	DoIcms20Deson()
	DoIcms30()		
	DoSICM30()
	DoIcms30Deson()	
	DoIcms40()
	DoIcms40Deson()
	DoIcms51()
	DoSICM51()
	DoSICM51Dif()
	DoIcms53()
	DoIcms60()	
	DoIcms60Retido()
	DoSICM60()
	DoIcms61()		
	DoIcms70() 
	DoSICM70()
	DoIcmsst70()
	DoSSTI70()
	DoIcms70Deson()
	DoXIcmsSt70Des()
	DoIcms90()
	DoIcms90Icms()
	DoSICM90()   
	DoIcms90STIcms()
    DoSSTI90()   
	DoIcms90Deson()
	DoXIcmsSt90Des()
	DoIcmsPart()
	DoSIcmsPart()
	DoIcmsParAttrib()
	DoIcmsST()
	DoSeqIcmsSt()
	DoXIcmsST()
	DoSNIcms101()
	DoIcmssn102()
	DoSNIcms201()
	DoSST201()
	DoS2NIcms201()
	DoIcmssn202() 
	DoSST202()   
	DoIcmssn500()
	DoSn500Retido()
	DoSST500R()   
	DoIcmssn900()
	DoSn900Icms()
	DoSTSn900Icms()
	DoSSn900()
	DoSn900Credito()
	// INICIO Pablo Regis 27/11/2026 - ICMS_Previsto (245b.01) como ULTIMO bloco
	// do grupo ICMS, conforme leiaute DFe 4.19. Tem de vir depois do
	// DoSn900Credito() - o DoIcmssn900() e o ultimo oICMS:addElementNode() - e
	// antes do DoIcmsUfDest(), que ja pendura em oImpostos, fora do ICMS.
	// Usado no debito 06 (pagamento antecipado), somente NF-e modelo 55.
	If lRefTribCo   // gate de vigencia
		DoICMSPrev()
	EndIf
	// FIM Pablo Regis 27/11/2026
	DoIcmsUfDest()
	DoIPI()
	DoIpiTrib()
	DoIpiAliq()
	DoIpiUnid()
	DoIpiNT()
	DoII()
	DoPIS()
	DoPisAliq()
	DoPisQtde()
	DoPisNT()
	DoPisOutr()
	DoPisPercent()
	DoPisValor()
	DoSeqPisVl()
	DoPISST()
	DoPisstPercent()
	DoPisstValor()  
	DoSeqPisst()	
	DoCOFINS()
	DoCofinsAliq()
	DoCofinsQtde()
	DoCofinsNT()
	DoCofinsOutr()
	DoCofinsPercentOutr()
	DoCofinsValorOutr()
	DoSeqCofVl()
	DoCOFINSST()
	//DoCofins_ST()
	DoStCofPercent()
	DoStCofValor()
	DoSeqCofst()
	DoISSQN()
	// INICIO Pablo Regis 18/11/2026 - IS entre COFINS e IBSCBS (ordem da NT)
	If lRefTribCo   // INICIO Pablo Regis 21/11/2026 - gate de vigencia
		DoIS()
		DoSeqSel()   // Pablo Regis 27/11/2026 - sub-bloco 324.04 do IS
	EndIf           // FIM Pablo Regis 21/11/2026
	// FIM Pablo Regis 18/11/2026
	DoIBSCBS()
	DoSIBSCBS()
	DogIBSCBS()
	DogIBSUF()
	DogIBSUFDif()
	DogIBSUFDevTrib()
	DogIBSUFRed()
	DogIBSMu()
	DogIBSMuDif()
	DogIBSMuDevTrib()
	DogIBSMuRed()
	DogCBS()
	DogCBSDif()
	DogCBSDevTrib()
	DogCBSRed()
	DogTribRegular()
	DogTribCompraGov()
	DogIBSCBSMon()
	// INICIO Pablo Regis 27/11/2026 - subarvore monofasica reformulada na 4.19.
	// O gMonoPadrao/gMonoReten/gMonoRet deixaram de ser filhos diretos do
	// gIBSCBSMono: agora vivem dentro de gIBSMonoAdRem, gIBSMonoAdValorem,
	// gCBSMonoAdRem e gCBSMonoAdValorem, sob os wrappers sequencia_XML_IBSMono
	// e sequencia_XML_CBSMono. O gMonoDif foi REMOVIDO do leiaute e substituido
	// pelo gpBioDiferenca, presente nos quatro subgrupos.
	DoSIBSMono()
	DogIBSMonR()
	DogIBSMonV()
	DoSCBSMono()
	DogCBSMonR()
	DogCBSMonV()
	// FIM Pablo Regis 27/11/2026
	DogIBCBMonAttrib()
	DogTransfCred()
	// INICIO Pablo Regis 18/11/2026 - gAjusteCompet (debito 03) e gEstornoCred (debito 07).
	// Dependem de oSeqXML apontar para sequencia_XML_IBSCBS, por isso ficam
	// no fim da cadeia IBSCBS, junto com os demais irmaos do gIBSCBS
	If lRefTribCo   // INICIO Pablo Regis 21/11/2026 - gate de vigencia
		DogAjuComp()
	EndIf           // FIM Pablo Regis 21/11/2026
	If lRefTribCo   // INICIO Pablo Regis 21/11/2026 - gate de vigencia
		DogEstCred()
	EndIf           // FIM Pablo Regis 21/11/2026
	// FIM Pablo Regis 18/11/2026
	// INICIO Pablo Regis 27/11/2026 - credito presumido reposicionado.
	// O gIBSCredPres/gCBSCredPres penduravam em ogIBSCBS e o gCredPresIBSZFM em
	// oSeqXML. Leiaute DFe 4.19: os tres ficam sob sequencia_XML_cred_pres, que
	// e filho do IBSCBS e vem DEPOIS do gEstornoCred - os dois primeiros dentro
	// do gCredPresOper, o ZFM como CG alternativo a ele.
	// Sem gate, como os demais blocos da arvore IBSCBS, para nao alterar a
	// estrutura do TXT emitido antes da data de MV_RTC55.
	DoSCrdPres()
	DogCPresOp()
	DogIBSCredPres()
	DogCBSCredPres()
	DogCPresZF()
	// FIM Pablo Regis 27/11/2026
	DoImpostoDevol()
	DoIpiDevol()
return

/*
*	Função responsável pela validação do tamanho do array
**/
static function isEmpty(aArray)
	local lRet	:= .F.
	
	if len(aArray) == 0
		lRet	:= .T.
	endIf
return lRet

/*
*	Função responsável pela validação do atributo
**/
static function validTagValue(cString)
	
	if Type(cString) == "U"
		cString	:= EMPTY_VALUE
	else
		cString	:= &(cString)
	endIf
return cString

/*
*	Função responsável pela criação do arquivo final	
*/
static function createFile(cString)
	local oSqlUtil	:= IpSqlObject():newIpSqlObject()
	local oFile		:= IpFileObject():newIpFileObject("")
	local cDir		:= alltrim(oSqlUtil:getFieldValue("SZ1", "Z1_DIREXP", "Z1_FILIAL = '%SZ1.FILIAL%' AND %SZ1.NOTDEL% AND SZ1.Z1_CODIGO ='"+APP_MASTERSAF_NFE+"'"))
	local cDate		:= DtoS(dDataBase)
	local cTime		:= STRTRAN(Time(),":","")
	local cFileName	:= "NFE_" + Alltrim(cCnpj) + "_" + cDate + "_" +cTime + "_"+Alltrim(cNrInvoice)+"_"+Alltrim(cNrSeries)+".txt"
	local lRet			:= .T.
	
	oFile:setFile(cDir+cFileName)
	
	lRet	:= oFile:writeLine(cString)
	
	if !lRet
		oLog:start(APP_MASTERSAF_NFE, DHL_EXPORTACAO,cDir + cFileName )
		oLog:fail("Criação do Arquivo", "Erro ao criar arquivo")
	endIf
return lRet

/*
*	Função responsável pela gravação do campo SF1/SF2_CHVNFE.
*/
static function recordKeyNfe()
	local cTypeDoc	:= ""
	local oSqlUtil 	:= IpSqlObject():newIpSqlObject()
	local cMsgLog	 	:= ""
	local lRet			:= .T.
	local oLog			:= DHLLogManager():newDHLLogManager()
	
	if cTypeInv == DHL_NFE_INVOICE_INFLOW .or. cTypeInv == DHL_NFE_FORM
		cTypeDoc	:= " entrada"
		lRet	:= oSqlUtil:update("SF1", "F1_CHVNFE = '"+cKeyInv+CalcDigit(cKeyInv)+"', F1_FIMP = 'T'", "F1_DOC = '"+cNrInvoice+"' AND " +;
																								"F1_SERIE = '"+cNrSeries+"' AND " +;
																								"F1_FILIAL = '%SF1.FILIAL%' AND " +;
																								"F1_FORNECE ='"+cCodSupCust+"' AND " +;
																								"F1_LOJA ='"+cCodBranch+"' ")
	elseif cTypeInv == DHL_NFE_INVOICE_OUTFLOW
		cTypeDoc	:= " saída"
		lRet	:= oSqlUtil:update("SF2", "F2_CHVNFE = '"+cKeyInv+CalcDigit(cKeyInv)+"', F2_FIMP = 'T'", "F2_DOC = '"+cNrInvoice+"' AND " +;
																								"F2_SERIE = '"+cNrSeries+"' AND "+;
																								"F2_FILIAL = '%SF2.FILIAL%' AND "+;
																								"F2_CLIENTE ='"+cCodSupCust+"' AND "+;
																								"F2_LOJA ='"+cCodBranch+"' ")
		If (FWUnitBusiness() == DHL_BUSINESSUNIT_AG2)
			If lRet
				lRet	:= oSqlUtil:update("SF3", "F3_CHVNFE = '"+cKeyInv+CalcDigit(cKeyInv)+"' ", "F3_NFISCAL = '"+cNrInvoice+"' AND " +;
																						"F3_SERIE = '"+cNrSeries+"' AND "+;
																						"F3_FILIAL = '%SF2.FILIAL%' AND "+;
																						"F3_CLIEFOR ='"+cCodSupCust+"' AND "+;
																						"F3_LOJA ='"+cCodBranch+"' ")
				If lRet	:= oSqlUtil:update("SFT", "FT_CHVNFE = '"+cKeyInv+CalcDigit(cKeyInv)+"' ", "FT_NFISCAL = '"+cNrInvoice+"' AND " +;
																						"FT_SERIE = '"+cNrSeries+"' AND "+;
																						"FT_FILIAL = '%SF2.FILIAL%' AND "+;
																						"FT_CLIEFOR ='"+cCodSupCust+"' AND "+;
																						"FT_LOJA ='"+cCodBranch+"' ")
				EndIf																						
			Endif
		EndIf																								
	endIf
	
	if !lRet
		cMsgLog := "Erro ao gravar a chave para a nota de "+cTypeDoc+ cNrInvoice + " Série " + cNrSeries + " For /Cli " + cCodSupCust + " Loja "+ cCodBranch
		oLog:start(APP_MASTERSAF_NFE, DHL_EXPORTACAO)
		oLog:fail("Gravação Chave NFe", cMsgLog )
	endIf
return

/**
 * Coleta propriedades de um objeto
 */
static function getObjectProperty(oObject, cProperty)
	
	local xValue  := nil
	local cMacro  := ""
	private _oObj := oObject
	
	cMacro := "_oObj:"+cProperty
	
	if (Type(cMacro) != "U")
		xValue := &cMacro
	endIf
	
return xValue

/*
 * Função responsável pelo retorno do imposto de acordo com aliquota e nó.
 **/
static function retValTax(cTax, cAliq, oDetProd, cTag, cNode, lFormatZero)
	
	local nI	    	:= 0
	local cValue		:= ""
	local cTagCodigo	:= ""	
	local cTagValue 	:= ""
	local cTagCST		:= ""
	local cTagCSOSN		:= ""
	local cCodigo   	:= ""
	local cCST      	:= ""
	local cCSOSN		:= ""
	local aImpostos 	:= {}
	local aIPIdev		:= {}                                                                                                
	////////////////////////////////////////////////////////////
	//| Declaracao newvar | Denis Dias | 20/06/2018 | IPIDevol
	////////////////////////////////////////////////////////////
	local mv_xFCPImp    := GetNewPar("MV_XFCPIM","vBCFCP/pFCP/vFCP/vBCFCPST/pFCPST/vFCPST/vBCFCPSTRet/pFCPSTRet/vFCPSTRet") 
	local cIPIpDevol	:= ""
	local cIPIDevol		:= ""
	local lnotIPdev	 	:= .F.
 
	private oTagImp    	:= nil                                                                                                  
	private oTagIPI		:= nil

	private oDetProdAux := oDetProd
	
	default lFormatZero	:= .T.
		 
	if Type('oDetProdAux:_imposto') == "U"
		return ""
	endIf
	
	if (ValType(oDetProd:_imposto) == "O")
		aAdd(aImpostos, oDetProd:_imposto)
	else
		aImpostos := oDetProd:_imposto		
	endIf 
	
	/////////////////////////////////////////////////////////////
    //| Tratativa IPIDev | Denis Dias | 20/06/2018
    /////////////////////////////////////////////////////////////
	if Type("oDetProd:_ipidev") == "U"
		lnotIPdev := .T.
	endIf	
	
	if( !lnotIPdev )
		if (ValType(oDetProd:_ipidev) == "O")
			aAdd(aIPIdev, oDetProd:_ipidev)
		else
			aIPIdev := oDetProd:_ipidev		
		endIf
	EndIf		
	
	for nI := 1 to Len(aImpostos)		
		
		oTagImp := aImpostos[nI]		
		
		cTagCodigo := "oTagImp:_codigo:text" 
		if fTypeVar(cTagCodigo) <> "U"
			cCodigo := &cTagCodigo
		else
			loop
		endIf				
		
		if (Upper(AllTrim(cCodigo)) != Upper(AllTrim(cTax)))
			loop
		endIf
		
		cTagCST := "oTagImp:_tributo:_cst:text"		
		if fTypeVar(cTagCST) <> "U"
			cCST := &cTagCST
		endIf
		
		cTagCSOSN := "oTagImp:_tributo:_csosn:text"
		if fTypeVar(cTagCSOSN) <> "U"
			cCSOSN := &cTagCSOSN
		endIf
		
		if Empty(cAliq) .or. (cCST $ cAliq) .or. (cCSOSN $ cAliq)
			cTagValue := "oTagImp:_"+cNode+":_"+cTag+":text"
			if fTypeVar(cTagValue) <> "U"
				cValue := &cTagValue
				exit				
			endIf	
		endIf
								
	next nI				                                              
	
	///////////////////////////////////////////////////////////////////////////////
	//| Somente para IPIDev | Denis Dias | 20/06/2018 |
	///////////////////////////////////////////////////////////////////////////////   
	if( !lnotIPdev )
		nTIPIDevol := 0
		for nI := 1 to Len(aIPIDev)
			if( !cTax == "_ipidev" )
				exit	
			endif
		
			oTagIPI := aIPIDev[nI]		
			
			Do Case
				Case cTag == "pDevol"
					cIPIpDevol := "oTagIPI:_"+cTag+":text" 
					if (fTypeVar(cIPIpDevol) == "U")
						loop
					else
						cIPIDevol := &cIPIpDevol
						if( !fTypeVar(cIPIpDevol) == "U" )
							if( !empty(cTax) .And. !empty(cTag) )
								cValue := cIPIDevol
								exit
							endif
						endif
					endIf							
				Case cTag == "vIPIDevol"
					cIPIpDevol := "oTagIPI:_"+cTag+":text" 
					if (fTypeVar(cIPIpDevol) == "U")
						loop
					else
						cIPIDevol := &cIPIpDevol
						if( !fTypeVar(cIPIpDevol) == "U" )
							if( !empty(cTax) .And. !empty(cTag) )
								cValue 		:= cIPIDevol 
								nTIPIDevol  := val(cIPIDevol)
								exit
							endif
						endif
					endIf			
			EndCase
											
		next nI	
	endif
	
	if lFormatZero .and. !Empty(cValue) .and. (Val(cValue) == 0) .And. ( !alltrim(cTag) $ mv_xFCPImp .or. alltrim(cTag) == "vBC"  )
		cValue := DHL_NFE_FORMAT_ZERO		                              
	elseif( alltrim(cTag) $ mv_xFCPImp ) .and. !Empty(cValue) .and. (Val(cValue) == 0) .And. ( (alltrim(lower(cTax)) != "pis" .and.;
	 alltrim(lower(cTax)) != "cofins" .and. alltrim(lower(cTax)) != "ipi" ) .And. ( alltrim(lower(cTag)) != "vbc" .or. alltrim(lower(cTag)) != "aliquota" )  )
		cValue := ""
	elseif( lFormatZero .And. Empty(cValue) .And. ( (alltrim(lower(cTax)) == "pis" .or. alltrim(lower(cTax)) == "cofins" .or. alltrim(lower(cTax)) == "ipi" ) .And. ( cTag == "vBC"  .or. cTag == "aliquota" )  ) )
		if(cCST $ cAliq)		
			cValue := DHL_NFE_FORMAT_ZERO
		endif
	//////
	elseif (cCST $ cAliq) .AND. alltrim(cTag) == "indDeduzDeson"
		If fTypeVar("oTagImp:_tributo:_cClassTrib:text") <> "U"
			If oTagImp:_tributo:_cClassTrib:text == CLASS_TRIB_DESONERADO
				cValue	:= DEDUZ_DESONERADO
			EndIf
		EndIf
	/////
	endIf				
	
return cValue

/*
** Coleta valor tag vOutros dos produtos
*/
static function getNVOutros()
	local nI		:= 1
	local cNve		:= "" 
	local cItem	:= ""
	local aDet		:= retArrayAtribute("infNfe:_det")
	
	private  oDetProd:= nil	
	
	nVOutros := 0	

	// for nI	:= 1 to len(aDet)
	// 	oDetProd := aDet[nI]
	// 	oProd := MsafNFeTag():newMsafNFeTag("prod")
	// 	nVOutros += if (empty(alltrim(validTagValue("oDetProd:_prod:_vOutro:text"))), 0, val(validTagValue("oDetProd:_prod:_vOutro:text")))
	// next

	nVOutros := getVOutroItem(.T.)

	If ValType(nVOutros) == 'C' .And. Empty(Alltrim(nVOutros))
		nVOutros := '0.00'
	EndIf


return nVOutros     

/*
Retorna o tipo da variável
*/
Static Function fTypeVar(cVar)
Return Type(cVar)

/**
* Obtém as informações do veículo
**/
static function getInfVeiculo(cPlaca, cUF)

cPlaca  := SF2->F2_ZZPLACA
cUF		:= SF2->F2_ZZUFPLA

return

/**
* Verifica se o ICMS é desonerado
**/
static function isIcmsDeson(oDetProd, cAliq)
	
	local cTax		 := "ICMS"
	local cAliq50	 := "40,41,50" 	
	local cAliq20    := "20"
	local cAliq30	 := "30"
	local cAliq70	 := "70"
	local cAliq90    := "90"
	local lIsIcmsDes := .F.
	local cIcmsDeso  := ""	
	
	cIcmsDeso := retValTax(cTax, cAliq50, oDetProd, "motDesICMS","tributo")
	
	if !empty(cIcmsDeso)
	
		lIsIcmsDes := .T.
		cAliq := "50"
	
	endIf	
	
	cIcmsDeso := retValTax(cTax, cAliq20, oDetProd, "motDesICMS","tributo")
	
	if !empty(cIcmsDeso)
	
		lIsIcmsDes := .T.
		cAliq := "20"
	
	endIf	
	
	cIcmsDeso := retValTax(cTax, cAliq30, oDetProd, "motDesICMS","tributo")
	
	if !empty(cIcmsDeso)
	
		lIsIcmsDes := .T.
		cAliq := "30"
	
	endIf	
	
	cIcmsDeso := retValTax(cTax, cAliq70, oDetProd, "motDesICMS","tributo")
	
	if !empty(cIcmsDeso)
	
		lIsIcmsDes := .T.
		cAliq := "70"
	
	endIf	
	
	cIcmsDeso := retValTax(cTax, cAliq90, oDetProd, "motDesICMS","tributo")
	
	if !empty(cIcmsDeso)
	
		lIsIcmsDes := .T.
		cAliq := "90"
	
	endIf	

return lIsIcmsDes

/**
* Verifica se o depositante é do tipo Reparador
**/
static function isRepair()
	
	local cClieFor 	:= IIf((cTypeInv == DHL_NFE_INVOICE_INFLOW), SF1->F1_FORNECE, SF2->F2_CLIENTE)
	local cLoja 	:= IIf((cTypeInv == DHL_NFE_INVOICE_INFLOW), SF1->F1_LOJA, SF2->F2_LOJA)
	local cTipo 	:= IIf((cTypeInv == DHL_NFE_INVOICE_INFLOW), SF1->F1_TIPO, SF2->F2_TIPO)
	local oSqlUtil	:= IpSqlObject():newIpSqlObject()
	local lRet	 	:= .f.
	
	if (cTypeInv == DHL_NFE_INVOICE_INFLOW .and. AllTrim(cTipo) $ "D/B") .or. (cTypeInv == DHL_NFE_INVOICE_OUTFLOW .and. !(AllTrim(cTipo) $ "D/B"))
		oSqlUtil:newTable("SA1", "A1_COD, A1_LOJA, A1_ZZREPAR", "A1_FILIAL = '%SA1.FILIAL%' AND A1_COD = '" + cClieFor + "' AND A1_LOJA = '" + cLoja + "' ")
		if oSqlUtil:hasRecords()
			if oSqlUtil:getValue("A1_ZZREPAR") == "S"
				lRet := .t.
			endIf
		endIf
	else
		oSqlUtil:newTable("SA2", "A2_COD, A2_LOJA, A2_ZZREPAR", "A2_FILIAL = '%SA2.FILIAL%' AND A2_COD = '" + cClieFor + "' AND A2_LOJA = '" + cLoja + "' ")
		if oSqlUtil:hasRecords()
			if oSqlUtil:getValue("A2_ZZREPAR") == "S"
				lRet := .t.
			endIf
		endIf
	endIf
	oSqlUtil:close()
	
return lRet

/**

//Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto (já gravada no XML pelo NFESEFAZ.prw) - INÍCIO

* Instancia o objeto que representa a tag "xTexto"
**/ 
static function DoxTexto()

	Local cMsg := ""
	
	oXTexto := MsafNFeTag():newMsafNFeTag("xTexto")
	
	If (FwUnitBusiness() == DHL_BUSINESSUNIT_AG2)
		cMsg += retValueAttribute("infNfe:_infAdic:_obsCont:_xTexto:text")
		
			oXTexto:setAttributeValue("xTexto",cMsg)
		
	Else
		//oInf_Adic:setAttributeValue("infAdFisco",retValueAttribute("infNfe:_infAdic:_fisco:text"))
		//oInf_Adic:setAttributeValue("infCpl",retValueAttribute("infNfe:_infAdic:_cpl:text"))
	EndIf
	
	oNota:addElementNode(oXTexto)

return

//Elmo, em 23/03/2023: Acrescentando no TXT gerado a tag XTexto (já gravada no XML pelo NFESEFAZ.prw) - FINAL

/**
* Instancia o objeto que representa a tag "IBSCBS"
**/ 
static function DoIBSCBS()
	
	local cTax			:= "IBSCBS"
	local cAliq			:= "" 
	local lFormatZero 	:= .F.	
	
	oIBSCBS := MsafNFeTag():newMsafNFeTag("IBSCBS")

	oIBSCBS:setAttributeValue("CST"			, retValTax(cTax,cAliq, oDetProd, "CST" 		, "tributo", lFormatZero))	
	oIBSCBS:setAttributeValue("cClassTrib"	, retValTax(cTax,cAliq, oDetProd, "cClassTrib"	, "tributo", lFormatZero))	

	oImpostos:addElementNode(oIBSCBS)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML_IBSCBS" do nó "IBSCBS"
**/ 
static function DoSIBSCBS()
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML_IBSCBS")

	oIBSCBS:addElementNode(oSeqXML)
	
return

/**
* Instancia o objeto que representa a tag "gIBSCBS"
**/ 
static function DogIBSCBS()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSCBS := MsafNFeTag():newMsafNFeTag("gIBSCBS")

	ogIBSCBS:setAttributeValue("vBC",retValTax(cTax,cAliq, oDetProd, "vBC","tributo:_gIBSCBS"))
	ogIBSCBS:setAttributeValue("vIBS",retValTax(cTax,cAliq, oDetProd, "vIBS","tributo:_gIBSCBS"))

	oSeqXML:addElementNode(ogIBSCBS)
	
return

/**
* Instancia o objeto que representa a tag "gIBSUF"
**/ 
static function DogIBSUF()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSUF := MsafNFeTag():newMsafNFeTag("gIBSUF")

	ogIBSUF:setAttributeValue("pIBSUF",retValTax(cTax,cAliq, oDetProd, "pIBSUF","tributo:_gIBSCBS:_gIBSUF"))
	ogIBSUF:setAttributeValue("vIBSUF",retValTax(cTax,cAliq, oDetProd, "vIBSUF","tributo:_gIBSCBS:_gIBSUF"))

	ogIBSCBS:addElementNode(ogIBSUF)
	
return

/**
* Instancia o objeto que representa a tag "gDif" do nó "gIBSUF"
**/ 
static function DogIBSUFDif()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSUFDif := MsafNFeTag():newMsafNFeTag("gDif")

	ogIBSUFDif:setAttributeValue("pDif",retValTax(cTax,cAliq, oDetProd, "pDif","tributo:_gIBSCBS:_gIBSUF:_gDif"))
	ogIBSUFDif:setAttributeValue("vDif",retValTax(cTax,cAliq, oDetProd, "vDif","tributo:_gIBSCBS:_gIBSUF:_gDif"))
	
	ogIBSUF:addElementNode(ogIBSUFDif)
	
return

/**
* Instancia o objeto que representa a tag "gDevTrib" do nó "gIBSUF"
**/ 
static function DogIBSUFDevTrib()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSUFDevTrib := MsafNFeTag():newMsafNFeTag("gDevTrib")

	ogIBSUFDevTrib:setAttributeValue("vDevTrib",retValTax(cTax,cAliq, oDetProd, "vDevTrib","tributo:_gIBSCBS:_gIBSUF:_gDevTrib"))
	
	ogIBSUF:addElementNode(ogIBSUFDevTrib)
	
return

/**
* Instancia o objeto que representa a tag "gRed" do nó "gIBSUF"
**/ 
static function DogIBSUFRed()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSUFRed := MsafNFeTag():newMsafNFeTag("gRed")

	ogIBSUFRed:setAttributeValue("pRedAliq",retValTax(cTax,cAliq, oDetProd, "pRedAliq","tributo:_gIBSCBS:_gIBSUF:_gRed"))
	ogIBSUFRed:setAttributeValue("pAliqEfet",retValTax(cTax,cAliq, oDetProd, "pAliqEfet","tributo:_gIBSCBS:_gIBSUF:_gRed"))
	
	ogIBSUF:addElementNode(ogIBSUFRed)
	
return

/**
* Instancia o objeto que representa a tag "gIBSMun"
**/ 
static function DogIBSMu()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSMu := MsafNFeTag():newMsafNFeTag("gIBSMun")

	ogIBSMu:setAttributeValue("pIBSMun",retValTax(cTax,cAliq, oDetProd, "pIBSMun","tributo:_gIBSCBS:_gIBSMun"))
	ogIBSMu:setAttributeValue("vIBSMun",retValTax(cTax,cAliq, oDetProd, "vIBSMun","tributo:_gIBSCBS:_gIBSMun"))

	ogIBSCBS:addElementNode(ogIBSMu)
	
return

/**
* Instancia o objeto que representa a tag "gDif" do nó "gIBSMun"
**/ 
static function DogIBSMuDif()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSMuDif := MsafNFeTag():newMsafNFeTag("gDif")

	ogIBSMuDif:setAttributeValue("pDif",retValTax(cTax,cAliq, oDetProd, "pDif","tributo:_gIBSCBS:_gIBSMun:_gDif"))
	ogIBSMuDif:setAttributeValue("vDif",retValTax(cTax,cAliq, oDetProd, "vDif","tributo:_gIBSCBS:_gIBSMun:_gDif"))
	
	ogIBSMu:addElementNode(ogIBSMuDif)
	
return

/**
* Instancia o objeto que representa a tag "gDevTrib" do nó "gIBSMun"
**/ 
static function DogIBSMuDevTrib()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSMuDevTrib := MsafNFeTag():newMsafNFeTag("gDevTrib")

	ogIBSMuDevTrib:setAttributeValue("vDevTrib",retValTax(cTax,cAliq, oDetProd, "vDevTrib","tributo:_gIBSCBS:_gIBSMun:_gDevTrib"))
	
	ogIBSMu:addElementNode(ogIBSMuDevTrib)
	
return

/**
* Instancia o objeto que representa a tag "gRed" do nó "gIBSMun"
**/ 
static function DogIBSMuRed()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogIBSMuRed := MsafNFeTag():newMsafNFeTag("gRed")

	// INICIO Pablo Regis 18/11/2026 - Correcao de erro existente: o gRed do gIBSMun lia o caminho do
	// gIBSUF, gravando a reducao estadual no lugar da municipal. Correto: _gIBSMun:_gRed
	ogIBSMuRed:setAttributeValue("pRedAliq",retValTax(cTax,cAliq, oDetProd, "pRedAliq","tributo:_gIBSCBS:_gIBSMun:_gRed"))
	ogIBSMuRed:setAttributeValue("pAliqEfet",retValTax(cTax,cAliq, oDetProd, "pAliqEfet","tributo:_gIBSCBS:_gIBSMun:_gRed"))
	// FIM Pablo Regis 18/11/2026
	
	ogIBSMu:addElementNode(ogIBSMuRed)
	
return

/**
* Instancia o objeto que representa a tag "gCBS"
**/ 
static function DogCBS()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogCBS := MsafNFeTag():newMsafNFeTag("gCBS")

	ogCBS:setAttributeValue("pCBS",retValTax(cTax,cAliq, oDetProd, "pCBS","tributo:_gIBSCBS:_gCBS"))
	ogCBS:setAttributeValue("vCBS",retValTax(cTax,cAliq, oDetProd, "vCBS","tributo:_gIBSCBS:_gCBS"))

	ogIBSCBS:addElementNode(ogCBS)
	
return

/**
* Instancia o objeto que representa a tag "gDif" do nó "gCBS"
**/ 
static function DogCBSDif()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogCBSDif := MsafNFeTag():newMsafNFeTag("gDif")

	ogCBSDif:setAttributeValue("pDif",retValTax(cTax,cAliq, oDetProd, "pDif","tributo:_gIBSCBS:_gCBS:_gDif"))
	ogCBSDif:setAttributeValue("vDif",retValTax(cTax,cAliq, oDetProd, "vDif","tributo:_gIBSCBS:_gCBS:_gDif"))
	
	ogCBS:addElementNode(ogCBSDif)
	
return

/**
* Instancia o objeto que representa a tag "gDevTrib" do nó "gCBS"
**/ 
static function DogCBSDevTrib()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogCBSDevTrib := MsafNFeTag():newMsafNFeTag("gDevTrib")

	ogCBSDevTrib:setAttributeValue("vDevTrib",retValTax(cTax,cAliq, oDetProd, "vDevTrib","tributo:_gIBSCBS:_gCBS:_gDevTrib"))
	
	ogCBS:addElementNode(ogCBSDevTrib)
	
return

/**
* Instancia o objeto que representa a tag "gRed" do nó "gCBS"
**/ 
static function DogCBSRed()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= "" 
	
	ogCBSRed := MsafNFeTag():newMsafNFeTag("gRed")

	ogCBSRed:setAttributeValue("pRedAliq",retValTax(cTax,cAliq, oDetProd, "pRedAliq","tributo:_gIBSCBS:_gCBS:_gRed"))
	ogCBSRed:setAttributeValue("pAliqEfet",retValTax(cTax,cAliq, oDetProd, "pAliqEfet","tributo:_gIBSCBS:_gCBS:_gRed"))
	
	ogCBS:addElementNode(ogCBSRed)
	
return

/**
* Instancia o objeto que representa a tag "gTribRegular"
**/ 
static function DogTribRegular()
	
	local cTax			:= "IBSCBS"
	local cAliq			:= ""
	local lFormatZero 	:= .F. 
	
	ogTribRegular := MsafNFeTag():newMsafNFeTag("gTribRegular")

	ogTribRegular:setAttributeValue("CSTReg",retValTax(cTax,cAliq, oDetProd, "CSTReg","tributo:_gIBSCBS:_gTribRegular",lFormatZero))
	ogTribRegular:setAttributeValue("cClassTribReg",retValTax(cTax,cAliq, oDetProd, "cClassTribReg","tributo:_gIBSCBS:_gTribRegular",lFormatZero))
	ogTribRegular:setAttributeValue("pAliqEfetRegIBSUF",retValTax(cTax,cAliq, oDetProd, "pAliqEfetRegIBSUF","tributo:_gIBSCBS:_gTribRegular"))
	ogTribRegular:setAttributeValue("vTribRegIBSUF",retValTax(cTax,cAliq, oDetProd, "vTribRegIBSUF","tributo:_gIBSCBS:_gTribRegular"))
	ogTribRegular:setAttributeValue("pAliqEfetRegIBSMun",retValTax(cTax,cAliq, oDetProd, "pAliqEfetRegIBSMun","tributo:_gIBSCBS:_gTribRegular"))
	ogTribRegular:setAttributeValue("vTribRegIBSMun",retValTax(cTax,cAliq, oDetProd, "vTribRegIBSMun","tributo:_gIBSCBS:_gTribRegular"))
	ogTribRegular:setAttributeValue("pAliqEfetRegCBS",retValTax(cTax,cAliq, oDetProd, "pAliqEfetRegCBS","tributo:_gIBSCBS:_gTribRegular"))
	ogTribRegular:setAttributeValue("vTribRegCBS",retValTax(cTax,cAliq, oDetProd, "vTribRegCBS","tributo:_gIBSCBS:_gTribRegular"))

	ogIBSCBS:addElementNode(ogTribRegular)
	
return

/*
* INICIO Pablo Regis 27/11/2026 - credito presumido reposicionado conforme o
* leiaute DFe 4.19. A arvore correta, no nivel do IBSCBS, e:
*
*   IBSCBS
*     sequencia_XML_IBSCBS ...
*     gEstornoCred
*     sequencia_XML_cred_pres
*       gCredPresOper [CG] -> gIBSCredPres, gCBSCredPres
*       gCredPresIBSZFM [CG]
*
* Antes, o gIBSCredPres/gCBSCredPres penduravam em ogIBSCBS (nivel errado, um
* degrau acima na arvore) e o gCredPresIBSZFM em oSeqXML (sequencia_XML_IBSCBS,
* o wrapper vizinho). Os dois blocos wrapper nao existiam no fonte.
*
* Os caminhos de leitura do XML seguem inalterados: no XML o gIBSCredPres e
* filho do gIBSCBS, e os blocos sequencia_XML_* existem so no TXT.
*/

/**
* Instancia o objeto que representa a tag "sequencia_XML_cred_pres"
**/
static function DoSCrdPres()

	oSCredPres := MsafNFeTag():newMsafNFeTag("sequencia_XML_cred_pres")

	oIBSCBS:addElementNode(oSCredPres)

return

/**
* Instancia o objeto que representa a tag "gCredPresOper"
**/
static function DogCPresOp()

	ogCredPresOper := MsafNFeTag():newMsafNFeTag("gCredPresOper")

	oSCredPres:addElementNode(ogCredPresOper)

return

/**
* Instancia o objeto que representa a tag "gIBSCredPres"
**/
static function DogIBSCredPres()

	local cTax			:= "IBSCBS"
	local cAliq			:= ""
	local lFormatZero 	:= .F.

	ogIBSCredPres := MsafNFeTag():newMsafNFeTag("gIBSCredPres")

	ogIBSCredPres:setAttributeValue("cCredPres",retValTax(cTax,cAliq, oDetProd, "cCredPres","tributo:_gIBSCBS:_gIBSCredPres",lFormatZero))
	// ogIBSCredPres:setAttributeValue("pCredPres",retValTax(cTax,cAliq, oDetProd, "pCredPres","tributo:_gIBSCBS:_gIBSCredPres"))
	ogIBSCredPres:setAttributeValue("vCredPres",retValTax(cTax,cAliq, oDetProd, "vCredPres","tributo:_gIBSCBS:_gIBSCredPres"))
	ogIBSCredPres:setAttributeValue("vCredPresCondSus",retValTax(cTax,cAliq, oDetProd, "vCredPresCondSus","tributo:_gIBSCBS:_gIBSCredPres"))

	ogCredPresOper:addElementNode(ogIBSCredPres)

return

/**
* Instancia o objeto que representa a tag "gCBSCredPres"
**/
static function DogCBSCredPres()

	local cTax			:= "IBSCBS"
	local cAliq			:= ""
	local lFormatZero 	:= .F.

	ogCBSCredPres := MsafNFeTag():newMsafNFeTag("gCBSCredPres")

	ogCBSCredPres:setAttributeValue("cCredPres",retValTax(cTax,cAliq, oDetProd, "cCredPres","tributo:_gIBSCBS:_gCBSCredPres",lFormatZero))
	// ogCBSCredPres:setAttributeValue("pCredPres",retValTax(cTax,cAliq, oDetProd, "pCredPres","tributo:_gIBSCBS:_gCBSCredPres"))
	ogCBSCredPres:setAttributeValue("vCredPres",retValTax(cTax,cAliq, oDetProd, "vCredPres","tributo:_gIBSCBS:_gCBSCredPres"))
	ogCBSCredPres:setAttributeValue("vCredPresCondSus",retValTax(cTax,cAliq, oDetProd, "vCredPresCondSus","tributo:_gIBSCBS:_gCBSCredPres"))

	ogCredPresOper:addElementNode(ogCBSCredPres)

return
/* FIM Pablo Regis 27/11/2026 */

/**
* Instancia o objeto que representa a tag "gTribCompraGov"
**/ 
static function DogTribCompraGov()
	
	local cTax			:= "IBSCBS"
	local cAliq			:= ""
	
	ogTribCompraGov := MsafNFeTag():newMsafNFeTag("gTribCompraGov")

	ogTribCompraGov:setAttributeValue("pAliqIBSUF",retValTax(cTax,cAliq, oDetProd, "pAliqIBSUF","tributo:_gIBSCBS:_gTribCompraGov"))
	ogTribCompraGov:setAttributeValue("vTribIBSUF",retValTax(cTax,cAliq, oDetProd, "vTribIBSUF","tributo:_gIBSCBS:_gTribCompraGov"))
	ogTribCompraGov:setAttributeValue("pAliqIBSMun",retValTax(cTax,cAliq, oDetProd, "pAliqIBSMun","tributo:_gIBSCBS:_gTribCompraGov"))
	ogTribCompraGov:setAttributeValue("vTribIBSMun",retValTax(cTax,cAliq, oDetProd, "vTribIBSMun","tributo:_gIBSCBS:_gTribCompraGov"))
	ogTribCompraGov:setAttributeValue("pAliqCBS",retValTax(cTax,cAliq, oDetProd, "pAliqCBS","tributo:_gIBSCBS:_gTribCompraGov"))
	ogTribCompraGov:setAttributeValue("vTribCBS",retValTax(cTax,cAliq, oDetProd, "vTribCBS","tributo:_gIBSCBS:_gTribCompraGov"))
	
	ogIBSCBS:addElementNode(ogTribCompraGov)
	
return

/**
* Instancia o objeto que representa a tag "gIBSCBSMono"
**/ 
static function DogIBSCBSMon()
	
	ogIBSCBSMon := MsafNFeTag():newMsafNFeTag("gIBSCBSMono")
	
	oSeqXML:addElementNode(ogIBSCBSMon)
	
return

/*
* INICIO Pablo Regis 27/11/2026 - tributacao monofasica reformulada no leiaute
* DFe 4.19 (NT 2025.002-RTC v1.50/v1.51, publicacao 22/09/2026).
*
* O gMonoPadrao/gMonoReten/gMonoRet deixaram de ser filhos diretos do
* gIBSCBSMono. A arvore passou a ser:
*
*   gIBSCBSMono (324.84)
*     sequencia_XML_IBSMono (324.85)
*       gIBSMonoAdRem     (324.85a) [CG]
*       gIBSMonoAdValorem (324.90)  [CG]
*     sequencia_XML_CBSMono (324.95)
*       gCBSMonoAdRem     (324.95a) [CG]
*       gCBSMonoAdValorem (324.100) [CG]
*     vTotIBSMonoItem (324.105a); vTotCBSMonoItem (324.105b)
*
* Cada um dos quatro subgrupos tem os seus proprios gMonoPadrao, gMonoReten,
* gMonoRet e gpBioDiferenca, com campos DIFERENTES entre Ad Rem e Ad Valorem.
* O gMonoDif (diferimento) foi REMOVIDO e substituido pelo gpBioDiferenca.
*
* Os blocos sequencia_XML_* existem so no TXT: no XML o gIBSMonoAdRem e filho
* direto do gIBSCBSMono. Por isso os caminhos de leitura abaixo pulam o
* wrapper, no mesmo padrao que o gIBSCBS usa sob o sequencia_XML_IBSCBS.
*
* ATENCAO - unica premissa em aberto: a PREMISSA-01 do plano cobre as tags da
* NT 2026.008, mas NAO a reformulacao monofasica. Os caminhos
* "tributo:_gIBSCBSMono:_<subgrupo>:_<bloco>" seguem o XML oficial e precisam
* ser confirmados contra um XML real do nfesefaz. Se o pacote TOTVS entregar a
* arvore achatada, muda so o cNode de cada leitura.
*/

/**
* Instancia o objeto que representa a tag "sequencia_XML_IBSMono" (324.85)
**/
static function DoSIBSMono()

	oSIBSMono := MsafNFeTag():newMsafNFeTag("sequencia_XML_IBSMono")

	ogIBSCBSMon:addElementNode(oSIBSMono)

return

/**
* Instancia o objeto que representa a tag "gIBSMonoAdRem" (324.85a) e os seus
* subgrupos gMonoPadrao (324.86), gMonoReten (324.87), gMonoRet (324.88) e
* gpBioDiferenca (324.89)
**/
static function DogIBSMonR()

	local cTax		:= "IBSCBS"
	local cAliq		:= ""
	local cNode		:= "tributo:_gIBSCBSMono:_gIBSMonoAdRem"

	ogIBSMonoAdRem := MsafNFeTag():newMsafNFeTag("gIBSMonoAdRem")

	ogMonPadrao := MsafNFeTag():newMsafNFeTag("gMonoPadrao")
	ogMonPadrao:setAttributeValue("qBCMono"		,retValTax(cTax,cAliq, oDetProd, "qBCMono"		,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("adRemIBS"	,retValTax(cTax,cAliq, oDetProd, "adRemIBS"		,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("vIBSMono"	,retValTax(cTax,cAliq, oDetProd, "vIBSMono"		,cNode+":_gMonoPadrao"))
	ogIBSMonoAdRem:addElementNode(ogMonPadrao)

	ogMonReten := MsafNFeTag():newMsafNFeTag("gMonoReten")
	ogMonReten:setAttributeValue("qBCMonoReten"	,retValTax(cTax,cAliq, oDetProd, "qBCMonoReten"	,cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("adRemIBSReten",retValTax(cTax,cAliq, oDetProd, "adRemIBSReten",cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("vIBSMonoReten",retValTax(cTax,cAliq, oDetProd, "vIBSMonoReten",cNode+":_gMonoReten"))
	ogIBSMonoAdRem:addElementNode(ogMonReten)

	ogMonRet := MsafNFeTag():newMsafNFeTag("gMonoRet")
	ogMonRet:setAttributeValue("vIBSMonoRet"	,retValTax(cTax,cAliq, oDetProd, "vIBSMonoRet"	,cNode+":_gMonoRet"))
	ogIBSMonoAdRem:addElementNode(ogMonRet)

	ogpBioDif := MsafNFeTag():newMsafNFeTag("gpBioDiferenca")
	ogpBioDif:setAttributeValue("qBCBioComb"	,retValTax(cTax,cAliq, oDetProd, "qBCBioComb"	,cNode+":_gpBioDiferenca"))
	ogpBioDif:setAttributeValue("vIBSDiferenca"	,retValTax(cTax,cAliq, oDetProd, "vIBSDiferenca",cNode+":_gpBioDiferenca"))
	ogIBSMonoAdRem:addElementNode(ogpBioDif)

	oSIBSMono:addElementNode(ogIBSMonoAdRem)

return

/**
* Instancia o objeto que representa a tag "gIBSMonoAdValorem" (324.90) e os
* seus subgrupos gMonoPadrao (324.91), gMonoReten (324.92), gMonoRet (324.93)
* e gpBioDiferenca (324.94)
**/
static function DogIBSMonV()

	local cTax		:= "IBSCBS"
	local cAliq		:= ""
	local cNode		:= "tributo:_gIBSCBSMono:_gIBSMonoAdValorem"

	ogIBSMonoAdVal := MsafNFeTag():newMsafNFeTag("gIBSMonoAdValorem")

	ogMonPadrao := MsafNFeTag():newMsafNFeTag("gMonoPadrao")
	ogMonPadrao:setAttributeValue("vBCMono"		,retValTax(cTax,cAliq, oDetProd, "vBCMono"		,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("pAliqMonoUF"	,retValTax(cTax,cAliq, oDetProd, "pAliqMonoUF"	,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("vIBSMonoUF"	,retValTax(cTax,cAliq, oDetProd, "vIBSMonoUF"	,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("pAliqMonoMun",retValTax(cTax,cAliq, oDetProd, "pAliqMonoMun"	,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("vIBSMonoMun"	,retValTax(cTax,cAliq, oDetProd, "vIBSMonoMun"	,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("vIBSMono"	,retValTax(cTax,cAliq, oDetProd, "vIBSMono"		,cNode+":_gMonoPadrao"))
	ogIBSMonoAdVal:addElementNode(ogMonPadrao)

	ogMonReten := MsafNFeTag():newMsafNFeTag("gMonoReten")
	ogMonReten:setAttributeValue("vBCMonoReten"	 ,retValTax(cTax,cAliq, oDetProd, "vBCMonoReten"	 ,cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("pAliqMonoReten",retValTax(cTax,cAliq, oDetProd, "pAliqMonoReten",cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("vIBSMonoReten" ,retValTax(cTax,cAliq, oDetProd, "vIBSMonoReten" ,cNode+":_gMonoReten"))
	ogIBSMonoAdVal:addElementNode(ogMonReten)

	ogMonRet := MsafNFeTag():newMsafNFeTag("gMonoRet")
	ogMonRet:setAttributeValue("vIBSMonoRet"	,retValTax(cTax,cAliq, oDetProd, "vIBSMonoRet"	,cNode+":_gMonoRet"))
	ogIBSMonoAdVal:addElementNode(ogMonRet)

	ogpBioDif := MsafNFeTag():newMsafNFeTag("gpBioDiferenca")
	ogpBioDif:setAttributeValue("qBCBioComb"	,retValTax(cTax,cAliq, oDetProd, "qBCBioComb"	,cNode+":_gpBioDiferenca"))
	ogpBioDif:setAttributeValue("vIBSDiferenca"	,retValTax(cTax,cAliq, oDetProd, "vIBSDiferenca",cNode+":_gpBioDiferenca"))
	ogIBSMonoAdVal:addElementNode(ogpBioDif)

	oSIBSMono:addElementNode(ogIBSMonoAdVal)

return

/**
* Instancia o objeto que representa a tag "sequencia_XML_CBSMono" (324.95)
**/
static function DoSCBSMono()

	oSCBSMono := MsafNFeTag():newMsafNFeTag("sequencia_XML_CBSMono")

	ogIBSCBSMon:addElementNode(oSCBSMono)

return

/**
* Instancia o objeto que representa a tag "gCBSMonoAdRem" (324.95a) e os seus
* subgrupos gMonoPadrao (324.96), gMonoReten (324.97), gMonoRet (324.98) e
* gpBioDiferenca (324.99)
**/
static function DogCBSMonR()

	local cTax		:= "IBSCBS"
	local cAliq		:= ""
	local cNode		:= "tributo:_gIBSCBSMono:_gCBSMonoAdRem"

	ogCBSMonoAdRem := MsafNFeTag():newMsafNFeTag("gCBSMonoAdRem")

	ogMonPadrao := MsafNFeTag():newMsafNFeTag("gMonoPadrao")
	ogMonPadrao:setAttributeValue("qBCMono"		,retValTax(cTax,cAliq, oDetProd, "qBCMono"		,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("adRemCBS"	,retValTax(cTax,cAliq, oDetProd, "adRemCBS"		,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("vCBSMono"	,retValTax(cTax,cAliq, oDetProd, "vCBSMono"		,cNode+":_gMonoPadrao"))
	ogCBSMonoAdRem:addElementNode(ogMonPadrao)

	ogMonReten := MsafNFeTag():newMsafNFeTag("gMonoReten")
	ogMonReten:setAttributeValue("qBCMonoReten"	,retValTax(cTax,cAliq, oDetProd, "qBCMonoReten"	,cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("adRemCBSReten",retValTax(cTax,cAliq, oDetProd, "adRemCBSReten",cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("vCBSMonoReten",retValTax(cTax,cAliq, oDetProd, "vCBSMonoReten",cNode+":_gMonoReten"))
	ogCBSMonoAdRem:addElementNode(ogMonReten)

	ogMonRet := MsafNFeTag():newMsafNFeTag("gMonoRet")
	ogMonRet:setAttributeValue("vCBSMonoRet"	,retValTax(cTax,cAliq, oDetProd, "vCBSMonoRet"	,cNode+":_gMonoRet"))
	ogCBSMonoAdRem:addElementNode(ogMonRet)

	ogpBioDif := MsafNFeTag():newMsafNFeTag("gpBioDiferenca")
	ogpBioDif:setAttributeValue("qBCBioComb"	,retValTax(cTax,cAliq, oDetProd, "qBCBioComb"	,cNode+":_gpBioDiferenca"))
	ogpBioDif:setAttributeValue("vCBSDiferenca"	,retValTax(cTax,cAliq, oDetProd, "vCBSDiferenca",cNode+":_gpBioDiferenca"))
	ogCBSMonoAdRem:addElementNode(ogpBioDif)

	oSCBSMono:addElementNode(ogCBSMonoAdRem)

return

/**
* Instancia o objeto que representa a tag "gCBSMonoAdValorem" (324.100) e os
* seus subgrupos gMonoPadrao (324.101), gMonoReten (324.102), gMonoRet
* (324.103) e gpBioDiferenca (324.104)
**/
static function DogCBSMonV()

	local cTax		:= "IBSCBS"
	local cAliq		:= ""
	local cNode		:= "tributo:_gIBSCBSMono:_gCBSMonoAdValorem"

	ogCBSMonoAdVal := MsafNFeTag():newMsafNFeTag("gCBSMonoAdValorem")

	ogMonPadrao := MsafNFeTag():newMsafNFeTag("gMonoPadrao")
	ogMonPadrao:setAttributeValue("vBCMono"		,retValTax(cTax,cAliq, oDetProd, "vBCMono"		,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("pAliqMonoCBS",retValTax(cTax,cAliq, oDetProd, "pAliqMonoCBS"	,cNode+":_gMonoPadrao"))
	ogMonPadrao:setAttributeValue("vCBSMono"	,retValTax(cTax,cAliq, oDetProd, "vCBSMono"		,cNode+":_gMonoPadrao"))
	ogCBSMonoAdVal:addElementNode(ogMonPadrao)

	ogMonReten := MsafNFeTag():newMsafNFeTag("gMonoReten")
	ogMonReten:setAttributeValue("vBCMonoReten"	 ,retValTax(cTax,cAliq, oDetProd, "vBCMonoReten"	 ,cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("pAliqMonoReten",retValTax(cTax,cAliq, oDetProd, "pAliqMonoReten",cNode+":_gMonoReten"))
	ogMonReten:setAttributeValue("vCBSMonoReten" ,retValTax(cTax,cAliq, oDetProd, "vCBSMonoReten" ,cNode+":_gMonoReten"))
	ogCBSMonoAdVal:addElementNode(ogMonReten)

	ogMonRet := MsafNFeTag():newMsafNFeTag("gMonoRet")
	ogMonRet:setAttributeValue("vCBSMonoRet"	,retValTax(cTax,cAliq, oDetProd, "vCBSMonoRet"	,cNode+":_gMonoRet"))
	ogCBSMonoAdVal:addElementNode(ogMonRet)

	ogpBioDif := MsafNFeTag():newMsafNFeTag("gpBioDiferenca")
	ogpBioDif:setAttributeValue("qBCBioComb"	,retValTax(cTax,cAliq, oDetProd, "qBCBioComb"	,cNode+":_gpBioDiferenca"))
	ogpBioDif:setAttributeValue("vCBSDiferenca"	,retValTax(cTax,cAliq, oDetProd, "vCBSDiferenca",cNode+":_gpBioDiferenca"))
	ogCBSMonoAdVal:addElementNode(ogpBioDif)

	oSCBSMono:addElementNode(ogCBSMonoAdVal)

return
/* FIM Pablo Regis 27/11/2026 */

/**
* Instancia o objeto que representa os atributos da tag "gIBSCBSMono"
**/ 
static function DogIBCBMonAttrib()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= ""
		
	ogIBCBMonAttrib := MsafNFeTag():newMsafNFeTag("")

	ogIBCBMonAttrib:setAttributeValue("vTotIBSMonoItem",retValTax(cTax,cAliq, oDetProd, "vTotIBSMonoItem","tributo:_gIBSCBSMono"))
	ogIBCBMonAttrib:setAttributeValue("vTotCBSMonoItem",retValTax(cTax,cAliq, oDetProd, "vTotCBSMonoItem","tributo:_gIBSCBSMono"))
	
	ogIBSCBSMon:addElementNode(ogIBCBMonAttrib)
	
return

/**
* Instancia o objeto que representa a tag "gTransfCred"
**/ 
static function DogTransfCred()
	
	local cTax		:= "IBSCBS"
	local cAliq		:= ""

	ogTransfCred := MsafNFeTag():newMsafNFeTag("gTransfCred")

	ogTransfCred:setAttributeValue("vIBS",retValTax(cTax,cAliq, oDetProd, "vIBS","tributo:_gTransfCred"))
	ogTransfCred:setAttributeValue("vCBS",retValTax(cTax,cAliq, oDetProd, "vCBS","tributo:_gTransfCred"))
		
	oSeqXML:addElementNode(ogTransfCred)
	
return

/**
* Instancia o objeto que representa a tag "gCredPresIBSZFM"
*
* ALTERADO Pablo Regis 27/11/2026 - o pai era oSeqXML (sequencia_XML_IBSCBS).
* Leiaute DFe 4.19: o gCredPresIBSZFM e CG do sequencia_XML_cred_pres,
* alternativo ao gCredPresOper.
**/
static function DogCPresZF()

	local cTax			:= "IBSCBS"
	local cAliq			:= ""
	local lFormatZero 	:= .F.

	ogCredPresIBSZFM := MsafNFeTag():newMsafNFeTag("gCredPresIBSZFM")

	ogCredPresIBSZFM:setAttributeValue("tpCredPresIBSZFM",retValTax(cTax,cAliq, oDetProd, "tpCredPresIBSZFM","tributo:_gCredPresIBSZFM"),lFormatZero)
	ogCredPresIBSZFM:setAttributeValue("vCredPresIBSZFM",retValTax(cTax,cAliq, oDetProd, "vCredPresIBSZFM","tributo:_gCredPresIBSZFM"))

	oSCredPres:addElementNode(ogCredPresIBSZFM)

return

/**
* ===================================================================
* INICIO Pablo Regis 18/11/2026 - Grupos novos da Reforma Tributaria
* NT 2025.002 v1.53 e NT 2026.008 v1.01
*
* ORDEM DOS CAMPOS: segue a sequencia da NT, extraida dos 11 exemplos
* de plan/HTMLConsolidado.xml. E HIPOTESE DE TRABALHO ate o leiaute
* posicional do Mastersaf chegar (Fase 0, item 3, do plano).
* O TXT e posicional: confirmar a ordem antes de homologar.
* Ver plan/Dimensionamento_Forks_NFe_2027.md secao 3.4.
* ===================================================================
**/

/**
* Instancia o objeto que representa a tag "IS" (Imposto Seletivo)
* XML oficial: det/imposto/IS - irmao de IBSCBS, entre COFINS e IBSCBS
*
* ALTERADO Pablo Regis 27/11/2026 - conferido contra o leiaute DFe 4.19:
* o marcador IS e a posicao do grupo (324.01, depois do ISSQN) estavam certos,
* mas o grupo IS tem apenas DOIS campos diretos - CSTIS (324.02) e
* cClassTribIS (324.03). O vBCIS, pIS e vIS pertencem ao sub-bloco
* seqSeletivo (324.04), que nao existia no fonte, e junto com eles entra o
* adRemIS (324.07, ex-pISEspec), que tambem faltava.
**/
static function DoIS()

	local cTax			:= GetNewPar("ZZ_TRIBIS", "IS")
	local cAliq			:= ""
	local lFormatZero 	:= .F.

	oIS := MsafNFeTag():newMsafNFeTag(MSA_TAG_IS)

	oIS:setAttributeValue("CSTIS"		, retValTax(cTax,cAliq, oDetProd, "CSTIS"		, "tributo", lFormatZero))
	oIS:setAttributeValue("cClassTribIS", retValTax(cTax,cAliq, oDetProd, "cClassTribIS", "tributo", lFormatZero))

	oImpostos:addElementNode(oIS)

return

/**
* Instancia o objeto que representa a tag "seqSeletivo" (324.04)
*
* INICIO Pablo Regis 27/11/2026 - leiaute DFe 4.19. Bloco nomeado, unico filho
* do grupo IS. No XML os campos sao filhos diretos do IS: o seqSeletivo existe
* so no TXT, como os demais sequencia_XML.
*   324.05 vBCIS   - numerico, 15 posicoes, 2 decimais
*   324.06 pIS     - caractere, 7 posicoes, 2 a 4 decimais
*   324.07 adRemIS - numerico, 7 posicoes, 2 a 4 decimais (opcional, 0-1)
*   324.11 vIS     - numerico, 15 posicoes, 2 decimais
* FIM Pablo Regis 27/11/2026
**/
static function DoSeqSel()

	local cTax			:= GetNewPar("ZZ_TRIBIS", "IS")
	local cAliq			:= ""

	oSeqSeletivo := MsafNFeTag():newMsafNFeTag("seqSeletivo")

	oSeqSeletivo:setAttributeValue("vBCIS"	, retValTax(cTax,cAliq, oDetProd, "vBCIS"	, "tributo"))
	oSeqSeletivo:setAttributeValue("pIS"	, retValTax(cTax,cAliq, oDetProd, "pIS"		, "tributo"))
	oSeqSeletivo:setAttributeValue("adRemIS", retValTax(cTax,cAliq, oDetProd, "adRemIS"	, "tributo"))
	oSeqSeletivo:setAttributeValue("vIS"	, retValTax(cTax,cAliq, oDetProd, "vIS"		, "tributo"))

	oIS:addElementNode(oSeqSeletivo)

return

/**
* Instancia o objeto que representa a tag "gAjusteCompet" do no "IBSCBS"
* XML oficial: det/imposto/IBSCBS/gAjusteCompet - debito 03, CST 811
* Quando presente, o gIBSCBS nao pode ir (rejeicoes 1021, 1170 e 1171)
* Adiciona em oSeqXML, mesmo pai do gIBSCBS
**/
static function DogAjuComp()

	local cTax		:= "IBSCBS"
	local cAliq		:= ""

	ogAjusteCompet := MsafNFeTag():newMsafNFeTag(MSA_TAG_AJUSTCOMP)

	ogAjusteCompet:setAttributeValue("competApur",retValTax(cTax,cAliq, oDetProd, "competApur","tributo:_gAjusteCompet", .F.))
	ogAjusteCompet:setAttributeValue("vIBS",retValTax(cTax,cAliq, oDetProd, "vIBS","tributo:_gAjusteCompet"))
	ogAjusteCompet:setAttributeValue("vCBS",retValTax(cTax,cAliq, oDetProd, "vCBS","tributo:_gAjusteCompet"))

	oSeqXML:addElementNode(ogAjusteCompet)

return

/**
* Instancia o objeto que representa a tag "gEstornoCred" do no "IBSCBS"
* XML oficial: det/imposto/IBSCBS/gEstornoCred - debito 07, CST 410
* Rejeicoes 1173, 1176 e 1177
*
* ALTERADO Pablo Regis 27/11/2026 - o pai era oSeqXML (sequencia_XML_IBSCBS),
* o que punha o grupo DENTRO do wrapper. Leiaute DFe 4.19: o gEstornoCred do
* item e filho direto do IBSCBS, DEPOIS do --sequencia_XML_IBSCBS_fim--.
* Diferente do gAjusteCompet e do gTransfCred, que sao CG do wrapper e
* continuam em oSeqXML.
**/
static function DogEstCred()

	local cTax		:= "IBSCBS"
	local cAliq		:= ""

	ogEstornoCred := MsafNFeTag():newMsafNFeTag(MSA_TAG_ESTCRED)

	ogEstornoCred:setAttributeValue("vIBSEstCred",retValTax(cTax,cAliq, oDetProd, "vIBSEstCred","tributo:_gEstornoCred"))
	ogEstornoCred:setAttributeValue("vCBSEstCred",retValTax(cTax,cAliq, oDetProd, "vCBSEstCred","tributo:_gEstornoCred"))

	oIBSCBS:addElementNode(ogEstornoCred)

return

/**
* Instancia o objeto que representa a tag "ICMS_Previsto" (245b.01)
* XML oficial: det/imposto/ICMS/ICMSPrevistoPagtoAntecip - debito 06
* A partir de 01/03/2027 a ausencia gera rejeicao 1281
*
* ALTERADO Pablo Regis 18/12/2026 - pacote PACOTE_DE_CORRECAO_000000_DSERTSS1-45525
* (release 12.1.2510, nfesefaz de 10/12/2026). Analise em
* __Pablo Regis/Mastersaf_NFe/Analise_nfesefaz_DSERTSS1-45525.md, secao 3.
*
* O padrao novo mudou ONDE grava o valor:
*   antes -> <imposto><codigo>ICMS</codigo>
*              <tributo><ICMSPrevistoPagtoAntecip><vICMSPrevisto>
*   agora -> <imposto><codigo>ICMSPREVISTOPAGTOANTECIP</codigo>
*              <tributo><vICMSPrevisto>
*
* Virou imposto PROPRIO e, no item que o tem, o grupo ICMS deixa de existir. O
* leiaute DFe 4.19 confirma a semantica: o ICMS_Previsto e "alternativo aos demais
* grupos de ICMS do item". Lendo so o caminho antigo, o retValTax() nao achava o
* no e o vICMSPrevisto saia VAZIO no TXT.
*
* A leitura tenta o caminho novo e, se vier vazio, cai no antigo. O fallback existe
* porque a analise levantou duas saidas: (a) ajustar a leitura aqui ou (b) adaptar o
* nfesefaz para gravar no formato antigo. Com as duas tentativas o gerador atende as
* duas, e a escolha feita no merge do nfesefaz nao vira acoplamento silencioso.
*
* O codigo do imposto sai da sigla do Configurador de Tributos, que e cadastro e nao
* constante de fonte - dai o ZZ_TRIBPRE, no mesmo padrao do ZZ_TRIBICM.
*
* Bloco vazio: MANTIDO por decisao da DHL em 18/12/2026. O leiaute diz que bloco
* opcional nao e gerado sem conteudo, mas os blocos icms_NN do item ja saem vazios
* desde 2014 e o integrador convive com isso; suprimir so o ICMS_Previsto criaria
* dois criterios no mesmo TXT sem aval do fornecedor. Diferente do DoDfeRef(), onde
* a supressao foi decidida em 27/11/2026.
**/
static function DoICMSPrev()

	local cAliq		:= ""
	local cValPrev	:= ""

	// INICIO Pablo Regis 18/12/2026 - caminho novo do pacote DSERTSS1-45525
	cValPrev := retValTax(cRtcTaxIcmP, cAliq, oDetProd, "vICMSPrevisto", "tributo")

	if Empty(cValPrev)
		cValPrev := retValTax(cRtcTaxIcm, cAliq, oDetProd, "vICMSPrevisto", "tributo:_ICMSPrevistoPagtoAntecip")
	endIf
	// FIM Pablo Regis 18/12/2026

	oICMSPrevAnt := MsafNFeTag():newMsafNFeTag(MSA_TAG_ICMSPREV)

	oICMSPrevAnt:setAttributeValue("vICMSPrevisto", cValPrev)

	oICMS:addElementNode(oICMSPrevAnt)

return

/**
* Instancia o objeto que representa a tag "DFeReferenciado" (325i)
*
* INICIO Pablo Regis 21/11/2026 - o no pode vir como OBJETO (1 referencia) ou
* ARRAY (N referencias), conforme o nfesefaz emitir - PREMISSA-01 diz que o
* mapper apenas le o que vier, entao a resiliencia de leitura e
* responsabilidade daqui.
* FIM Pablo Regis 21/11/2026
*
* ALTERADO Pablo Regis 27/11/2026 - conferido contra o leiaute DFe 4.19:
*   - o marcador e --DFeReferenciado_ini--, nao "dfe_referenciado". A grafia
*     anterior vinha do ajuste Agility, que era a unica evidencia disponivel.
*   - a ocorrencia e 0-1, e nao 0-n: o laco emitia um bloco por referencia
*     quando o no vinha como array. Passa a emitir apenas a PRIMEIRA, e as
*     demais vao para log, porque descartar em silencio esconderia perda de
*     dado fiscal.
*   - bloco opcional vazio nao e gravado (regra geral do leiaute: "bloco nao
*     obrigatorio nao e gerado quando os campos de integracao estao vazios").
*     Antes gravava --DFeReferenciado_ini-- com chaveAcesso/nItem em branco.
**/
static function DoDfeRef()

	local nQtd  := 0
	local cTipo := ""
	local cPath := ""

	cTipo := fTypeVar("oDetProd:_DFeReferenciado")

	Do Case
		Case cTipo == "A"
			nQtd := Len(oDetProd:_DFeReferenciado)
		Case cTipo == "O"
			nQtd := 1
	EndCase

	// bloco opcional (0-1): sem referencia, nao grava nada
	If nQtd == 0
		Return
	EndIf

	If cTipo == "A"
		cPath := "oDetProd:_DFeReferenciado[1]"
	Else
		cPath := "oDetProd:_DFeReferenciado"
	EndIf

	If nQtd > 1
		FWLogMsg("WARN", , "BusinessObject", funName(), "", "01", ;
			"DFeReferenciado (325i) aceita 0-1 no leiaute DFe 4.19, mas o XML " + ;
			"trouxe " + cValToChar(nQtd) + " referencias no item. Gravada apenas " + ;
			"a primeira. Nota " + AllTrim(cNrInvoice) + "/" + AllTrim(cNrSeries), 0, 0, {})
	EndIf

	oDfe_referenciado := MsafNFeTag():newMsafNFeTag(MSA_TAG_DFEREF)
	oDfe_referenciado:setAttributeValue("chaveAcesso", validTagValue(cPath + ":_chaveAcesso:text"))
	oDfe_referenciado:setAttributeValue("nItem"      , validTagValue(cPath + ":_nItem:text"))
	oDet:addElementNode(oDfe_referenciado)

return

/*
* INICIO Pablo Regis 27/11/2026 - NT 2026.006 v1.00, Reforma Tributaria do
* Consumo: Vinculacao com a Transacao de Pagamento do DF-e.
*
* Vigencia SEFAZ: homologacao 05/10/2026, producao 03/11/2026. Os campos sao
* de carater preparatorio - nao ha exigencia de preenchimento em producao em
* 2026, e a ativacao vem com o split payment, previsto para 2027.
*
* Leiaute DFe 4.19, filho direto de nota, entre infIntermed e inf_Adic:
*
*   gPgtoVinc (398.50) [0-1]
*     gPgto (398.51) [1-99]
*       nPag        (398.52) numerico  3 posicoes
*       idTransacao (398.53) caractere 2 a 35 posicoes
*       tpMeioPgto  (398.54) numerico  2 posicoes
*       CNPJReceb   (398.55) caractere 14 posicoes
*       CNPJBasePSP (398.56) caractere 8 posicoes
*
* O CNPJReceb homonimo do grupo card nao tem relacao com este.
* O evento de Vinculacao da Transacao de Pagamento (110300) segue em analise
* pela SEFAZ e sera liberado em versao posterior do leiaute.
*/

/**
* Instancia o objeto que representa a tag "gPgtoVinc" (398.50)
**/
static function DoGPgVinc()

	ogPgtoVinc := MsafNFeTag():newMsafNFeTag("gPgtoVinc")

	oNota:addElementNode(ogPgtoVinc)

return

/**
* Instancia os objetos que representam a tag "gPgto" (398.51), ocorrencia
* 1-99 no leiaute.
*
* Le o no pelo retArrayAttribute(), que devolve array vazio quando o no nao
* existe no XML - mesmo padrao do DoDetProd() com o "infNfe:_det". Nao usa o
* fTypeVar() aqui: ele resolve via Type(), que avalia expressao AdvPL, e
* "infNfe:..." e caminho do oXmlUtil, nao variavel em escopo. O no de cada
* ocorrencia precisa ir para uma variavel para o validTagValue() poder
* macro-substituir.
**/
static function DoGPgto()

	local nI    := 0
	local aPgto := retArrayAttribute("infNfe:_gPgtoVinc:_gPgto")

	private oPgtoNode := nil

	// bloco opcional: sem transacao vinculada, nao grava o gPgto
	If Len(aPgto) == 0
		Return
	EndIf

	For nI := 1 To Len(aPgto)
		oPgtoNode := aPgto[nI]
		ogPgto := MsafNFeTag():newMsafNFeTag("gPgto")
		ogPgto:setAttributeValue("nPag"       , validTagValue("oPgtoNode:_nPag:text"))
		ogPgto:setAttributeValue("idTransacao", validTagValue("oPgtoNode:_idTransacao:text"))
		ogPgto:setAttributeValue("tpMeioPgto" , validTagValue("oPgtoNode:_tpMeioPgto:text"))
		ogPgto:setAttributeValue("CNPJReceb"  , validTagValue("oPgtoNode:_CNPJReceb:text"))
		ogPgto:setAttributeValue("CNPJBasePSP", validTagValue("oPgtoNode:_CNPJBasePSP:text"))
		ogPgtoVinc:addElementNode(ogPgto)
	Next nI

return
/* FIM Pablo Regis 27/11/2026 */


/**
* Instancia o objeto que representa a tag "sequencia_XML_liq"
*
* INICIO Pablo Regis 22/11/2026 - leiaute ONESOURCE DFe 4.19, posicao 110.01.
* Bloco NOMEADO, ULTIMO elemento do grupo prod, imediatamente antes do
* --prod_fim--. No XML a sequencia sai entre vProd e cEANTrib, mas no TXT
* vai no fim do bloco: o fornecedor posiciona campo novo sempre ao final,
* "para evitar impacto em integracoes ja existentes".
*   110.02 vUnComLiq - numerico, 21 posicoes, 0 a 10 decimais
*   110.03 vProdLiq  - numerico, 15 posicoes, 2 decimais
* FIM Pablo Regis 22/11/2026
**/
static function DoSeqLiq()

	oSeqXmlLiq := MsafNFeTag():newMsafNFeTag(MSA_TAG_SEQLIQ)

	oSeqXmlLiq:setAttributeValue("vUnComLiq", validTagValue("oDetProd:_prod:_vUnComLiq:text"))
	oSeqXmlLiq:setAttributeValue("vProdLiq" , validTagValue("oDetProd:_prod:_vProdLiq:text"))

	oProd:addElementNode(oSeqXmlLiq)

return

/**
* Instancia o objeto que representa o atributo "vProdLiqTot" da tag "total"
* XML oficial: total/vProdLiqTot - ANTES do ICMSTot
* Rejeicoes 1282 e 1283
*
* ALTERADO Pablo Regis 27/11/2026 - era tag NOMEADA, gravava os marcadores
* --vProdLiqTot_ini--/--vProdLiqTot_fim-- que o leiaute NAO preve. O 326a e
* CAMPO do grupo total (tabela "Continuacao dos campos de total", logo apos o
* vNFTot 355.30), portanto 1 linha e nao 3. Mesmo padrao do DovNFTot().
**/
static function DovProdLiq()

	ovProdLiqTot := MsafNFeTag():newMsafNFeTag("")

	ovProdLiqTot:setAttributeValue("vProdLiqTot",retValueAttribute("infNfe:_total:_vProdLiqTot:text"))

	oTotal:addElementNode(ovProdLiqTot)

return

/**
* Instancia o objeto que representa a tag "ISTot" do no "total"
* XML oficial: total/ISTot - depois do ICMSTot e antes do IBSCBSTot
* Obrigatorio quando algum item tem IS (rejeicao 1117)
**/
static function DoISTot()

	oISTot := MsafNFeTag():newMsafNFeTag(MSA_TAG_ISTOT)

	oISTot:setAttributeValue("vIS",retValueAttribute("infNfe:_total:_ISTot:_vIS:text"))

	oTotal:addElementNode(oISTot)

return

/**
* FIM Pablo Regis 18/11/2026 - Grupos novos da Reforma Tributaria
**/


/**
* Instancia o objeto que representa a tag "IBSCBSTot"
**/ 
static function DoIBSCBSTot()
	
	local aItens		:= retArrayAtribute("infNfe:_det")
	local nI			:= 0
	local nJ			:= 0
	local nvBCIBSCBS	:= 0
	local cCstgXml 		:= GetNewPar("MV_CSTGXML", "000/200/210/220/510/550/830/222")
	local oUtils		:= IpUtilsObject():newIpUtilsObject()
	local lIBSCBS		:= .f.
		
	for nI := 1 to Len(aItens)
		oDetNfe := aItens[nI]
		if fTypeVar("oDetNfe:_imposto") == "A"
			for nJ := 1 to len(oDetNfe:_imposto)
				if fTypeVar("oDetNfe:_imposto["+cValToChar(nJ)+"]:_codigo") == "O"
					if allTrim(oDetNfe:_imposto[nJ]:_codigo:text) $ "IBSCBS"
						lIBSCBS := .t.
						if fTypeVar("oDetNfe:_imposto["+cValToChar(nJ)+"]:_Tributo:_CST") == "O"
							if allTrim(oDetNfe:_imposto[nJ]:_Tributo:_CST:text) $ cCstgXml
								if fTypeVar("oDetNfe:_imposto["+cValToChar(nJ)+"]:_Tributo:_gIBSCBS:_vBC") = "O"
									nvBCIBSCBS += val(oDetNfe:_imposto[nJ]:_Tributo:_gIBSCBS:_vBC:text)
								endIf
							endIf
						endIf
					endIf
				endIf
			next nJ
		elseIf fTypeVar("oDetNfe:_imposto") == "O"
			if fTypeVar("oDetNfe:_imposto:_codigo") == "O"
				if allTrim(oDetNfe:_imposto:_codigo:text) $ "IBSCBS"
					lIBSCBS := .t.
					if fTypeVar("oDetNfe:_imposto:_Tributo:_CST") == "O"
						if allTrim(oDetNfe:_imposto:_Tributo:_CST:text) $ cCstgXml
							// INICIO Pablo Regis 18/11/2026 - Correcao de erro existente: havia dois pontos
							// duplicados em "_Tributo::_gIBSCBS". O fTypeVar nunca retornava "O" e a base do
							// item com um unico imposto ficava fora da soma do vBCIBSCBS
							if fTypeVar("oDetNfe:_imposto:_Tributo:_gIBSCBS:_vBC") = "O"
								nvBCIBSCBS += val(oDetNfe:_imposto:_Tributo:_gIBSCBS:_vBC:text)
							endif
							// FIM Pablo Regis 18/11/2026
						endIf
					endIf
				endIf
			endif
		endIf
	next nI

	oIBSCBSTot := MsafNFeTag():newMsafNFeTag("IBSCBSTot")

	if lRefTribCo .and. lIBSCBS
		//oIBSCBSTot:setAttributeValue("vBCIBSCBS", retValueAttribute("infNfe:_total:_IBSCBSTot:_vBCIBSCBS:text"), lFormatZero)
		oIBSCBSTot:setAttributeValue("vBCIBSCBS",oUtils:strAnyType(nvBCIBSCBS, "@R 999999999999.99"))
	else
		oIBSCBSTot:setAttributeValue("vBCIBSCBS",EMPTY_VALUE)
	endIf

	oTotal:addElementNode(oIBSCBSTot)

return

/**
* Instancia o objeto que representa a tag "gIBS_Tot"
**/ 
static function DogIBSTot()
	
	ogIBSTot := MsafNFeTag():newMsafNFeTag("gIBS_Tot")

	oIBSCBSTot:addElementNode(ogIBSTot)
	
return

/**
* Instancia o objeto que representa a tag "gIBSUF_Tot"
**/ 
static function DogIBSUFTot()
	
	local lFormatZero := .T.

	ogIBSUFTot := MsafNFeTag():newMsafNFeTag("gIBSUF_Tot")

	ogIBSUFTot:setAttributeValue("vDif", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_gIBSUF:_vDif:text"), lFormatZero)
	ogIBSUFTot:setAttributeValue("vDevTrib", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_gIBSUF:_vDevTrib:text"), lFormatZero)
	ogIBSUFTot:setAttributeValue("vIBSUF", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_gIBSUF:_vIBSUF:text"), lFormatZero)

	ogIBSTot:addElementNode(ogIBSUFTot)

return

/**
* Instancia o objeto que representa a tag "gIBSMun_Tot"
**/ 
static function DogIBSMuTot()
	
	local lFormatZero := .T.

	ogIBSMuTot := MsafNFeTag():newMsafNFeTag("gIBSMun_Tot")

	ogIBSMuTot:setAttributeValue("vDif", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_gIBSMun:_vDif:text"), lFormatZero)
	ogIBSMuTot:setAttributeValue("vDevTrib", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_gIBSMun:_vDevTrib:text"), lFormatZero)
	ogIBSMuTot:setAttributeValue("vIBSMun", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_gIBSMun:_vIBSMun:text"), lFormatZero)

	ogIBSTot:addElementNode(ogIBSMuTot)

return

/**
* Instancia o objeto que representa os atributos da tag "gIBS_Tot"
**/ 
static function DogIBSTotAttrib()
	
	local lFormatZero := .T.

	ogIBSTotAttrib := MsafNFeTag():newMsafNFeTag("")

	ogIBSTotAttrib:setAttributeValue("vIBS", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_vIBS:text"), lFormatZero)
	// INICIO Pablo Regis 18/11/2026 - Correcao de erro existente: nome do atributo estava
	// "vCresPres". Nao afeta o TXT, que e posicional, mas divergia do equivalente no gCBS
	ogIBSTotAttrib:setAttributeValue("vCredPres", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_vCredPres:text"), lFormatZero)
	// FIM Pablo Regis 18/11/2026
	ogIBSTotAttrib:setAttributeValue("vCredPresCondSus", retValueAttribute("infNfe:_total:_IBSCBSTot:_gIBS:_vCredPresCondSus:text"), lFormatZero)

	ogIBSTot:addElementNode(ogIBSTotAttrib)
	
return

/**
* Instancia o objeto que representa a tag "gCBS_Tot"
**/ 
static function DogCBSTot()
	
	local lFormatZero := .T.

	ogCBSTot := MsafNFeTag():newMsafNFeTag("gCBS_Tot")

	ogCBSTot:setAttributeValue("vDif", retValueAttribute("infNfe:_total:_IBSCBSTot:_gCBS:_vDif:text"), lFormatZero)
	ogCBSTot:setAttributeValue("vDevTrib", retValueAttribute("infNfe:_total:_IBSCBSTot:_gCBS:_vDevTrib:text"), lFormatZero)
	ogCBSTot:setAttributeValue("vCBS", retValueAttribute("infNfe:_total:_IBSCBSTot:_gCBS:_vCBS:text"), lFormatZero)
	ogCBSTot:setAttributeValue("vCredPres", retValueAttribute("infNfe:_total:_IBSCBSTot:_gCBS:_vCredPres:text"), lFormatZero)
	ogCBSTot:setAttributeValue("vCredPresCondSus", retValueAttribute("infNfe:_total:_IBSCBSTot:_gCBS:_vCredPresCondSus:text"), lFormatZero)
	
	oIBSCBSTot:addElementNode(ogCBSTot)
	
return

/**
* Instancia o objeto que representa a tag "gMono_Tot"
**/ 
static function DogMonTot()
	
	local lFormatZero := .T.

	ogMonTot := MsafNFeTag():newMsafNFeTag("gMono_Tot")

	ogMonTot:setAttributeValue("vIBSMono", retValueAttribute("infNfe:_total:_IBSCBSTot:_gMono:_vIBSMono:text"), lFormatZero)
	ogMonTot:setAttributeValue("vCBSMono", retValueAttribute("infNfe:_total:_IBSCBSTot:_gMono:_vCBSMono:text"), lFormatZero)
	ogMonTot:setAttributeValue("vIBSMonoReten", retValueAttribute("infNfe:_total:_IBSCBSTot:_gMono:_vIBSMonoReten:text"), lFormatZero)
	ogMonTot:setAttributeValue("vCBSMonoReten", retValueAttribute("infNfe:_total:_IBSCBSTot:_gMono:_vCBSMonoReten:text"), lFormatZero)
	ogMonTot:setAttributeValue("vIBSMonoRet", retValueAttribute("infNfe:_total:_IBSCBSTot:_gMono:_vIBSMonoRet:text"), lFormatZero)
	ogMonTot:setAttributeValue("vCBSMonoRet", retValueAttribute("infNfe:_total:_IBSCBSTot:_gMono:_vCBSMonoRet:text"), lFormatZero)
	
	oIBSCBSTot:addElementNode(ogMonTot)
	
return

/**
* Instancia o objeto que representa a tag "gEstornoCred" do no "IBSCBSTot"
*
* INICIO Pablo Regis 22/11/2026 - leiaute ONESOURCE DFe 4.19, posicao 355.29e.
* O gEstornoCred existe em DOIS niveis: item (324116) e total (355.29e).
* No total fica dentro do IBSCBSTot, logo apos o gMono_Tot.
*   355.29f vIBSEstCred - numerico, 15 posicoes, 2 decimais
*   355.29g vCBSEstCred - numerico, 15 posicoes, 2 decimais
* FIM Pablo Regis 22/11/2026
**/
static function DogEstCTot()

	local lFormatZero := .T.

	ogEstCredTot := MsafNFeTag():newMsafNFeTag(MSA_TAG_ESTCRED)

	ogEstCredTot:setAttributeValue("vIBSEstCred", retValueAttribute("infNfe:_total:_IBSCBSTot:_gEstornoCred:_vIBSEstCred:text"), lFormatZero)
	ogEstCredTot:setAttributeValue("vCBSEstCred", retValueAttribute("infNfe:_total:_IBSCBSTot:_gEstornoCred:_vCBSEstCred:text"), lFormatZero)

	oIBSCBSTot:addElementNode(ogEstCredTot)

return

/**
* Instancia o objeto que representa o atributo "vNFTot" da tag "total"
**/ 
static function DovNFTot()

	Local lFormatZero 	:= .T.
	Local nIbsCbs 		:= 0
	Local ni			:= 0
	Local aDetXml	:= {}
	Local nNfTotal 		:= val(retValueAttribute("infNfe:_total:_vNFTot:text", lFormatZero))
	local oUtils	  	:= IpUtilsObject():newIpUtilsObject()
	
	nIbsCbs := val(getNVOutros())	
	
	ovNFTot := MsafNFeTag():newMsafNFeTag("")

	If !lRtcSZB
		
		aDetXml 	:= retArrayAtribute("infNfe:_det")
		For ni := 1 To Len( aDetXml )
			nIbsCbs 	+= RtcIbsCbsXml(aDetXml[ni])
		Next

	EndIf

	If  nIbsCbs   > 0
		ovNFTot:setAttributeValue("vNFTot", oUtils:strAnyType(nNfTotal + nIbsCbs, "@R 999999999999.99") )
	Else
		ovNFTot:setAttributeValue("vNFTot", retValueAttribute("infNfe:_total:_vNFTot:text"), lFormatZero)
	EndIf	
	
	oTotal:addElementNode(ovNFTot)

return

/**
 * Instancia o objeto que representa a tag "icms_02"
 */ 
static function DoIcms02()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "02"
	
	oIcms_02 := MsafNFeTag():newMsafNFeTag("icms_02")

	oIcms_02:setAttributeValue("orig"		,retValTax(cTax, cAliq, oDetProd, "orig"		, "cpl"		, lFormatZero	))
	oIcms_02:setAttributeValue("CST"		,retValTax(cTax, cAliq, oDetProd, "CST"			, "tributo"	, lFormatZero	))
	oIcms_02:setAttributeValue("qBCMono"	,retValTax(cTax, cAliq, oDetProd, "qBCMono"		, "tributo"					)) 
	oIcms_02:setAttributeValue("adRemICMS"	,retValTax(cTax, cAliq, oDetProd, "adRemICMS"	, "tributo"					))
	oIcms_02:setAttributeValue("vICMSMono"	,retValTax(cTax, cAliq, oDetProd, "vICMSMono"	, "tributo"					))		
	
	oICMS:addElementNode(oIcms_02)

return

/**
* Instancia o objeto que representa a tag "icms_15"
**/ 
static function DoIcms15()
	
	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "15"
	
	oIcms_15 := MsafNFeTag():newMsafNFeTag("icms_15")

	oIcms_15:setAttributeValue("orig"			,retValTax(cTax, cAliq, oDetProd, "orig"			, "cpl", 	lFormatZero	))
	oIcms_15:setAttributeValue("CST"			,retValTax(cTax, cAliq, oDetProd, "CST"				, "tributo",lFormatZero	))
	oIcms_15:setAttributeValue("qBCMono"		,retValTax(cTax, cAliq, oDetProd, "qBCMono"			, "tributo"				)) 
	oIcms_15:setAttributeValue("adRemICMS"		,retValTax(cTax, cAliq, oDetProd, "adRemICMS"		, "tributo"				))
	oIcms_15:setAttributeValue("vICMSMono"		,retValTax(cTax, cAliq, oDetProd, "vICMSMono"		, "tributo"				))
	oIcms_15:setAttributeValue("qBCMonoReten"	,retValTax(cTax, cAliq, oDetProd, "qBCMonoReten"	, "tributo"				))		
	oIcms_15:setAttributeValue("adRemICMSReten"	,retValTax(cTax, cAliq, oDetProd, "adRemICMSReten"	, "tributo"				))		
	oIcms_15:setAttributeValue("vICMSMonoReten"	,retValTax(cTax, cAliq, oDetProd, "vICMSMonoReten"	, "tributo"				))		
	
	oICMS:addElementNode(oIcms_15)

return                 

/**
* Instancia o objeto que representa a tag "sequencia_XML" do nó "icms_15"
*/ 
static function DoSICM15() 

	local lFormatZero := .F.
	local cTax		  := "ICMS"
	local cAliq		  := "15"
	
	oSeqXML := MsafNFeTag():newMsafNFeTag("sequencia_XML")
	
	oSeqXML:setAttributeValue("pRedAdRem"	,retValTax(cTax, cAliq, oDetProd, "pRedAdRem"	, "tributo"					))
	oSeqXML:setAttributeValue("motRedAdRem"	,retValTax(cTax, cAliq, oDetProd, "motRedAdRem"	, "tributo"	,lFormatZero	))
	
	oIcms_15:addElementNode(oSeqXML)
	
return

/**
* Monta o grupo de campos "nfReferenciada" para cada Documento Fiscal referenciado
*/ 
static function DoAllRef()

	local nI			:= 0
	local aAttribute	:= {}
	local cTpAmb		:= allTrim(GetNewPar("ZZ_TPAMB", "2"))
	local cChvRef 		:= allTrim(GetNewPar("ZZ_RFNFHOM", ""))
	local lEmptyRef		:= .t.
	
	//refNFe
	aAttribute	:= retArrayAttribute("infnfe:_ide:_NFref:_refNFe")
	if !isEmpty(aAttribute)
		for nI := 1 to len(aAttribute)
			DoNfReferenciada(aAttribute[nI],cTpAmb,cChvRef)
			DoRefNFe(aAttribute[nI])
			DoRefNFP()
			DoRefCTeAttrib()
			DoRefECF()
			if (cTpAmb == "2" /*Homologação*/ .and. !empty(cChvRef))
				exit
			endIf
		next nI
		lEmptyRef := .f.
	endIf
	
	//refNFP
	aAttribute	:= retArrayAttribute("infnfe:_ide:_NFref:_refNFP")
	if !isEmpty(aAttribute)
		for nI := 1 to len(aAttribute)
			DoNfReferenciada()
			DoRefNFe()
			DoRefNFP(aAttribute[nI])
			DoRefCTeAttrib()
			DoRefECF()
		next nI
		lEmptyRef := .f.
	endIf

	//refCTe
	aAttribute	:= retArrayAttribute("infnfe:_ide:_NFref:_refCTe")
	if !isEmpty(aAttribute)
		for nI := 1 to len(aAttribute)
			DoNfReferenciada()
			DoRefNFe()
			DoRefNFP()
			DoRefCTeAttrib(aAttribute[nI])
			DoRefECF()
		next nI
		lEmptyRef := .f.
	endIf

	//refECF
	aAttribute	:= retArrayAttribute("infnfe:_ide:_NFref:_refECF")
	if !isEmpty(aAttribute)
		for nI := 1 to len(aAttribute)
			DoNfReferenciada()
			DoRefNFe()
			DoRefNFP()
			DoRefCTeAttrib()
			DoRefECF(aAttribute[nI])
		next nI
		lEmptyRef := .f.
	endIf

	if lEmptyRef
		DoNfReferenciada()
		DoRefNFe()
		DoRefNFP()
		DoRefCTeAttrib()
		DoRefECF()
	endIf

return

/**
* Instancia o objeto que representa a tag "nfReferenciada"
*/ 
static function DoNfReferenciada(oAttribute,cTpAmb,cChvRef)

	default oAttribute	:= nil
	default cTpAmb		:= ""
	default cChvRef		:= ""
		
	oNfReferenciada := MsafNFeTag():newMsafNFeTag("nfReferenciada")	
	
	if oAttribute == nil
		oNfReferenciada:setAttributeValue("RefNFe",		EMPTY_VALUE)
		oNfReferenciada:setAttributeValue("RefNFeSig",	EMPTY_VALUE)
	else
		if cTpAmb == "1" //Produção
			oNfReferenciada:setAttributeValue("RefNFe",oAttribute:text, .T.)
			oNfReferenciada:setAttributeValue("RefNFeSig",Replicate("0",44), .T.)
		else 	
			if empty(cChvRef)
				oNfReferenciada:setAttributeValue("RefNFe",oAttribute:text, .T.)
				oNfReferenciada:setAttributeValue("RefNFeSig",Replicate("0",44), .T.)				
			else
				oNfReferenciada:setAttributeValue("RefNFe",cChvRef)
				oNfReferenciada:setAttributeValue("RefNFeSig",Replicate("0",44), .T.)
			endIf
		endif
	endIf
	
	oIde:addElementNode(oNfReferenciada)

return

/**
* Instancia o objeto que representa a tag "ref_NFe"
*/ 
static function DoRefNFe(oAttribute)
	
	default oAttribute	:= nil

	oRef_NFe := MsafNFeTag():newMsafNFeTag("ref_NFe")
	
	if oAttribute == nil
		oRef_NFe:setAttributeValue("cUF"	,EMPTY_VALUE	)
		oRef_NFe:setAttributeValue("AAMM"	,EMPTY_VALUE	)
		oRef_NFe:setAttributeValue("CNPJ"	,EMPTY_VALUE	)
		oRef_NFe:setAttributeValue("Mod"	,EMPTY_VALUE	)
		oRef_NFe:setAttributeValue("serie"	,EMPTY_VALUE	)
		oRef_NFe:setAttributeValue("nNF"	,EMPTY_VALUE	)
	else
		oRef_NFe:setAttributeValue("cUF"	,iif(AttIsMemberOf(oAttribute,"_cUF")	,oAttribute:_cUF:text,		EMPTY_VALUE)	)
		oRef_NFe:setAttributeValue("AAMM"	,iif(AttIsMemberOf(oAttribute,"_AAMM")	,oAttribute:_AAMM:text,		EMPTY_VALUE)	)
		oRef_NFe:setAttributeValue("CNPJ"	,iif(AttIsMemberOf(oAttribute,"_CNPJ")	,oAttribute:_CNPJ:text,		EMPTY_VALUE)	)
		oRef_NFe:setAttributeValue("Mod"	,iif(AttIsMemberOf(oAttribute,"_Mod")	,oAttribute:_Mod:text:text,	EMPTY_VALUE)	)
		oRef_NFe:setAttributeValue("serie"	,iif(AttIsMemberOf(oAttribute,"_serie")	,oAttribute:_serie:text,	EMPTY_VALUE)	)
		oRef_NFe:setAttributeValue("nNF"	,iif(AttIsMemberOf(oAttribute,"_nNF")	,oAttribute:_nNF:text,		EMPTY_VALUE)	)
	endIf
	
	oNfReferenciada:addElementNode(oRef_NFe)

return

/**
* Instancia o objeto que representa a tag "ref_NFP"
*/ 
static function DoRefNFP(oAttribute)
	
	default oAttribute	:= nil
	
	oRef_NFP := MsafNFeTag():newMsafNFeTag("ref_NFP")
	
	if oAttribute == nil
		oRef_NFP:setAttributeValue("cUF"	,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("AAMM"	,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("CNPJ"	,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("CPF"	,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("IE"		,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("mod"	,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("serie"	,EMPTY_VALUE	)
		oRef_NFP:setAttributeValue("nNF"	,EMPTY_VALUE	)
	else
		oRef_NFP:setAttributeValue("cUF"	,iif(AttIsMemberOf(oAttribute,"_cUF")	,oAttribute:_cUF:text,		EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("AAMM"	,iif(AttIsMemberOf(oAttribute,"_AAMM")	,oAttribute:_AAMM:text,		EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("CNPJ"	,iif(AttIsMemberOf(oAttribute,"_CNPJ")	,oAttribute:_CNPJ:text,		EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("CPF"	,iif(AttIsMemberOf(oAttribute,"_CPF")	,oAttribute:_CPF:text:text,	EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("IE"		,iif(AttIsMemberOf(oAttribute,"_IE")	,oAttribute:_IE:text,		EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("mod"	,iif(AttIsMemberOf(oAttribute,"_Mod")	,oAttribute:_Mod:text:text,	EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("serie"	,iif(AttIsMemberOf(oAttribute,"_serie")	,oAttribute:_serie:text,	EMPTY_VALUE)	)
		oRef_NFP:setAttributeValue("nNF"	,iif(AttIsMemberOf(oAttribute,"_nNF")	,oAttribute:_nNF:text,		EMPTY_VALUE)	)
	endIf
		
	oNfReferenciada:addElementNode(oRef_NFP)

return

/**
* Instancia o objeto que representa o atributo "refCTe"
*/ 
static function DoRefCTeAttrib(oAttribute)

	default oAttribute	:= nil
	
	oRefCTe := MsafNFeTag():newMsafNFeTag("")
	
	if oAttribute == nil
		oRefCTe:setAttributeValue("refCTe",EMPTY_VALUE)
	else
		oRefCTe:setAttributeValue("refCTe",oAttribute:text)
	endIf
		
	oNfReferenciada:addElementNode(oRefCTe)

return

/**
* Instancia o objeto que representa a tag "ref_ECF"
*/ 
static function DoRefECF(oAttribute)
	
	default oAttribute	:= nil
	
	oRef_ECF := MsafNFeTag():newMsafNFeTag("ref_ECF")
	
	if oAttribute == nil
		oRef_ECF:setAttributeValue("mod"	,EMPTY_VALUE	)
		oRef_ECF:setAttributeValue("nECF"	,EMPTY_VALUE	)
		oRef_ECF:setAttributeValue("nCOO"	,EMPTY_VALUE	)
	else
		oRef_ECF:setAttributeValue("mod"	,iif(AttIsMemberOf(oAttribute,"_mod")	,oAttribute:_mod:text,		EMPTY_VALUE)	)
		oRef_ECF:setAttributeValue("nECF"	,iif(AttIsMemberOf(oAttribute,"_nECF")	,oAttribute:_nECF:text,		EMPTY_VALUE)	)
		oRef_ECF:setAttributeValue("nCOO"	,iif(AttIsMemberOf(oAttribute,"_nCOO")	,oAttribute:_nCOO:text,		EMPTY_VALUE)	)
	endIf
	
	oNfReferenciada:addElementNode(oRef_ECF)

return

/*/{Protheus.doc} DoAllRefDet
Monta o grupo "nfReferenciada" (29x.1) do cabecalho a partir das referencias que
o XmlNfeSef gravou no ITEM, em <det><DFeReferenciado><chaveAcesso>.

INICIO Pablo Regis 02/12/2026 - o bloco --DFeReferenciado_ini-- (325i) do item
foi desligado em 01/12/2026 a pedido da Daniela (DoDetProd, gate "lRefTribCo
.And. .F."). Com ele desligado a chave da nota de origem deixou de chegar ao
TXT: nesses casos o nfesefaz NAO gera <ide><NFRef> - a geracao do cabecalho e
bloqueada no nfesefaz.prw quando cTpNota == '4' com a NT 2025.002 vigente - e o
DoAllRef(), que so le infnfe:_ide:_NFref, cai no lEmptyRef e grava um
--nfReferenciada_ini-- em branco.

Esta funcao substitui o DoAllRef() na MountTags e NAO altera nenhuma funcao
existente:
  - XML com <ide><NFRef>  : delega ao DoAllRef(), saida identica a de hoje;
  - XML sem <ide><NFRef> e com DFeReferenciado no item: grava um grupo
    nfReferenciada por chave distinta, com os sub-blocos ref_NFe, ref_NFP,
    refCTe e ref_ECF vazios, montados pelas proprias DoRefNFe(), DoRefNFP(),
    DoRefCTeAttrib() e DoRefECF(), exatamente como o DoAllRef ja faz;
  - XML sem referencia alguma: delega ao DoAllRef() (bloco vazio, como hoje).

RefNFe e RefNFeSig seguem o DoNfReferenciada, sem mudanca de regra: chave no
RefNFe e Replicate("0",44) no RefNFeSig, inclusive a troca pela chave fixa de
homologacao (ZZ_TPAMB == "2" com ZZ_RFNFHOM preenchido).

O no <DFeReferenciado> pode vir como OBJETO (devolucao: 1 por item) ou ARRAY
(notas de ajuste), e o <chaveAcesso> tambem pode vir repetido DENTRO de um
mesmo <DFeReferenciado>, porque o GetTagRef() do nfesefaz abre a tag uma vez e
repete a chave no laco da DKN. Os dois niveis sao tratados.

MV_REFDET = .F. devolve a saida ao comportamento anterior sem recompilar.
FIM Pablo Regis 02/12/2026

@type function
@author Pablo Regis
@since 02/12/2026
@return nil
/*/
static function DoAllRefDet()

	local aDet		:= {}
	local aChaves	:= {}
	local nI		:= 0
	local nJ		:= 0
	local nK		:= 0
	local nQtdRef	:= 0
	local nQtdChv	:= 0
	local cPathRef	:= ""
	local cPathChv	:= ""
	local cChave	:= ""
	local cTpAmb	:= allTrim(GetNewPar("ZZ_TPAMB", "2"))
	local cChvRef	:= allTrim(GetNewPar("ZZ_RFNFHOM", ""))
	local xRefDet	:= GetNewPar("MV_REFDET", .T.)
	local lRefDet	:= .T.
	local lChvHom	:= .F.

	private oDetNfe	:= nil

	// Defesa de tipo: o X6_TIPO do parametro pode estar cadastrado como caractere.
	Do Case
		Case ValType(xRefDet) == "L"
			lRefDet := xRefDet
		Case ValType(xRefDet) == "C"
			lRefDet := allTrim(upper(xRefDet)) $ "T|.T.|S|1"
	EndCase

	lChvHom := (cTpAmb == "2" /*Homologacao*/ .and. !empty(cChvRef))

	// Recurso desligado, ou cabecalho ja referenciado pelo proprio XML: nada muda.
	if !lRefDet .or. oXmlUtil:existNode("infnfe:_ide:_NFref")
		DoAllRef()
		return
	endIf

	aDet := retArrayAttribute("infNfe:_det")

	for nI := 1 to len(aDet)

		oDetNfe := aDet[nI]
		nQtdRef := 0

		Do Case
			Case fTypeVar("oDetNfe:_DFeReferenciado") == "A"
				nQtdRef := len(oDetNfe:_DFeReferenciado)
			Case fTypeVar("oDetNfe:_DFeReferenciado") == "O"
				nQtdRef := 1
		EndCase

		for nJ := 1 to nQtdRef

			if fTypeVar("oDetNfe:_DFeReferenciado") == "A"
				cPathRef := "oDetNfe:_DFeReferenciado[" + cValToChar(nJ) + "]"
			else
				cPathRef := "oDetNfe:_DFeReferenciado"
			endIf

			nQtdChv := 0

			Do Case
				Case fTypeVar(cPathRef + ":_chaveAcesso") == "A"
					nQtdChv := len(&(cPathRef + ":_chaveAcesso"))
				Case fTypeVar(cPathRef + ":_chaveAcesso") == "O"
					nQtdChv := 1
			EndCase

			for nK := 1 to nQtdChv

				if fTypeVar(cPathRef + ":_chaveAcesso") == "A"
					cPathChv := cPathRef + ":_chaveAcesso[" + cValToChar(nK) + "]"
				else
					cPathChv := cPathRef + ":_chaveAcesso"
				endIf

				cChave := allTrim(validTagValue(cPathChv + ":text"))

				// Itens diferentes costumam apontar para a mesma NF de origem.
				if empty(cChave) .or. aScan(aChaves, {|x| x == cChave}) > 0
					loop
				endIf

				aAdd(aChaves, cChave)

			next nK
		next nJ
	next nI

	// Nenhuma referencia no item: comportamento de hoje, bloco vazio.
	if len(aChaves) == 0
		DoAllRef()
		return
	endIf

	if len(aChaves) > 999
		FWLogMsg("WARN", , "BusinessObject", funName(), "", "01", ;
			"nfReferenciada (29x.1) aceita 0-999 ocorrencias no leiaute DFe 4.19, " + ;
			"mas os itens trouxeram " + cValToChar(len(aChaves)) + " chaves distintas. " + ;
			"Gravadas as 999 primeiras. Nota " + AllTrim(cNrInvoice) + "/" + ;
			AllTrim(cNrSeries), 0, 0, {})
		aSize(aChaves, 999)
	endIf

	for nI := 1 to len(aChaves)

		oNfReferenciada := MsafNFeTag():newMsafNFeTag("nfReferenciada")

		if lChvHom
			oNfReferenciada:setAttributeValue("RefNFe", cChvRef)
		else
			oNfReferenciada:setAttributeValue("RefNFe", aChaves[nI], .T.)
		endIf
		oNfReferenciada:setAttributeValue("RefNFeSig", Replicate("0",44), .T.)

		oIde:addElementNode(oNfReferenciada)

		DoRefNFe()
		DoRefNFP()
		DoRefCTeAttrib()
		DoRefECF()

		if lChvHom
			exit
		endIf

	next nI

return




/*/{Protheus.doc} getVOutroItem
Retorna o valor da tag vOutro do item (prod) posicionado em oDetProd: valor do XML
acrescido do total de IBS + CBS do item. A ORIGEM do IBS/CBS depende da filial:

  FwUnitBusiness() == DHL_BUSINESSUNIT_AG2 -> SZA/SZB (IP_040 enviado pelo SAP),
  lido de aRtcIbsCbs (carregado uma unica vez por RcoIbsCbs). Item do XML x SZB:
  cProd = ZB_ITEM e nItem = ZB_LINITEM (mesma chave do getPOCustomer).

  Demais filiais -> tags do proprio XML (vIBSUF + vIBSMun + vCBS do imposto de
  codigo IBSCBS do item), via RtcIbsCbsXml. Essas filiais nao recebem o IP_040.

Com lTotalItens = .T. devolve a soma de todos os itens da nota, usada no vOutro do
icms_Tot (getNVOutros). Nesse modo o oDetProd chega nulo e o acumulado parte de zero:
o total soma apenas o IBS/CBS, sem o vOutro proprio de cada item (comportamento
preexistente, mantido de proposito nas duas origens).

Sem IBS/CBS para o item (ou antes de MV_RTC55 / ZZ_RCOVOUT = .F.) devolve o valor do XML.

@type function
@author Wellington Santana
@since 07/12/2026
@history 15/12/2026, Pablo Regis, Caminho alternativo lendo IBS/CBS das tags do XML
                                  para filiais diferentes da AG2
@param lTotalItens, logical, .T. soma o IBS/CBS de todos os itens da nota
@return character, Valor da tag vOutro do item
/*/
static function getVOutroItem(lTotalItens)

	local cVOutro	:= validTagValue("oDetProd:_prod:_vOutro:text")
	local cChave	:= ""
	local nPos		:= 0
	Local ni		:= 0

	Default lTotalItens := .F.
	
		// INICIO Pablo Regis 15/12/2026 - dois caminhos para o IBS/CBS do vOutro.
		// O gate de vigencia (lRefTribCo) e o parametro ZZ_RCOVOUT (lRtcVOutro)
		// continuam valendo para as duas origens, conforme definido pelo usuario.
		if lRefTribCo .and. lRtcVOutro

			if lRtcSZB

				// AG2: IBS/CBS vem da SZA/SZB (IP_040 do SAP) - comportamento original
				if len(aRtcIbsCbs) > 0
					If !lTotalItens
						cChave	:= allTrim(validTagValue("oDetProd:_prod:_cProd:text")) + "|" + cValToChar(val(validTagValue("oDetProd:_nItem:text")))
						nPos	:= aScan(aRtcIbsCbs, {|x| x[1] == cChave})
						if nPos > 0 .and. aRtcIbsCbs[nPos][5] > 0
							cVOutro := allTrim(str(val(allTrim(cVOutro)) + aRtcIbsCbs[nPos][5], 15, 2))
						endif
					Else

						For ni := 1 To Len(aRtcIbsCbs)
								cVOutro := allTrim(str(val(allTrim(cVOutro)) + aRtcIbsCbs[ni][5], 15, 2))
						Next ni

					EndIf	
				endif

			else

				cVOutro := allTrim(str(val(allTrim(cVOutro)), 15, 2))

			endif

		endif
		// FIM Pablo Regis 15/12/2026
		
return cVOutro


/*/{Protheus.doc} RtcIbsCbsXml
Retorna o total de IBS UF + IBS Municipal + CBS de UM item, lido das tags do
proprio XML (no imposto de codigo IBSCBS do item), e nao da SZA/SZB.

Usado pelas filiais cujo FwUnitBusiness() e diferente de DHL_BUSINESSUNIT_AG2,
que nao recebem o IP_040 do SAP. Caminhos de leitura identicos aos ja usados
pelas DogIBSUF, DogIBSMu e DogCBS:
  tributo:_gIBSCBS:_gIBSUF:_vIBSUF   (IBS UF)
  tributo:_gIBSCBS:_gIBSMun:_vIBSMun (IBS Municipal)
  tributo:_gIBSCBS:_gCBS:_vCBS       (CBS)

lFormatZero = .F. para que a ausencia da tag devolva vazio, e nao "0.00".

@type function
@author Pablo Regis
@since 15/12/2026
@param oItem, object, Item do XML (elemento de infNfe:_det)
@return numeric, Soma de vIBSUF + vIBSMun + vCBS do item
/*/
static function RtcIbsCbsXml(oItem)

	local nRet			:= 0
	local cTax			:= "IBSCBS"
	local cAliq			:= ""
	local lFormatZero	:= .F.

	if oItem == nil
		return 0
	endif

	nRet += val(retValTax(cTax, cAliq, oItem, "vIBSUF" , "tributo:_gIBSCBS:_gIBSUF" , lFormatZero))
	nRet += val(retValTax(cTax, cAliq, oItem, "vIBSMun", "tributo:_gIBSCBS:_gIBSMun", lFormatZero))
	nRet += val(retValTax(cTax, cAliq, oItem, "vCBS"   , "tributo:_gIBSCBS:_gCBS"   , lFormatZero))

return nRet


/*/{Protheus.doc} RcoIbsCbs
Retorna, por item, o IBS UF, o IBS municipal, a CBS e o total IBS + CBS enviados pelo SAP
no IP_040 (SZB) para a NF RCO informada. Funcao isolada: recebe nota e serie por parametro
e nao depende do XML nem de variaveis Private, podendo ser usada fora do ProcRCOMsa.

Localiza o IP_040 pela NF RCO gravada na SZA (ZA_NFRCO / ZA_SERIRCO), como getPOCustomer.
Campos somados: ZB_IBSUFVL (IBS UF), ZB_IBSMUVL (IBS Mun) e ZB_CBSTXVL (CBS).

@type function
@author Wellington Santana
@since 07/12/2026
@param cDoc, character, Numero da NF RCO (F2_DOC)
@param cSerie, character, Serie da NF RCO (F2_SERIE)
@return array, {{cChave (ZB_ITEM|nItem), nIbsUF, nIbsMun, nCbs, nTotalIbsCbs}, ...}
        cChave = AllTrim(ZB_ITEM) + "|" + numero do item sem zeros a esquerda
/*/
static function RcoIbsCbs(cDoc, cSerie)

	local aRet			:= {}
	local cQuery		:= ""
	local cAliasQry		:= ""
	local oStatement	:= nil

	default cDoc		:= ""
	default cSerie		:= ""

	if !empty(cDoc)

		cQuery := " SELECT SZB.ZB_ITEM, SZB.ZB_LINITEM "
		cQuery += " , SUM(SZB.ZB_IBSUFVL) IBSUF "
		cQuery += " , SUM(SZB.ZB_IBSMUVL) IBSMU "
		cQuery += " , SUM(SZB.ZB_CBSTXVL) CBS "
		cQuery += " FROM " + RetSqlName("SZA") + " SZA "
		cQuery += " INNER JOIN " + RetSqlName("SZB") + " SZB ON SZB.ZB_FILIAL = SZA.ZA_FILIAL "
		cQuery += " 	AND SZB.ZB_KENFSCJ = SZA.ZA_KENFSCJ "
		cQuery += " 	AND SZB.D_E_L_E_T_ = ' ' "
		cQuery += " WHERE SZA.ZA_FILIAL = ? "
		cQuery += " 	AND SZA.ZA_NFRCO = ? "
		cQuery += " 	AND SZA.ZA_SERIRCO = ? "
		cQuery += " 	AND SZA.D_E_L_E_T_ = ' ' "
		cQuery += " GROUP BY SZB.ZB_ITEM, SZB.ZB_LINITEM "

		oStatement := FWExecStatement():New(ChangeQuery(cQuery))
		oStatement:SetString(1, xFilial("SZA"))
		oStatement:SetString(2, padR(cDoc, TamSx3("ZA_NFRCO")[1]))
		oStatement:SetString(3, padR(cSerie, TamSx3("ZA_SERIRCO")[1]))
		cAliasQry := oStatement:OpenAlias()

		while (cAliasQry)->(!eof())
			aAdd(aRet, {allTrim((cAliasQry)->ZB_ITEM) + "|" + cValToChar(val((cAliasQry)->ZB_LINITEM)), ;
				(cAliasQry)->IBSUF, (cAliasQry)->IBSMU, (cAliasQry)->CBS, ;
				(cAliasQry)->IBSUF + (cAliasQry)->IBSMU + (cAliasQry)->CBS})
			(cAliasQry)->(dbSkip())
		enddo

		(cAliasQry)->(dbCloseArea())
		oStatement:Destroy()

	endif

return aRet
