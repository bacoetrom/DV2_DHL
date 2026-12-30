#include 'totvs.ch'
#include 'safx.ch'
#include 'safxrtc.ch'
#include 'dhl.ch'

/*/{Protheus.doc} DHLSafxRtc

Leitura consolidada dos tributos da Reforma Tributaria (IBS estadual, IBS
municipal, CBS e Imposto Seletivo) a partir do Configurador de Tributos -
tabelas F2D (valores por tributo) e CJ3 (CST / classificacao tributaria).

Componente compartilhado pelas interfaces SAFX3007 (cabecalho) e SAFX3008
(itens). Substitui as funcoes estaticas GetTrib(), GetIBS(), GetCBS() e
GetIS() sugeridas na especificacao: no conceito da pasta Mastersaf_DW a
regra de negocio mora em classe, e nao em funcao estatica por fonte, para
que as variantes por unidade de negocio (AG2, AGE, AGL, DIS, MUL, DI2)
herdem a mesma leitura.

A classe NAO recalcula tributo: devolve o que o Configurador de Tributos
registrou. E tambem NAO abre cursor por item - monta uma tabela derivada
pre-agregada na granularidade do item (F2D_IDREL), para ser consumida por
um unico LEFT JOIN no cursor de itens do documento. Isso evita o N+1 e a
multiplicacao de bases entre tributos.

Ligacoes confirmadas no codigo do projeto:
  F2D_IDREL  = FT_IDTRIB (SFT) / D1_IDTRIB (SD1) / D2_IDTRIB (SD2)
  F2D_TABELA = 'SD1' na entrada, 'SD2' na saida
  CJ3_IDF2D  = F2D_ID
  F2D_TRIB   -> F2B_REGRA -> F2B_TRIB (sigla do tributo)

A ultima ligacao e o conceito do ERBFIS01: o tributo e identificado pela
SIGLA (IBSEST / IBSMUN / CBSFED), que a F2B devolve a partir da regra de
calculo. Nao se compara F2D_TRIB com codigo de regra fixo - ver qryTribItens.

Fontes de referencia: Relatorio Fiscal/ERBFIS01.prw (Conciliacao Livro Fiscal),
PROTHEUS/Producao/Controle_de_ID_Good-Bad/DHLIdManager.prw e
plan/achados-pasta-pablo-regis-sft-sf3-1.md (achado ACH-01).

@type  class
@author Pablo Regis
@since 23/11/2026
@history 18/12/2026, Pablo Regis, correcoes da validacao de 15/12/2026:
         base de tributo deixou de ser somada (MAX no lugar de SUM), a
         traducao de regra em sigla passou a priorizar a F2B vigente
         (F2B_ALTERA) e entraram as regras de CST sem grupo gIBSCBS
@history 24/12/2026, Pablo Regis, correcao da validacao de 23/12/2026: CST e
         cClassTrib passaram a sair por colApurado(), que prefere a linha da
         F2D que apurou. Com MAX, o item que tinha duas linhas por sigla (uma
         zerada com CST 410 e outra com valor e CST 000) elegia o 410 por
         ordem de texto e cstSemBase() zerava o tributo apurado
/*/
user function _SafxRtc;return

class DHLSafxRtc

	data cTribUF   as String
	data cTribMun  as String
	data cTribCBS  as String
	data cTribIS   as String
	data cFldCls   as String
	data lCstXml   as Logical

	method newDHLSafxRtc() constructor

	method qryTribItens(cTipoMov,cDoc,cSer,cCod,cLoja)
	method colApurado(cCond,cColuna)
	method colTribSelect(cAlias)
	method hasTribIS()
	method hasClassTrib()
	method hasCstXml()
	method logConfig(cOrigem)

	method cstEfetivo(cCstUF,cCstMU,cCstCB,cCstXml)
	method cstSemBase(cCst)
	method cstOutroGrupo(cCst)

endClass

/*/{Protheus.doc} newDHLSafxRtc
Construtor. Resolve por parametro os codigos de tributo do Configurador e o
campo da CJ3 que guarda o cClassTrib, de modo que a definicao da area fiscal
seja aplicada sem recompilar.

@type   method
@author Pablo Regis
@since  23/11/2026
@return object, instancia da classe
/*/
method newDHLSafxRtc() class DHLSafxRtc

	local cFldCls := ""

	::cTribUF  := AllTrim(GetNewPar(RTC_PAR_TRIB_UF, RTC_DEF_TRIB_UF))
	::cTribMun := AllTrim(GetNewPar(RTC_PAR_TRIB_MU, RTC_DEF_TRIB_MU))
	::cTribCBS := AllTrim(GetNewPar(RTC_PAR_TRIB_CB, RTC_DEF_TRIB_CB))

	// Imposto Seletivo: nao ha sigla de tributo confirmada na F2D. Sem o
	// parametro preenchido os campos de IS saem zerados, nunca estimados - e a
	// comparacao usa a sentinela, nao string vazia, para que nenhum registro da
	// F2D com tributo em branco seja exportado como Imposto Seletivo.
	::cTribIS  := AllTrim(GetNewPar(RTC_PAR_TRIB_IS, ""))

	if Empty(::cTribIS)
		::cTribIS := RTC_TRIB_NAOCFG
	endIf

	// cClassTrib: o campo da CJ3 que o guarda nao esta confirmado no
	// dicionario. Aceita somente nome de campo que exista no SX3 e pertenca
	// a CJ3 - whitelist pelo dicionario, nao concatenacao livre (CA2050).
	cFldCls := Upper(AllTrim(GetNewPar(RTC_PAR_CCLASTR, "")))

	if !Empty(cFldCls) .and. Left(cFldCls,4) == "CJ3_" .and. !Empty(TamSX3(cFldCls))
		::cFldCls := cFldCls
	else
		::cFldCls := ""
	endIf

	// CST do IBS/CBS vindo do XML (SD1). Resolvido uma unica vez por execucao -
	// a classe e instanciada uma vez pelo driver - para que a consulta ao
	// dicionario nao aconteca a cada documento. Permite subir o fonte antes da
	// criacao do campo, pela mesma razao do DHLTaxes:hasCpsIBSCBS().
	::lCstXml := !Empty(GetSx3Cache(RTC_FLD_CSTXML, "X3_CAMPO"))

return self

/*/{Protheus.doc} qryTribItens
Monta a tabela derivada com os tributos da Reforma pre-agregados por item do
documento. O retorno e um fragmento SQL entre parenteses, SEM alias: quem
chama escreve  LEFT JOIN <fragmento> RTC ON RTC.IDREL = FT_IDTRIB.

A agregacao e feita em dois niveis de proposito. O nivel interno devolve uma
linha por registro da F2D (com o CST vindo da CJ3 por subconsulta escalar) e
o externo soma por item. Se a CJ3 fosse unida diretamente no mesmo nivel, um
F2D com mais de uma linha na CJ3 multiplicaria base e valor do tributo.

IDENTIFICACAO DO TRIBUTO - conceito importado do ERBFIS01.prw
-------------------------------------------------------------
A coluna TRIB do nivel interno nao e o F2D_TRIB cru: e a SIGLA do tributo,
resolvida pela F2B (F2B_REGRA -> F2B_TRIB). O codigo nunca compara F2D_TRIB
com codigo de regra fixo, porque um tributo tem N regras de calculo na F2B e
nenhuma delas representa o tributo sozinha - filtrar por uma perderia, em
silencio e sem erro, todo item apurado pelas outras.

A resolucao e tolerante as duas gravacoes possiveis:
  - F2D_TRIB = codigo de regra -> a subconsulta traduz para a sigla;
  - F2D_TRIB = sigla (como descreve o dicionario, "Sigla do Tributo")
    -> a subconsulta nao acha regra e o COALESCE devolve o proprio F2D_TRIB.
Nos dois casos o nivel externo compara contra a sigla e acerta.

Subconsulta escalar com MAX, nao LEFT JOIN: um join na F2B multiplicaria a
linha da F2D quando a mesma regra tiver mais de um registro (vigencias), e
dobraria base e valor.

A traducao e feita em tres niveis de tolerancia (COALESCE), do mais preciso
para o mais permissivo:

  1. F2B_REGRA = F2D_TRIB com F2B_ALTERA = RTC_F2B_VIGENTE - mesmo criterio do
     ERBFIS01.prw (Conciliacao Livro Fiscal, linha 71), que e a referencia do
     projeto para ler o Configurador;
  2. F2B_REGRA = F2D_TRIB sem o filtro de alteracao, caso a F2B da DHL nao use
     essa marcacao - nao se perde a sigla por causa do criterio;
  3. o proprio F2D_TRIB, quando a F2D ja grava a sigla.

O nivel 1 existe porque o MAX sem filtro escolhe a MAIOR sigla em ordem
alfabetica quando a mesma regra aparece na F2B com siglas diferentes
(IBSMUN > IBSEST > CBSFED). Isso classificaria a linha no tributo errado e,
como a base e a mesma nos tres, apareceria como base dobrada no tributo
vencedor e zerada no perdedor - exatamente o sintoma relatado na validacao de
15/12/2026 (item 01 com BC_IBS_CBS dobrada).

BASE e ALIQUOTA usam MAX, nao SUM: base de tributo NAO e aditiva. IBS da UF,
IBS do Municipio e CBS incidem sobre a MESMA base, e duas linhas da F2D do
mesmo tributo no mesmo item carregam a mesma base, nao metades dela. Somar
dobra a base sem dobrar o valor. Somente VALOR soma, porque ai sim duas linhas
do mesmo tributo representam parcelas distintas do que foi apurado.

CST e cClassTrib NAO usam MAX: saem por colApurado(), que prefere a linha que
efetivamente apurou. Duas linhas da mesma sigla no mesmo item - uma zerada com
CST 410 e outra com valor e CST 000 - faziam o MAX eleger '410' por ordem de
texto, e cstSemBase() zerava um tributo que tinha valor. Ver colApurado().

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cTipoMov, character, tipo de movimento da SFT: "E" entrada, "S" saida
@param  cDoc,     character, numero do documento fiscal
@param  cSer,     character, serie do documento fiscal
@param  cCod,     character, codigo do cliente ou fornecedor
@param  cLoja,    character, loja do cliente ou fornecedor
@return character, fragmento SQL da tabela derivada
/*/
method qryTribItens(cTipoMov,cDoc,cSer,cCod,cLoja) class DHLSafxRtc

	local cQry    := ""
	local cTabF2D := ""
	local cColCls := ""
	local cFilF2D := xFilial("F2D")
	local cFilF2B := xFilial("F2B")
	local cFilSFT := xFilial("SFT")

	default cTipoMov := "S"
	default cDoc     := ""
	default cSer     := ""
	default cCod     := ""
	default cLoja    := ""

	if cTipoMov == "E"
		cTabF2D := "SD1"
	else
		cTabF2D := "SD2"
	endIf

	if ::hasClassTrib()
		cColCls := " (SELECT MAX(CJ3CLS."+::cFldCls+") FROM "+RetSqlName("CJ3")+" CJ3CLS "+;
		           "  WHERE CJ3CLS.CJ3_IDF2D = F2D.F2D_ID AND CJ3CLS.D_E_L_E_T_ = ' ') "
	else
		cColCls := " ' ' "
	endIf

	cQry := " ( SELECT RTCX.IDREL "+RTC_COL_IDREL+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribUF+"'  THEN RTCX.BASE  ELSE 0   END) "+RTC_COL_BAS_UF+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribUF+"'  THEN RTCX.ALIQ  ELSE 0   END) "+RTC_COL_ALQ_UF+", "
	cQry += "          SUM(CASE WHEN RTCX.TRIB = '"+::cTribUF+"'  THEN RTCX.VALOR ELSE 0   END) "+RTC_COL_VLR_UF+", "
	cQry += "          "+::colApurado("RTCX.TRIB = '"+::cTribUF+"'", "CST")+" "+RTC_COL_CST_UF+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribMun+"' THEN RTCX.BASE  ELSE 0   END) "+RTC_COL_BAS_MU+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribMun+"' THEN RTCX.ALIQ  ELSE 0   END) "+RTC_COL_ALQ_MU+", "
	cQry += "          SUM(CASE WHEN RTCX.TRIB = '"+::cTribMun+"' THEN RTCX.VALOR ELSE 0   END) "+RTC_COL_VLR_MU+", "
	cQry += "          "+::colApurado("RTCX.TRIB = '"+::cTribMun+"'", "CST")+" "+RTC_COL_CST_MU+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribCBS+"' THEN RTCX.BASE  ELSE 0   END) "+RTC_COL_BAS_CB+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribCBS+"' THEN RTCX.ALIQ  ELSE 0   END) "+RTC_COL_ALQ_CB+", "
	cQry += "          SUM(CASE WHEN RTCX.TRIB = '"+::cTribCBS+"' THEN RTCX.VALOR ELSE 0   END) "+RTC_COL_VLR_CB+", "
	cQry += "          "+::colApurado("RTCX.TRIB = '"+::cTribCBS+"'", "CST")+" "+RTC_COL_CST_CB+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribIS+"'  THEN RTCX.BASE  ELSE 0   END) "+RTC_COL_BAS_IS+", "
	cQry += "          MAX(CASE WHEN RTCX.TRIB = '"+::cTribIS+"'  THEN RTCX.ALIQ  ELSE 0   END) "+RTC_COL_ALQ_IS+", "
	cQry += "          SUM(CASE WHEN RTCX.TRIB = '"+::cTribIS+"'  THEN RTCX.VALOR ELSE 0   END) "+RTC_COL_VLR_IS+", "
	cQry += "          "+::colApurado("RTCX.TRIB = '"+::cTribIS+"'", "CST")+" "+RTC_COL_CST_IS+", "
	cQry += "          "+::colApurado("RTCX.TRIB IN ('"+::cTribUF+"','"+::cTribMun+"','"+::cTribCBS+"')",;
	                                  "CLSTRIB")+" "+RTC_COL_CLS_IC+", "
	cQry += "          "+::colApurado("RTCX.TRIB = '"+::cTribIS+"'", "CLSTRIB")+" "+RTC_COL_CLS_IS+" "
	cQry += "   FROM ( SELECT F2D.F2D_IDREL IDREL, "
	cQry += "                 COALESCE( (SELECT MAX(F2BV.F2B_TRIB) "
	cQry += "                              FROM "+RetSqlName("F2B")+" F2BV "
	cQry += "                             WHERE F2BV.F2B_FILIAL = '"+cFilF2B+"' "
	cQry += "                               AND F2BV.F2B_REGRA  = F2D.F2D_TRIB "
	cQry += "                               AND F2BV.F2B_ALTERA = '"+RTC_F2B_VIGENTE+"' "
	cQry += "                               AND F2BV.D_E_L_E_T_ = ' ') "
	cQry += "                         , (SELECT MAX(F2BR.F2B_TRIB) "
	cQry += "                              FROM "+RetSqlName("F2B")+" F2BR "
	cQry += "                             WHERE F2BR.F2B_FILIAL = '"+cFilF2B+"' "
	cQry += "                               AND F2BR.F2B_REGRA  = F2D.F2D_TRIB "
	cQry += "                               AND F2BR.D_E_L_E_T_ = ' ') "
	cQry += "                         , F2D.F2D_TRIB ) TRIB, "
	cQry += "                 F2D.F2D_BASE  BASE,  "
	cQry += "                 F2D.F2D_ALIQ  ALIQ,  "
	cQry += "                 F2D.F2D_VALOR VALOR, "
	cQry += "                 (SELECT MAX(CJ3CST.CJ3_CST) FROM "+RetSqlName("CJ3")+" CJ3CST "
	cQry += "                   WHERE CJ3CST.CJ3_IDF2D = F2D.F2D_ID AND CJ3CST.D_E_L_E_T_ = ' ') CST, "
	cQry += "                 "+cColCls+" CLSTRIB "
	cQry += "          FROM "+RetSqlName("F2D")+" F2D "
	cQry += "          WHERE F2D.F2D_FILIAL = '"+cFilF2D+"' "
	cQry += "            AND F2D.F2D_TABELA = '"+cTabF2D+"' "
	cQry += "            AND F2D.F2D_DTEXCL = ' ' "
	cQry += "            AND F2D.F2D_IDREL  <> ' ' "
	cQry += "            AND F2D.D_E_L_E_T_ = ' ' "
	cQry += "            AND F2D.F2D_IDREL IN ( SELECT SFTRTC.FT_IDTRIB "
	cQry += "                                     FROM "+RetSqlName("SFT")+" SFTRTC "
	cQry += "                                    WHERE SFTRTC.FT_FILIAL  = '"+cFilSFT+"' "
	cQry += "                                      AND SFTRTC.FT_TIPOMOV = '"+cTipoMov+"' "
	cQry += "                                      AND SFTRTC.FT_NFISCAL = '"+cDoc+"' "
	cQry += "                                      AND SFTRTC.FT_SERIE   = '"+cSer+"' "
	cQry += "                                      AND SFTRTC.FT_CLIEFOR = '"+cCod+"' "
	cQry += "                                      AND SFTRTC.FT_LOJA    = '"+cLoja+"' "
	cQry += "                                      AND SFTRTC.FT_IDTRIB <> ' ' ) "
	cQry += "        ) RTCX "
	cQry += "   GROUP BY RTCX.IDREL ) "

return cQry

/*/{Protheus.doc} colApurado
Fragmento SQL que resolve uma coluna DESCRITIVA do tributo (CST ou cClassTrib)
dando preferencia a linha da F2D que efetivamente apurou.

O PROBLEMA QUE ESTE METODO RESOLVE
----------------------------------
O Configurador grava MAIS DE UMA linha da F2D para a mesma sigla no mesmo item:
uma pela parcela nao tributada, com aliquota e valor zerados e CST sem base
(400 / 410 / 820), e outra pela parcela apurada, com aliquota, valor e CST de
tributacao (000). Exemplo real da validacao de 23/12/2026, item com base
874,04 na filial 156PKG015642:

  TRIB=CBSFED  ALIQ=10,40  VALOR=90,90  CST=000
  TRIB=CBSFED  ALIQ= 0,00  VALOR= 0,00  CST=410

Com MAX simples o CST do item virava '410', porque '410' > '000' em ordem de
texto. Dai cstSemBase() dava verdadeiro e a rotina ZERAVA base, aliquota e
valor de um tributo que tinha R$ 90,90 apurados - perda silenciosa de credito,
sem erro e sem log.

Base, aliquota e valor nao sofriam: MAX acerta a base e a aliquota (a linha
zerada perde) e SUM acerta o valor. So a coluna descritiva errava, e era ela
que mandava zerar o resto.

A REGRA
-------
  1. vale o conteudo das linhas que apuraram (VALOR <> 0 ou ALIQ <> 0);
  2. nao havendo nenhuma, vale o conteudo de qualquer linha da sigla - e ai o
     CST sem base esta correto, porque o item realmente nao tem o que informar;
  3. nao havendo conteudo, branco.

O NULLIF(RTRIM(...), '') converte "so espacos" em nulo para que o COALESCE
caia para o proximo nivel. Em Oracle o RTRIM de brancos ja devolve nulo; o
NULLIF mantem o mesmo comportamento nos demais bancos, onde devolveria string
vazia e venceria o COALESCE indevidamente.

@type   method
@author Pablo Regis
@since  24/12/2026
@param  cCond,   character, condicao que identifica a sigla no nivel interno
@param  cColuna, character, coluna do nivel interno: "CST" ou "CLSTRIB"
@return character, fragmento SQL da coluna agregada
/*/
method colApurado(cCond,cColuna) class DHLSafxRtc

	local cSql := ""

	default cCond   := ""
	default cColuna := "CST"

	cSql := " COALESCE( NULLIF(RTRIM(MAX(CASE WHEN "+cCond+" "+;
	        "                         AND (RTCX.VALOR <> 0 OR RTCX.ALIQ <> 0) "+;
	        "                        THEN RTCX."+cColuna+" ELSE ' ' END)), '') "+;
	        "         , NULLIF(RTRIM(MAX(CASE WHEN "+cCond+" "+;
	        "                        THEN RTCX."+cColuna+" ELSE ' ' END)), '') "+;
	        "         , ' ' ) "

return cSql

/*/{Protheus.doc} colTribSelect
Lista de colunas de tributo para a clausula SELECT de quem consome a tabela
derivada. O COALESCE garante zero - e nao nulo - para o item que nao tem
tributo da Reforma registrado no Configurador.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cAlias, character, alias da tabela derivada no FROM (default "RTC")
@return character, fragmento SQL com as colunas, iniciado por virgula
/*/
method colTribSelect(cAlias) class DHLSafxRtc

	local cCol  := ""
	local aNum  := {}
	local aChr  := {}
	local nI    := 0

	default cAlias := RTC_ALIAS_AGREG

	aNum := { RTC_COL_BAS_UF, RTC_COL_ALQ_UF, RTC_COL_VLR_UF,;
	          RTC_COL_BAS_MU, RTC_COL_ALQ_MU, RTC_COL_VLR_MU,;
	          RTC_COL_BAS_CB, RTC_COL_ALQ_CB, RTC_COL_VLR_CB,;
	          RTC_COL_BAS_IS, RTC_COL_ALQ_IS, RTC_COL_VLR_IS }

	aChr := { RTC_COL_CST_UF, RTC_COL_CST_MU, RTC_COL_CST_CB,;
	          RTC_COL_CST_IS, RTC_COL_CLS_IC, RTC_COL_CLS_IS }

	for nI := 1 to Len(aNum)
		cCol += ", COALESCE("+cAlias+"."+aNum[nI]+", 0) "+aNum[nI]+" "
	next nI

	for nI := 1 to Len(aChr)
		cCol += ", COALESCE("+cAlias+"."+aChr[nI]+", ' ') "+aChr[nI]+" "
	next nI

return cCol

/*/{Protheus.doc} hasTribIS
Indica se o codigo do tributo do Imposto Seletivo esta configurado.

@type   method
@author Pablo Regis
@since  23/11/2026
@return logical, .T. quando ZZ_TRIBSEL esta preenchido
/*/
method hasTribIS() class DHLSafxRtc
return !Empty(::cTribIS) .and. ::cTribIS != RTC_TRIB_NAOCFG

/*/{Protheus.doc} hasClassTrib
Indica se o campo da CJ3 com o cClassTrib foi informado e existe no SX3.

@type   method
@author Pablo Regis
@since  23/11/2026
@return logical, .T. quando ZZ_SFXCCLT aponta campo valido da CJ3
/*/
method hasClassTrib() class DHLSafxRtc
return !Empty(::cFldCls)

/*/{Protheus.doc} hasCstXml
Indica se o campo do CST do IBS/CBS vindo do XML existe no dicionario, ou seja,
se o fallback de cstEfetivo() tem origem.

@type   method
@author Pablo Regis
@since  18/12/2026
@return logical, .T. quando D1_ZZCSTIB existe no SX3
/*/
method hasCstXml() class DHLSafxRtc
return ::lCstXml

/*/{Protheus.doc} cstEfetivo
CST unico de IBS e CBS que vale para o item ou para o documento.

A CJ3 grava o CST por sigla de tributo e o leiaute tem UM campo para os tres
(SAFX3007 posicao 37, SAFX3008 posicao 27). A resolucao e feita em dois passos:

  1. concordancia entre as siglas - vale o CST em que todas as siglas com
     conteudo concordam. Divergindo, nenhuma delas pode ser afirmada;
  2. fallback pelo XML - sem CST na CJ3, ou com as siglas divergindo, vale o
     CST que o ProcTaxes.prw gravou na SD1 a partir do XML (D1_ZZCSTIB). O XML
     e a origem legal do documento de entrada e traz UM CST por item, que e
     exatamente o que o leiaute pede.

O passo 2 resolve o achado da validacao de 15/12/2026: o item 01 saiu com CST
"@" porque a CJ3 nao tinha registro para as linhas da F2D daquele item,
enquanto os itens imunes saiam com 410. Nada e estimado - o D1_ZZCSTIB so e
lido quando existe no SX3 e so e gravado quando o item trouxe o grupo IBSCBS
no XML (condicao do proprio ProcTaxes).

@type   method
@author Pablo Regis
@since  18/12/2026
@param  cCstUF,  character, CST da sigla do IBS da UF
@param  cCstMU,  character, CST da sigla do IBS do Municipio
@param  cCstCB,  character, CST da sigla da CBS
@param  cCstXml, character, CST vindo do XML (D1_ZZCSTIB)
@return character, CST que deve ser exportado
/*/
method cstEfetivo(cCstUF,cCstMU,cCstCB,cCstXml) class DHLSafxRtc

	local aCst := {}
	local cCst := ""
	local cVal := ""
	local nI   := 0

	default cCstUF  := ""
	default cCstMU  := ""
	default cCstCB  := ""
	default cCstXml := ""

	aCst := { cCstUF, cCstMU, cCstCB }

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

	if Empty(cCst)
		cCst := AllTrim(cCstXml)
	endIf

return cCst

/*/{Protheus.doc} cstSemBase
Indica se o CST do IBS/CBS dispensa base, aliquota e valor.

Pela tabela de CST v1.71 da NT 2025.002 os CST de RTC_CST_SEM_BASE (400, 410 e
820) nao tem o grupo gIBSCBS no XML: nao existe vBC, nem aliquota, nem valor a
informar, e o esperado no arquivo e ZERO. A F2D, porem, grava base informativa
nesses itens - foi o que fez a SAFX3008 exportar o valor dos produtos como base
de IBS/CBS nos itens 02 a 06 da validacao de 15/12/2026.

Mesma classificacao usada pelo DHLTaxes.prw (metodo hasGIBSCBS) na validacao do
XML de entrada, de modo que validacao e exportacao nao divirjam.

@type   method
@author Pablo Regis
@since  18/12/2026
@param  cCst, character, CST do IBS/CBS do item
@return logical, .T. quando base, aliquota e valor devem sair zerados
/*/
method cstSemBase(cCst) class DHLSafxRtc

	local cVal := ""

	default cCst := ""

	cVal := AllTrim(cCst)

	if Empty(cVal)
		return .F.
	endIf

return ("|" + cVal + "|") $ RTC_CST_SEM_BASE

/*/{Protheus.doc} cstOutroGrupo
Indica se o CST do IBS/CBS leva os valores em outro grupo do XML - 620
(monofasia), 800 (transferencia de credito), 810 (credito presumido em ZFM) e
811 (ajuste de competencia).

Esta familia de rotinas nao exporta esses grupos (PEND-16 e PEND-23): o item
e registrado em log para conferencia manual, em vez de sair com um valor que o
importador nao tem como conciliar.

@type   method
@author Pablo Regis
@since  18/12/2026
@param  cCst, character, CST do IBS/CBS do item
@return logical, .T. quando o CST exige grupo nao exportado
/*/
method cstOutroGrupo(cCst) class DHLSafxRtc

	local cVal := ""

	default cCst := ""

	cVal := AllTrim(cCst)

	if Empty(cVal)
		return .F.
	endIf

return ("|" + cVal + "|") $ RTC_CST_OUTRO_GRP

/*/{Protheus.doc} logConfig
Registra em log a configuracao resolvida e as lacunas conhecidas. Chamado uma
vez por execucao, para que a conciliacao saiba de onde cada valor veio.

@type   method
@author Pablo Regis
@since  23/11/2026
@param  cOrigem, character, rotina que esta gerando (ex.: "SAFX3007")
/*/
method logConfig(cOrigem) class DHLSafxRtc

	local cMsg := ""

	default cOrigem := "SAFX"

	// Siglas no log de proposito: e por elas que a conferencia compara o
	// arquivo gerado com o cadastro da F2B (F2B_TRIB) quando um campo de
	// IBS/CBS sair zerado.
	cMsg := "[" + cOrigem + "] Siglas de tributo (F2D_TRIB via F2B_REGRA): IBS-UF=" + ::cTribUF + ;
	        " IBS-MUN=" + ::cTribMun + " CBS=" + ::cTribCBS

	if ::hasTribIS()
		cMsg += " IS=" + ::cTribIS
	else
		cMsg += " IS=<nao configurado, " + RTC_PAR_TRIB_IS + " vazio - campos de IS saem zerados>"
	endIf

	if ::hasClassTrib()
		cMsg += " cClassTrib=" + ::cFldCls
	else
		cMsg += " cClassTrib=<nao configurado, " + RTC_PAR_CCLASTR + " vazio - posicoes 30 e 38 saem em branco>"
	endIf

	if ::hasCstXml()
		cMsg += " CST-XML=" + RTC_FLD_CSTXML
	else
		cMsg += " CST-XML=<" + RTC_FLD_CSTXML + " inexistente no SX3 - sem fallback de CST nas entradas>"
	endIf

	FWLogMsg("INFO", , "BusinessObject", FunName(), "", "01", cMsg, 0, 0, {})

return
