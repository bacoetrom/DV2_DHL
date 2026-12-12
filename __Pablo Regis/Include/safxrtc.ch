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

// Classificacao tributaria (cClassTrib) - campo da CJ3 definido em ZZ_SFXCCLT.
// Duas colunas, e nao uma: o leiaute oficial pede o cClassTrib do IBS/CBS
// (SAFX3007 posicao 38, SAFX3008 posicao 28) separado do cClassTrib do
// Imposto Seletivo (SAFX3007 posicao 30, SAFX3008 posicao 20).
#define RTC_COL_CLS_IC    "RTCCLSIC"
#define RTC_COL_CLS_IS    "RTCCLSIS"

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
#define RTC_PAR_CCLASTR   "ZZ_SFXCCLT"

// Alias da tabela derivada com os tributos pre-agregados
#define RTC_ALIAS_AGREG   "RTC"
