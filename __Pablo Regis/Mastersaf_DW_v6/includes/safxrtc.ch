// Colunas e parametros da leitura dos tributos da Reforma Tributaria
// (Configurador de Tributos - F2D / CJ3) para a familia SAFX.
//
// Usado por DHLSafxRtc.prw (monta a SQL) e pelas classes DHLSafx3007 /
// DHLSafx3008 (leem os valores do cursor). Os nomes tem no maximo 8
// caracteres de proposito: colunas de query via TOPCONN viram nomes de campo
// de alias, limitados a 10 caracteres.
//
// Pablo Regis 23/11/2026

// chave de ligacao com a SFT (FT_IDTRIB) / SD1-SD2 (D1_IDTRIB / D2_IDTRIB)
#define RTC_COL_IDREL     "IDREL"

// IBS estadual
#define RTC_COL_BAS_UF    "RTCBASUF"
#define RTC_COL_ALQ_UF    "RTCALQUF"
#define RTC_COL_VLR_UF    "RTCVLRUF"
#define RTC_COL_CST_UF    "RTCCSTUF"

// IBS municipal
#define RTC_COL_BAS_MU    "RTCBASMU"
#define RTC_COL_ALQ_MU    "RTCALQMU"
#define RTC_COL_VLR_MU    "RTCVLRMU"
#define RTC_COL_CST_MU    "RTCCSTMU"

// CBS
#define RTC_COL_BAS_CB    "RTCBASCB"
#define RTC_COL_ALQ_CB    "RTCALQCB"
#define RTC_COL_VLR_CB    "RTCVLRCB"
#define RTC_COL_CST_CB    "RTCCSTCB"

// Imposto Seletivo
#define RTC_COL_BAS_IS    "RTCBASIS"
#define RTC_COL_ALQ_IS    "RTCALQIS"
#define RTC_COL_VLR_IS    "RTCVLRIS"
#define RTC_COL_CST_IS    "RTCCSTIS"

// Classificacao tributaria (cClassTrib) da CJ3.
// Duas colunas, e nao uma: o leiaute oficial pede o cClassTrib do IBS/CBS
// (SAFX3007 posicao 38, SAFX3008 posicao 28) separado do cClassTrib do
// Imposto Seletivo (SAFX3007 posicao 30, SAFX3008 posicao 20).
#define RTC_COL_CLS_IC    "RTCCLSIC"
#define RTC_COL_CLS_IS    "RTCCLSIS"

// Campos da CJ3 que COMPOEM o cClassTrib. O codigo de classificacao tributaria
// da NT 2025.002 tem SEIS digitos, e os tres primeiros sao o proprio CST
// (cClassTrib 000001 -> CST 000). A CJ3 nao guarda os seis juntos: o
// Configurador grava o codigo completo no cadastro (CJ2_CSTCCT) e os gatilhos
// da escrituracao do item o quebram em CJ3_CST (os tres primeiros) e CJ3_CCT
// ("CCT IBS/CBS", os tres ultimos).
//
// Era dai que vinha a posicao 28 / 38 em branco em TODA nota, cancelada ou nao:
// ZZ_SFXCCLT pedia "o campo da CJ3 que guarda o cClassTrib", campo que nao
// existe, entao o parametro ficava vazio e a coluna saia com branco.
#define RTC_FLD_CLS_CST   "CJ3_CST"
#define RTC_FLD_CLS_CCT   "CJ3_CCT"

// Tamanho do cClassTrib completo. Campo apontado por ZZ_SFXCCLT com tamanho
// MENOR que este e tratado como os tres ultimos digitos e sai concatenado ao
// CJ3_CST - assim apontar o parametro para CJ3_CCT tambem produz os seis.
#define RTC_TAM_CLASTRIB  6

// ---------------------------------------------------------------------------
// Colunas auxiliares do cursor de itens do SAFX3007MSDW (nao vem da F2D).
// Incluidas em 18/12/2026 para corrigir a unidade de medida (SAFX3008 posicao
// 17) e a chave do DF-e referenciado (SAFX3007 posicao 107 / SAFX3008 posicao
// 104), que saiam divergentes da SAFX08 e em branco.
// ---------------------------------------------------------------------------

// Unidade comercial do item (D1_UM / D2_UM) - e a que a SAFX08 exporta
#define RTC_COL_UMCOM     "RTCUMCOM"

// Indicador de unidade de medida da NF-e no vinculo do produto com o
// participante (A5_UMNFE / A7_UMNFE). "2" manda usar a segunda unidade
#define RTC_COL_UMNFE     "RTCUMNFE"

// Segunda unidade de medida do produto (B1_SEGUM)
#define RTC_COL_SEGUM     "RTCSEGUM"

// Nota de entrada emitida em formulario proprio (F1_FORMUL)
#define RTC_COL_FORMUL    "RTCFORML"

// Chave de acesso do DF-e referenciado pelo item (SF2/SF1 do documento de
// origem gravado em FT_NFORI / FT_SERORI)
#define RTC_COL_CHVREF    "RTCCHVRF"

// CST do IBS/CBS lido do XML da NF-e de entrada (D1_ZZCSTIB, gravado pelo
// ProcTaxes.prw). Usado como fallback quando a CJ3 nao devolve o CST
#define RTC_COL_CSTXML    "RTCCSTXM"
#define RTC_FLD_CSTXML    "D1_ZZCSTIB"

// Valor de A5_UMNFE / A7_UMNFE que manda usar a segunda unidade de medida
#define RTC_UMNFE_SEGUNDA "2"

// Valor de F1_FORMUL que indica formulario proprio
#define RTC_FORMUL_SIM    "S"

// ---------------------------------------------------------------------------
// CST do IBS/CBS - tabela de CST v1.71 da NT 2025.002
// ---------------------------------------------------------------------------
// CST que NAO tem o grupo gIBSCBS no XML: nao ha base, aliquota nem valor de
// IBS/CBS a informar e o esperado no arquivo e ZERO. Mesma classificacao que o
// DHLTaxes.prw aplica na validacao do XML de entrada (metodo hasGIBSCBS).
// As listas usam o pipe tambem nas pontas: a comparacao e feita como
// "|"+cCst+"|" $ lista, para que um CST de dois digitos nao case por pedaco
// com um de tres (ex.: "10" dentro de "410").
#define RTC_CST_SEM_BASE   "|400|410|820|"

// CST cujos valores vem em OUTRO grupo do XML - 620 (gIBSCBSMono), 800
// (gTransfCred), 810 (gCredPresIBSZFM) e 811 (gAjusteCompet). Esta rotina nao
// exporta esses grupos (PEND-16 / PEND-23), entao o item e registrado em log
// em vez de sair com valor que o importador nao sabe conciliar.
#define RTC_CST_OUTRO_GRP  "|620|800|810|811|"

// Valor de F2B_ALTERA que identifica o registro vigente da regra de calculo.
// Mesmo criterio do ERBFIS01.prw (Conciliacao Livro Fiscal) na traducao de
// F2B_REGRA para F2B_TRIB.
#define RTC_F2B_VIGENTE   "2"

// Sentinela usada no lugar de um codigo de tributo nao configurado. Sem ela a
// comparacao viraria TRIB = '' e, em banco que nao equipara string vazia a
// nulo, todo registro da F2D com tributo em branco entraria como se fosse o
// tributo nao configurado.
#define RTC_TRIB_NAOCFG   "<NAOCFG>"

// Parametros (SX6) e defaults. Os tres primeiros ja existem no projeto,
// usados tambem pelo DHLIdManager.prw.
//
// O default e a SIGLA do tributo, nao o codigo da regra de calculo.
//
// Na F2B, F2B_TRIB guarda a sigla e F2B_REGRA o codigo da regra, numa relacao
// 1:N: um tributo pode ter varias regras de calculo, mas uma regra pertence a
// um unico tributo. Logo nenhum codigo de regra representa o tributo - filtrar
// a F2D por um deles perde, em silencio, todo item apurado pelas outras regras.
//
// ATENCAO - os defaults eram TR0002 / TR0003 / TR0001, que sao codigos de
// REGRA. Passaram a ser as siglas porque o dicionario descreve F2D_TRIB como
// "Sigla do Tributo" e a F2D nao tem campo de regra. O DHLSafxRtc tolera as
// duas gravacoes (ver qryTribItens), mas o default correto e a sigla.
//
// Siglas padrao TOTVS: IBSEST = Id. 000060, IBSMUN = 000061, CBSFED = 000062.
#define RTC_PAR_TRIB_UF   "ZZ_TRIBSUF"
#define RTC_DEF_TRIB_UF   "IBSEST"
#define RTC_PAR_TRIB_MU   "ZZ_TRIBSMU"
#define RTC_DEF_TRIB_MU   "IBSMUN"
#define RTC_PAR_TRIB_CB   "ZZ_TRIBCBS"
#define RTC_DEF_TRIB_CB   "CBSFED"
#define RTC_PAR_TRIB_IS   "ZZ_TRIBSEL"

// Campo da CJ3 com a classificacao tributaria. NAO precisa ser preenchido: o
// default e a composicao RTC_FLD_CLS_CST + RTC_FLD_CLS_CCT. Serve de override
// para base em que exista campo proprio com o codigo completo.
#define RTC_PAR_CCLASTR   "ZZ_SFXCCLT"

// Composicao do valor total da nota com IBS/CBS/IS (SAFX3007 posicao 130).
// Incluido em 18/12/2026, PEND-18.
//
//   "1" (default, comportamento anterior) - F3_VALCONT nao contem os tributos
//       da Reforma e a rotina soma IBS + CBS + IS ao valor contabil;
//   "2" - F3_VALCONT ja contem os tributos (caso o IBS/CBS esteja indo para
//       vOutro e o valor contabil do livro tenha sido regravado), e a rotina
//       exporta o valor contabil sem somar nada.
//
// Sem o parametro a soma e incondicional e, no dia em que o F3_VALCONT passar
// a incluir os tributos, a posicao 130 os conta DUAS vezes sem nenhum aviso.
#define RTC_PAR_TOTNOTA   "ZZ_SFX3TOT"
#define RTC_DEF_TOTNOTA   "1"
#define RTC_TOTNOTA_SOMA  "1"

// Alias da tabela derivada com os tributos pre-agregados
#define RTC_ALIAS_AGREG   "RTC"
