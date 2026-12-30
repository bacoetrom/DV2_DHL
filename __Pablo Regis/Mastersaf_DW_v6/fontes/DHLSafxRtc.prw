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
@history 30/12/2026, Pablo Regis, colApurado() endurecido: a aliquota saiu do
         criterio - aliquota de referencia nao e apuracao - e entrou o
         desempate pelo grupo do CST, para que o MAX nunca mais eleja um CST
         sem base em linha que apurou valor
@history 30/12/2026, Pablo Regis, o cClassTrib deixou de depender do parametro
         ZZ_SFXCCLT: a CJ3 guarda o codigo em DOIS campos (CJ3_CST, os tres
         primeiros digitos, e CJ3_CCT, os tres ultimos) e a rotina passou a
         compor os seis. Enquanto esperava um campo unico - que nao existe - o
         parametro ficava vazio e as posicoes 28 (SAFX3008) e 38 (SAFX3007)
         saiam em branco em toda nota, cancelada ou nao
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
	data lClsFull  as Logical
	data lCstXml   as Logical

	method newDHLSafxRtc() constructor

	method qryTribItens(cTipoMov,cDoc,cSer,cCod,cLoja)
	method colApurado(cCond,cColuna)
	method cstSemBaseSql()
	method colClasTrib(cAlias)
	method colTribSelect(cAlias)
	method fldInSx3(cField)
	method hasTribIS()
	method hasClassTrib()
	method hasCstXml()
	method logConfig(cOrigem)

	method cstEfetivo(cCstUF,cCstMU,cCstCB,cCstXml)
	method cstSemBase(cCst)
	method cstOutroGrupo(cCst)

endClass

/*/{Protheus.doc} newDHLSafxRtc
Construtor. Resolve por parametro os codigos de tributo do Configurador, de
modo que a definicao da area fiscal seja aplicada sem recompilar, e resolve
pelo dicionario os campos da CJ3 que compoem o cClassTrib.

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

	// cClassTrib: o codigo de classificacao tributaria tem SEIS digitos e a CJ3
	// NAO o guarda em um campo so. Os tres primeiros digitos sao o proprio CST
	// e ficam em CJ3_CST; os tres ultimos em CJ3_CCT ("CCT IBS/CBS"). O codigo
	// completo existe no cadastro do Configurador (CJ2_CSTCCT), e os gatilhos da
	// escrituracao o quebram nos dois campos do item.
	//
	// Por isso o default e a COMPOSICAO dos dois, e nao um campo unico: ate
	// 30/12/2026 a rotina esperava que ZZ_SFXCCLT apontasse um campo com o
	// cClassTrib inteiro - campo que nao existe. O parametro ficava vazio e as
	// posicoes 28 (SAFX3008) e 38 (SAFX3007) saiam em branco em TODA nota,
	// cancelada ou nao.
	//
	// ZZ_SFXCCLT continua valendo como override. Aceita somente nome de campo
	// que exista no SX3 e pertenca a CJ3 - whitelist pelo dicionario, nao
	// concatenacao livre (CA2050). Campo com menos de RTC_TAM_CLASTRIB posicoes
	// e tratado como os tres ultimos digitos e sai concatenado ao CJ3_CST, de
	// modo que apontar o parametro para CJ3_CCT tambem produza o codigo completo.
	//
	// A existencia e verificada por fldInSx3(), e nao por TamSX3(): TamSX3
	// devolve array de tres elementos tambem para campo inexistente, e o
	// Empty() do teste anterior nunca dava verdadeiro.
	cFldCls := Upper(AllTrim(GetNewPar(RTC_PAR_CCLASTR, "")))

	if Empty(cFldCls) .or. Left(cFldCls,4) != "CJ3_" .or. !::fldInSx3(cFldCls)
		cFldCls := RTC_FLD_CLS_CCT
	endIf

	::cFldCls  := ""
	::lClsFull := .F.

	if ::fldInSx3(cFldCls)
		::lClsFull := ( TamSX3(cFldCls)[1] >= RTC_TAM_CLASTRIB )
		// so compoe se o CST tambem estiver no dicionario; campo que ja traz os
		// seis digitos nao depende dele
		if ::lClsFull .or. ::fldInSx3(RTC_FLD_CLS_CST)
			::cFldCls := cFldCls
		endIf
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

O cClassTrib do nivel interno nao e uma coluna da CJ3: e a COMPOSICAO de
CJ3_CST com CJ3_CCT, montada por colClasTrib(), porque o codigo de seis digitos
nao existe inteiro em nenhum campo do item.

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
		cColCls := " (SELECT MAX("+::colClasTrib("CJ3CLS")+") FROM "+RetSqlName("CJ3")+" CJ3CLS "+;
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

ONDE A REGRA DE 24/12 AINDA PODE ERRAR
--------------------------------------
A regra de 24/12 era "vale a linha que apurou (VALOR <> 0 OU ALIQ <> 0)", e o
desempate DENTRO desse conjunto continuava sendo o MAX - ou seja, ordem de
texto. Quando a parcela nao tributada carrega a ALIQUOTA DE REFERENCIA com
valor zerado, as DUAS linhas da sigla entram no nivel 1 e o MAX elege '410' de
novo:

  TRIB=CBSFED  ALIQ=10,40  VALOR=90,90  CST=000   <- apurou
  TRIB=CBSFED  ALIQ=10,40  VALOR= 0,00  CST=410   <- so a aliquota de referencia

E no item SEM valor nenhum, se a linha de CST 000 tiver aliquota e a de 410
nao, o nivel 1 elegeria '000' num item que nao tem IBS/CBS a informar.

ALIQUOTA NAO E APURACAO. Ter aliquota diz qual seria a conta; so o VALOR diz
que a conta foi feita. Por isso a aliquota saiu do criterio.

Nota sobre a validacao de 30/12/2026: naquela nota as linhas nao tributadas
estavam com aliquota E valor zerados, logo a regra de 24/12 ja bastaria - o CST
invertido que apareceu veio de estar compilado o binario de 18/12, com MAX
simples. O endurecimento abaixo e defesa para a configuracao em que a linha nao
tributada traz aliquota, nao correcao daquele caso.

A REGRA
-------
  1. vale a linha que apurou VALOR e cujo CST tem grupo gIBSCBS. Esse e o
     desempate que faltava: se apurou valor, o CST NAO pode ser um CST sem base
     - 400, 410 e 820 nao tem valor a informar, por definicao da NT 2025.002;
  2. nao havendo, vale a linha que apurou valor, qualquer que seja o CST;
  3. nao havendo valor em nenhuma linha, vale qualquer linha da sigla - e ai o
     CST sem base vence pelo MAX e esta CORRETO, porque o item realmente nao
     tem IBS/CBS a informar;
  4. nao havendo conteudo, branco.

O nivel 1 usa a mesma lista de RTC_CST_SEM_BASE que cstSemBase() consulta, por
cstSemBaseSql(), para que a decisao de "qual CST vale" e a de "zerar ou nao"
nunca divirjam.

O NULLIF(RTRIM(...), '') converte "so espacos" em nulo para que o COALESCE
caia para o proximo nivel. Em Oracle o RTRIM de brancos ja devolve nulo; o
NULLIF mantem o mesmo comportamento nos demais bancos, onde devolveria string
vazia e venceria o COALESCE indevidamente.

@type   method
@author Pablo Regis
@since  24/12/2026
@history 30/12/2026, Pablo Regis, a aliquota saiu do criterio e entrou o
         desempate pelo grupo do CST - correcao do CST invertido entre itens
@param  cCond,   character, condicao que identifica a sigla no nivel interno
@param  cColuna, character, coluna do nivel interno: "CST" ou "CLSTRIB"
@return character, fragmento SQL da coluna agregada
/*/
method colApurado(cCond,cColuna) class DHLSafxRtc

	local cSql := ""

	default cCond   := ""
	default cColuna := "CST"

	cSql := " COALESCE( NULLIF(RTRIM(MAX(CASE WHEN "+cCond+" "+;
	        "                         AND RTCX.VALOR <> 0 "+;
	        "                         AND RTRIM(RTCX.CST) NOT IN ("+::cstSemBaseSql()+") "+;
	        "                        THEN RTCX."+cColuna+" ELSE ' ' END)), '') "+;
	        "         , NULLIF(RTRIM(MAX(CASE WHEN "+cCond+" "+;
	        "                         AND RTCX.VALOR <> 0 "+;
	        "                        THEN RTCX."+cColuna+" ELSE ' ' END)), '') "+;
	        "         , NULLIF(RTRIM(MAX(CASE WHEN "+cCond+" "+;
	        "                        THEN RTCX."+cColuna+" ELSE ' ' END)), '') "+;
	        "         , ' ' ) "

return cSql

/*/{Protheus.doc} cstSemBaseSql
Lista de CST sem grupo gIBSCBS no formato de clausula IN, a partir do mesmo
define que cstSemBase() consulta (RTC_CST_SEM_BASE).

Uma unica origem para as duas decisoes: a que escolhe o CST do item e a que
zera base, aliquota e valor. Lista repetida em dois lugares e lista que um dia
diverge.

@type   method
@author Pablo Regis
@since  30/12/2026
@return character, literais separados por virgula (ex.: '400','410','820')
/*/
method cstSemBaseSql() class DHLSafxRtc

	local aCst := {}
	local cIn  := ""
	local cVal := ""
	local nI   := 0

	aCst := StrTokArr(RTC_CST_SEM_BASE, "|")

	for nI := 1 to Len(aCst)

		cVal := AllTrim(aCst[nI])

		if Empty(cVal)
			loop
		endIf

		if !Empty(cIn)
			cIn += ","
		endIf

		cIn += "'" + cVal + "'"
	next nI

	// sem lista a clausula IN nao compila; a sentinela nao casa com nenhum CST
	if Empty(cIn)
		cIn := "'" + RTC_TRIB_NAOCFG + "'"
	endIf

return cIn

/*/{Protheus.doc} colClasTrib
Expressao SQL que monta o cClassTrib de SEIS digitos a partir da CJ3, para ser
lida dentro do nivel interno de qryTribItens().

A CJ3 nao tem um campo com o codigo completo: os tres primeiros digitos sao o
CST e ficam em CJ3_CST, e os tres ultimos em CJ3_CCT ("CCT IBS/CBS"). O codigo
inteiro so existe no cadastro do Configurador (CJ2_CSTCCT), de onde os gatilhos
da escrituracao alimentam os dois campos do item.

Os dois pedacos saem do MESMO registro da CJ3 de proposito - concatenar
MAX(CJ3_CST) com MAX(CJ3_CCT) poderia juntar o CST de um registro com o
complemento de outro quando a linha da F2D tem mais de uma CJ3.

Codigo pela metade nao e cClassTrib valido e seria criticado na importacao,
entao falta um dos dois pedacos e a expressao devolve branco. O
NULLIF(RTRIM(..),'') vira nulo tanto no Oracle - onde o RTRIM de brancos ja
devolve nulo - quanto nos demais bancos, onde devolveria string vazia.

Campo apontado por ZZ_SFXCCLT com RTC_TAM_CLASTRIB posicoes ou mais ja traz o
codigo completo e sai sozinho, sem concatenacao.

@type   method
@author Pablo Regis
@since  30/12/2026
@param  cAlias, character, alias da CJ3 na subconsulta (default "CJ3CLS")
@return character, expressao SQL com o cClassTrib
/*/
method colClasTrib(cAlias) class DHLSafxRtc

	local cCct := ""
	local cCst := ""

	default cAlias := "CJ3CLS"

	cCct := cAlias + "." + ::cFldCls
	cCst := cAlias + "." + RTC_FLD_CLS_CST

	if ::lClsFull
		return cCct
	endIf

return " CASE WHEN NULLIF(RTRIM("+cCst+"), '') IS NULL "+;
       "        OR NULLIF(RTRIM("+cCct+"), '') IS NULL "+;
       "      THEN ' ' "+;
       "      ELSE CONCAT(RTRIM("+cCst+"), RTRIM("+cCct+")) END "

/*/{Protheus.doc} fldInSx3
Indica se um campo existe no dicionario (SX3).

Nao se usa TamSX3() para isso: ela devolve array de tres elementos tambem para
campo inexistente, de modo que Empty(TamSX3(cCampo)) nunca da verdadeiro e o
campo errado passaria pela whitelist. GetSx3Cache e a mesma leitura que o
hasCstXml() ja fazia.

@type   method
@author Pablo Regis
@since  30/12/2026
@param  cField, character, nome do campo (ex.: "CJ3_CCT")
@return logical, .T. quando o campo existe no SX3
/*/
method fldInSx3(cField) class DHLSafxRtc

	default cField := ""

	if Empty(cField)
		return .F.
	endIf

return !Empty(GetSx3Cache(AllTrim(cField), "X3_CAMPO"))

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
Indica se o cClassTrib tem origem no dicionario desta base.

Verdadeiro no caso normal: os campos CJ3_CST e CJ3_CCT existem e a rotina
compoe os seis digitos. Falso so quando o dicionario nao tem CJ3_CCT (ou o
campo apontado por ZZ_SFXCCLT) - ai as posicoes 28 e 38 saem em branco, como
antes, e o log de abertura registra a ausencia.

@type   method
@author Pablo Regis
@since  23/11/2026
@history 30/12/2026, Pablo Regis, deixou de depender de ZZ_SFXCCLT preenchido
@return logical, .T. quando ha campo de classificacao tributaria no SX3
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

	if ::hasClassTrib() .and. ::lClsFull
		cMsg += " cClassTrib=" + ::cFldCls
	elseIf ::hasClassTrib()
		cMsg += " cClassTrib=" + RTC_FLD_CLS_CST + "+" + ::cFldCls
	else
		cMsg += " cClassTrib=<" + RTC_FLD_CLS_CCT + " inexistente no SX3 - posicoes 30 e 38 saem em branco>"
	endIf

	if ::hasCstXml()
		cMsg += " CST-XML=" + RTC_FLD_CSTXML
	else
		cMsg += " CST-XML=<" + RTC_FLD_CSTXML + " inexistente no SX3 - sem fallback de CST nas entradas>"
	endIf

	FWLogMsg("INFO", , "BusinessObject", FunName(), "", "01", cMsg, 0, 0, {})

return
