#include 'totvs.ch'

/*/{Protheus.doc} MT140SAI
	(long_description)
	@type  Function
	@author user
	@since 22/09/2020
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)

	/*/

USER FUNCTION MT140SAI()

	Local nOrdem := SF1->( IndexOrd() )
	Local cQry := ""
	Local cID	:= ""
	Local aRet := {}
    Local lContinua := .t.


//PARAMIXB[1] = Numero da operação - ( 2-Visualização, 3-Inclusão, 4-Alteração, 5-Exclusão )
//PARAMIXB[2] = Número da nota
//PARAMIXB[3] = Série da nota
//PARAMIXB[4] = Fornecedor
//PARAMIXB[5] = Loja
//PARAMIXB[6] = Tipo
//PARAMIXB[7] = Opção de Confirmação (1 = Confirma pré-nota; 0 = Não Confirma pré-nota)

If ParamIxb[1] == 3 .and. ParamIxb[7] <> 0
    lContinua := .t.
Else
    lContinua := .f.
Endif    

if lContinua .and. FWUnitBusiness() == DHL_BUSINESSUNIT_AGL 
    lContinua := .t.
	SF1->( dbSetOrder( 1 ) )
	SF1->( MsSeek( xFilial( 'SF1' ) + ParamIxb[2] + ParamIxb[3] + ParamIxb[4] + ParamIxb[5] ) )

	if SF1->F1_TIPO $ "B|D|"
		cForn := AllTrim(Posicione("SA1",1,xFilial("SA1")+SF1->F1_FORNECE,"A1_NOME"))
	else
		cForn := AllTrim(Posicione("SA2",1,xFilial("SA2")+SF1->F1_FORNECE,"A2_ZZEASN"))
	endif

Else
    lContinua := .f.
Endif

if lContinua .and. 
//DHL_DOC_LIMPAR_STATUS
A1_ZZEVASN
 

If !lContinua 
    Return( NIL )
Endif


	        
		//u_PNInfCompl(sf1->f1_filial+sf1->f1_doc+sf1->f1_serie+sf1->f1_fornece+sf1->f1_loja)
		SF1->( dbSetOrder( nOrdem ) )

			if len(aRet) > 0
				RecLock("SF1", .F.)
				if SF1->(FieldPos("F1_XTPPROC")) > 0
					SF1->F1_XTPPROC := aRet[1]
				ENdif
				if SF1->(FieldPos("F1_XFORMPG")) > 0
					SF1->F1_XFORMPG := aRet[2]
				ENdif
				SF1->(MsUnLock())
			Endif
		ENdif
	EndIf

	If Type("cxChave") = "U"
	Else
		cxChave      := space(44)//iif(valtype(_xChv)=="U","",iif(!Empty(_xChv),_xChv,space(44)))
	Endif



Return( NIL )

User Function PNInfCompl(cChaveSF1)

	dbSelectARea("SF1")
	dbSetOrder(1)   //F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA+F1_TIPO

	dbSeek(cChaveSF1)

	if type("ca100For")=="U"
		ca100For := SF1->F1_FORNECE
	Endif

	if type("cLoja")=="U"
		cLoja := SF1->F1_LOJA
	Endif

	if type("cnFiscal")=="U"
		cnFiscal := SF1->F1_DOC
	Endif

	if type("dDemissao")=="U"
		dDemissao := SF1->F1_EMISSAO
	Endif

	If !EOF() .and. !empty(sf1->f1_dtlanc)
		Alert("Esta Pre-Nota já foi classificada !")
		Return
	Endif

	If !eof()

		dDtVencto 	:= sf1->F1_DVENCTO
		cObs		:= sf1->F1_OBS
		If Type("cxChave") = "U"
			cChave      := sf1->F1_CHVNFE
		Else
			cChave      := cxChave
		Endif
		cEspecie    := Alltrim(SF1->F1_ESPECIE)

		While .t.

			lSai := .t.

	  /*  If  cEspecie == 'SPED'
        Alert("Informar A chave da Nota fiscal !!")
        U_Mata140()
		ElseIf cEspecie =='CTE'
        U_Mata140()  
        Alert("Informar A chave da Nota fiscal !!")
		ENDIF
	*/

		DEFINE MSDIALOG oDlg TITLE "Informe o Vencimento" FROM  000, 000 TO 200, 900 PIXEL

		@005,010 Say "Data Vencimento: " SIZE 40, 7 OF oDlg PIXEL
		@005,060 MSGET dDtVencto valid dDtVencto >= dDataBase SIZE 40, 7 OF oDlg PIXEL

		@025,010 Say "Observacoes: " SIZE 40, 7 OF oDlg PIXEL
		@025,060 MSGET cObs Picture "@S70" SIZE 170, 10 OF oDlg PIXEL

		@045,010 Say "Chave: " SIZE 60, 7 OF oDlg PIXEL
		@045,060 MSGET cChave Picture "@S70" SIZE 80, 10 OF oDlg PIXEL

		DEFINE SBUTTON oSButton FROM 080, 010 TYPE 01 OF oDlg ENABLE ACTION (_opc := '1', oDlg:end())
		DEFINE SBUTTON oSButton FROM 080, 060 TYPE 02 OF oDlg ENABLE ACTION (_opc := '2', oDlg:end())

		ACTIVATE DIALOG oDlg CENTER

		If dtoc(dDtVencto) == "" .or. dtoc(dDtVencto) == "  /  /    " .or. dtoc(dDtVencto) == "  /  /  " .or. dDtVencto < dDataBase
			Alert("A Data de Vencimento e' obrigatoria e NAO PODE SER MENOR QUE A DATA DO SISTEMA. Se estiver vencido, informe a proxima data de pagamento. Duvidas, contate o financeiro !!")
			lSai := .f.
		Else
			lSai := .t.
		Endif

		If (cEspecie == 'SPED' .OR. cEspecie =='CTE') .and. lSai
			//Alert("Informar A chave da Nota fiscal !!")
			IF cCHAVE == ""
				Alert("Digite a Chave da Nota Fiscal")
			  	lSai := .f.
			Endif
			If Empty(cCHAVE)  //m->F1_CHVNFE)
				MsgAlert("Prencha a chave da NFE !","Atencao!")
				lSai := .f.
			Else
				If LEN(ALLTRIM(cChave)) < 44   //M->F1_CHVNFE  //aNfeDanfe[13]
					MsgAlert("A chave da Nf-e est� incompleta. Favor corrigir !","Atencao!")
					lSai := .f.
				Else
					_cDig := substr(cChave,44,1)  //M->F1_CHVNFE  //aNfeDanfe[13]
					_cDig1 := modulo11(cChave,1,43) //M->F1_CHVNFE  //aNfeDanfe[13]
					If _cDig <> _cDig1
						//MsgAlert("Chave NFE Incorreta ?","Atencao!")
						//lSai := .f.
					Endif
					//Verificano CNPJ do emitente
					SA2->(dbSeek(xFilial("SA2") + ca100For + cLoja))
					If ALLTRIM(sa2->a2_cgc) <> ALLTRIM(subst(cChave,7,14))
						//comentado por elmo em 10-09-18 - 18/10-2021 - Jorge
						MsgAlert("A chave informada � inv�lida para este fornecedor (CNPJ). Favor corrigir !","Atencao!")
						lSai := .f.
					Endif
					If subst(dtos(ddEmissao),3,2) + subst(dtos(ddEmissao),5,2)  <> subst(cChave,3,4)
						MsgAlert("Data de Emiss�o da Pre-Nota inv�lida para a chave informada. Favor corrigir !","Atencao!")
						lSai := .f.
					Endif
					If val(cnFiscal) <> val(subst(cChave,26,9))
						MsgAlert("A chave informada � inv�lida para este n�mero de Nota Fiscal informado. Favor corrigir !","Atencao!")
						lSai := .f.
					Endif

				ENDIF
			Endif

			//If !lSai - 18/10/2021 - Jorge
			//	nOpcao := AVISO("Chave DANFE", "A chave que voc� informou est� invalida ou vazia. Deseja gravar sem a chave?", { "N�o-Redigitar", "Sim-Informar depois" }, 1)
			//	If nOpcao == 2
			//		lSai := .t.
			//	Endif
			//Endif
		Endif

		If lSai
			exit
		Endif

	End

	cTpCompr := ""
	dbSelectArea("SD1")
	dbSetOrder(1)
	dbSeek(cChaveSF1)  //D1_FILIAL, D1_DOC, D1_SERIE, D1_FORNECE, D1_LOJA, D1_COD, D1_ITEM
	If !eof() .and. !empty(sd1->d1_pedido)
		dbSelectArea("SC7")
		dbSetOrder(1)  //C7_FILIAL, C7_NUM, C7_ITEM, C7_SEQUEN
		dbSeek(sd1->d1_filial + sd1->d1_pedido)
		cTpCompr := sc7->c7_tpcompr
	Endif

	dbSelectArea("SF1")
	//dbSetOrder(1)  // F1_FILIAL, F1_DOC, F1_SERIE, F1_FORNECE, F1_LOJA, F1_TIPO, R_E_C_N_O_, D_E_L_E_T_
	dbSeek(cChaveSF1)

	While F1_FILIAL+ F1_DOC+ F1_SERIE+F1_FORNECE+ F1_LOJA == cChaveSF1 .and. !Eof()
		SA2->(dbSeek(xFilial("SA2") + sf1->f1_fornece + sf1->f1_loja ))
		While !RecLock("SF1",.F.); End
			Replace F1_DVENCTO with dDtVencto
			Repl 	F1_NOMFOR 	WITH SA2->A2_NOME
			Repl 	F1_NMUSER 	with UsrRetName(__cUserID)
			Repl	F1_DTINCL 	with dDatabase
			Repl 	F1_OBS		with cObs
			Repl    F1_CHVNFE   with cChave
			Repl    F1_TPCOMPR  with cTpCompr
			msUnlock()
			dbSkip()
		End

		Z25->(dbSetOrder(1))
		IF Z25->(dbSeek(xFilial("Z25")+cChave))
			RecLock("Z25",.F.)
			Z25->Z25_STATUS := "B"
			Z25->(MsUnLock())
		ENDIF

		dbSelectArea("SD1")
		dbSetOrder(1)  // D1_FILIAL, D1_DOC, D1_SERIE, D1_FORNECE, D1_LOJA, D1_COD, D1_ITEM, R_E_C_N_O_, D_E_L_E_T_
		dbSeek(cChaveSF1)

		nTotNF := 0

		While D1_FILIAL+ D1_DOC+ D1_SERIE+D1_FORNECE+ D1_LOJA == cChaveSF1 .and. !Eof()
			nTotNF += (d1_total+d1_valipi)
			dbSkip()
		End

		dbSelectArea("SF1")
		dbSeek(cChaveSF1)

		//Enviando email para prenota@endicon.com.br

		cNmUser 	:= UsrRetName(__cUserID)
		cSubject := "VENCTO.: " + dtoc(SF1->F1_DVENCTO) + " - " + "NF : " + sf1->f1_doc + " - USUARIO : " + cNmUser + " FORN.:" + SF1->F1_NOMFOR
		cObsNF 	 := ""  //sf1->f1_obs
		lEnviado := PNEnviaMail(nTotNF,cObsNF)  // "prenota@endicon.com.br",aFiles)

		//Enviando email ao prenota:
		//AnexaFilePN()

	EndIF

Return



Static Function PNEnviaMail(nTotNF,cObsNF)  //(cSubject,cBody, cTo ,aFiles)

	cMailConta	:= NIL
	cMailServer	:= NIL
	cMailSenha	:= NIL
	nAttach		:= nil

	cMailConta	:=GETMV("MV_EMCONTA")       //Conta utilizada p/envio do email
	cMailServer	:=If(cMailServer == NIL,GETMV("MV_RELSERV"),cMailServer)           //Server
	cMailSenha	:=If(cMailSenha == NIL,GETMV("MV_EMSENHA"),cMailSenha)

	cDirAnexo := rtrim(ltrim(GetMv("DIRANEXOS")))           // ANEXOS\

	cMailUser 	:= UsrRetMail(__cUserID)
	cNmUser 	:= UsrRetName(__cUserID)

	oProcess:=TWFProcess():New("000004","WORKFLOW PARA APROVACAO DE SC")
	oProcess:NewTask('Inicio',"\WORKFLOW\HTM\PRENF.htm")
	oHtml   := oProcess:oHtml

	oHtml:ValByName("nTotNF"			, TRANSFORM( nTotNF,'@E 999,999,999.99'))
	oHtml:ValByName("eMailEmit"			, cMailUser)
	oHtml:ValByName("cObsNF"			, cObsNF)

	//envia o e-mail
	cUser 				:= Subs(cUsuario,7,15)
	oProcess:ClientName(cUser)

	// Anexando arquivos ao email...

	//#INCLUDE "Directry.ch"
	aDirectory := DIRECTORY(cDirAnexo + "PreNF\NF"+sf1->f1_doc + "-" + sf1->f1_fornece+"*.*","D")

	//AEVAL( aDirectory, {|aFile| CONOUT(aFile[F_NAME])} )

	For nAttach :=1 to len(aDirectory)
		oProcess:AttachFile(cDirAnexo + "PreNF\" + aDirectory[nAttach][1])
	Next

	oProcess:cTo    	:= "classificacao@endicon.com.br" //"prenota@endicon.com.br" - 06/06/2022 -  Jorge - Estava dando erro - para atender o chamado no glpi # 
	oProcess:cCC     	:= cMailUser
	oProcess:cSubject  	:= cSubject
	oProcess:cBody    	:= ""
	oProcess:bReturn  	:= ""  //"U_fWF001a()"
	//oProcess:bTimeOut := {{"U_fWF001b()", 0 , 0, 3 },{"U_COMWF01c()", 0 , 0, 6 }}
//	oProcess:bTimeOut := {{"U_fWF001b()", Val(cDiasA) , 0, 0 },{"U_COMWF01c()", Val(cDiasE) , 0, 0 }}

// TimeOut: depois de cDiasA (dias) o sistema envia um aviso de que a SC não foi aprovada ainda
	//oProcess:bTimeOut := {{"U_fWF001b()", Val(cDiasA) , 0, 0 }}
	cMailID := oProcess:Start()
	cCodProcWF := oProcess:fProcessID + "." + oProcess:fTaskID

	//RastreiaWF( ID do Processo, Codigo do Processo, Codigo do Status, Descricao Especifica, Usuario )
	//RastreiaWF(oProcess:fProcessID+'.'+oProcess:fTaskID,"000004","1001","ENVIO DE WORKFLOW PARA APROVACAO DE SC",cUsername)


	// Processo para envio do link de aprovacao...
/*
	cReferencia := "à SC " + cNumSC
	oProcess:NewTask('Inicio',"\WORKFLOW\HTM\wflinksc.htm")
	oProcess:cSubject := cSolicit + " - SC Aprovação - " + cNumSC
	
	oProcess:cTo := cMailSup
	
	oProcess:ohtml:ValByName("usuario",cNmAprov)
	oProcess:ohtml:ValByName("proc_link","http://vm-endicon-02:8080/messenger/emp01/aprovasc/" + cMailID + ".htm")
	oProcess:ohtml:ValByName("referente",cReferencia)
	
	oProcess:Start()
*/

	oProcess:Free()
	oProcess:Finish()
	oProcess:= Nil

	WFSendMail({left(cNumEmp,2),"01"})


Return(.t.)
