// Layout Mastersaf / ONESOURCE Tax One - SAFX3008
// Itens do documento fiscal - Reforma Tributaria
//
// ===========================================================================
// LEIAUTE OFICIAL - 125 posicoes
// ===========================================================================
// Mesma origem e mesmas observacoes do safx3007.ch:
//   __Pablo Regis/Mastersaf_DW/DHL - SAFX 3008 e 3007_v4.csv
//
// A chave do item (1 a 18) e identica a da SAFX08 (safx08.ch:4-21), inclusive
// na ordem, mas COD_PRODUTO e COD_BEM passaram a 60 posicoes - eram 35 e 30.
//
// Prefixo F3008_ pelo mesmo motivo descrito no safx3007.ch.
//
// ---------------------------------------------------------------------------
// MUDANCAS DO LEIAUTE v4 (releases 288.0.0 ate 326.0.1) EM RELACAO AO ANTERIOR
// ---------------------------------------------------------------------------
//   1. +37 posicoes no fim (89 a 125). As 88 primeiras nao mudaram de posicao,
//      nome, tamanho nem obrigatoriedade - a expansao e aditiva;
//   2. PENDENCIA EST-04 RESOLVIDA. O leiaute anterior nao detalhava IBS
//      municipal por item: aliquota, valor, diferimento, reducao e tributacao
//      regular municipais existiam somente na SAFX3007, e no item o municipal
//      aparecia apenas no bloco de compras governamentais (83 e 84). A v4
//      incluiu o bloco completo nas posicoes 107 a 116 (release 326.0.1, OS
//      MFS-1300521). O municipal NAO entrou em um leiaute 3009 separado, como
//      uma revisao intermediaria do manual chegou a sugerir;
//   3. QTD_TRIB_IS (26), QTD_TRIB_MONO_IBS_CBS (62), QTD_TRIB_RET_MONO_IBS_CBS
//      (67) e QTD_TRIB_RET_ANT_IBS_CBS (72) CONTINUAM 011V004 -> {pos,15,4}.
//      A revisao v3 os havia ampliado para 015V004 e a v4 reverteu;
//   4. novo formato de tamanho 003V002 -> {pos,5,2}, usado pelos percentuais de
//      devolucao (97, 98 e 116).
//
// Pablo Regis 23/11/2026 - leiaute preliminar
// Pablo Regis 11/12/2026 - reescrito conforme o manual oficial
// Pablo Regis 15/12/2026 - atualizado para o leiaute v4 (125 posicoes)
// ===========================================================================

// ---------------------------------------------------------------------------
// 1 a 18 - Chave de ligacao com a SAFX08 - identica a dela
// ---------------------------------------------------------------------------
#define F3008_COD_EMPRESA                      {1,3}
#define F3008_COD_ESTAB                        {2,6}
#define F3008_DATA_FISCAL                      {3,8}
#define F3008_MOVTO_E_S                        {4,1}
#define F3008_NORM_DEV                         {5,1}
#define F3008_COD_DOCTO                        {6,5}
#define F3008_IND_FIS_JUR                      {7,1}
#define F3008_COD_FIS_JUR                      {8,14}
#define F3008_NUM_DOCFIS                       {9,12}
#define F3008_SERIE_DOCFIS                     {10,3}
#define F3008_SUB_SERIE_DOCFIS                 {11,2}
#define F3008_IND_BEM_PATR                     {12,1}
#define F3008_IND_PRODUTO                      {13,1}
#define F3008_COD_PRODUTO                      {14,60}
#define F3008_COD_BEM                          {15,60}
#define F3008_COD_INC_BEM                      {16,6}
#define F3008_COD_UND_PADRAO                   {17,8}
#define F3008_NUM_ITEM                         {18,5}

// ---------------------------------------------------------------------------
// 19 a 26 - Imposto Seletivo
// ---------------------------------------------------------------------------
#define F3008_CST_IS                           {19,3}
#define F3008_CCLASS_IS                        {20,6}
#define F3008_BC_IS                            {21,17,2}
#define F3008_ALIQ_IS                          {22,7,4}
#define F3008_ALIQ_ESP_UNID_MED_APR_IS         {23,7,4}
#define F3008_VLR_IS                           {24,17,2}
#define F3008_UNID_MED_TRIBUT_IS               {25,6}
#define F3008_QTD_TRIB_IS                      {26,15,4}

// ---------------------------------------------------------------------------
// 27 a 30 - IBS e CBS - base, CST e classificacao comuns
// ---------------------------------------------------------------------------
#define F3008_CST_IBS_CBS                      {27,3}
#define F3008_CCLASS_IBS_CBS                   {28,6}
#define F3008_BC_IBS_CBS                       {29,17,2}
#define F3008_VLR_MON_DOCREF_N_INC_IBS_CBS     {30,17,2}

// ---------------------------------------------------------------------------
// 31 a 37 - IBS de competencia da UF
// ---------------------------------------------------------------------------
#define F3008_ALIQ_IBS_UF                      {31,7,4}
#define F3008_VLR_IBS_UF                       {32,17,2}
#define F3008_PERC_DIF_IBS_UF                  {33,7,4}
#define F3008_VLR_DIF_IBS_UF                   {34,17,2}
#define F3008_VLR_TRIB_DEV_IBS_UF              {35,17,2}
#define F3008_PERC_RED_ALIQ_IBS_UF             {36,7,4}
#define F3008_ALIQ_EFET_IBS_UF                 {37,7,4}

// ---------------------------------------------------------------------------
// 38 a 45 - CBS
// ---------------------------------------------------------------------------
#define F3008_ALIQ_CBS                         {38,7,4}
#define F3008_VLR_CBS                          {39,17,2}
#define F3008_PERC_DIF_CBS                     {40,7,4}
#define F3008_VLR_DIF_CBS                      {41,17,2}
#define F3008_VLR_BRUTO_CBS                    {42,17,2}
#define F3008_VLR_TRIB_DEV_CBS                 {43,17,2}
#define F3008_PERC_RED_ALIQ_CBS                {44,7,4}
#define F3008_ALIQ_EFET_CBS                    {45,7,4}

// ---------------------------------------------------------------------------
// 46 a 51 - Tributacao regular
// ---------------------------------------------------------------------------
#define F3008_CST_TRIB_REG_IBS_CBS             {46,3}
#define F3008_CCLASS_TRIB_REG_IBS_CBS          {47,6}
#define F3008_ALIQ_TRIB_REG_IBS_UF             {48,7,4}
#define F3008_VLR_TRIB_REG_TRIB_IBS_UF         {49,17,2}
#define F3008_ALIQ_TRIB_REG_CBS                {50,7,4}
#define F3008_VLR_TRIB_REG_TRIB_CBS            {51,17,2}

// ---------------------------------------------------------------------------
// 52 a 61 - Credito presumido de IBS e de CBS
// ---------------------------------------------------------------------------
#define F3008_CCLASS_CRED_PRES_IBS             {52,3}
#define F3008_PERC_CRED_PRES_IBS               {53,7,4}
#define F3008_ALIQ_CRED_PRES_IBS               {54,7,4}
#define F3008_VLR_CRED_PRES_IBS                {55,17,2}
#define F3008_VLR_CRED_PRES_C_SUS_IBS          {56,17,2}
#define F3008_CCLASS_CRED_PRES_CBS             {57,3}
#define F3008_PERC_CRED_PRES_CBS               {58,7,4}
#define F3008_ALIQ_CRED_PRES_CBS               {59,7,4}
#define F3008_VLR_CRED_PRES_CBS                {60,17,2}
#define F3008_VLR_CRED_PRES_C_SUS_CBS          {61,17,2}

// ---------------------------------------------------------------------------
// 62 a 80 - Monofasia AD REM - quantidade, retencao e diferimento
//
// Variante que multiplica QUANTIDADE por aliquota especifica. A variante ad
// valorem, incluida pela v4, esta nas posicoes 117 a 125. Sao blocos
// independentes e nao se somam.
// ---------------------------------------------------------------------------
#define F3008_QTD_TRIB_MONO_IBS_CBS            {62,15,4}
#define F3008_ALIQ_AD_REM_IBS                  {63,7,4}
#define F3008_ALIQ_AD_REM_CBS                  {64,7,4}
#define F3008_VLR_MONO_IBS                     {65,17,2}
#define F3008_VLR_MONO_CBS                     {66,17,2}
#define F3008_QTD_TRIB_RET_MONO_IBS_CBS        {67,15,4}
#define F3008_ALIQ_AD_REM_RET_IBS              {68,7,4}
#define F3008_VLR_MONO_RET_IBS                 {69,17,2}
#define F3008_ALIQ_AD_REM_RET_CBS              {70,7,4}
#define F3008_VLR_MONO_RET_CBS                 {71,17,2}
#define F3008_QTD_TRIB_RET_ANT_IBS_CBS         {72,15,4}
#define F3008_ALIQ_AD_REM_RET_ANT_IBS          {73,7,4}
#define F3008_VLR_RET_ANT_IBS                  {74,17,2}
#define F3008_ALIQ_AD_REM_RET_ANT_CBS          {75,7,4}
#define F3008_VLR_RET_ANT_CBS                  {76,17,2}
#define F3008_PERC_DIF_MONO_IBS                {77,7,4}
#define F3008_VLR_MONO_DIF_IBS                 {78,17,2}
#define F3008_PERC_DIF_MONO_CBS                {79,7,4}
#define F3008_VLR_MONO_DIF_CBS                 {80,17,2}

// ---------------------------------------------------------------------------
// 81 a 86 - Compras governamentais
// ---------------------------------------------------------------------------
#define F3008_ALIQ_IBS_UF_COMPRA_GOVERN        {81,7,4}
#define F3008_VLR_IBS_UF_COMPRA_GOVERN         {82,17,2}
#define F3008_ALIQ_IBS_MUN_COMPRA_GOVERN       {83,7,4}
#define F3008_VLR_IBS_MUN_COMPRA_GOVERN        {84,17,2}
#define F3008_ALIQ_CBS_COMPRA_GOVERN           {85,7,4}
#define F3008_VLR_CBS_COMPRA_GOVERN            {86,17,2}

// ---------------------------------------------------------------------------
// 87 a 87 - Valor do item
// ---------------------------------------------------------------------------
#define F3008_VLR_TOT_ITEM                     {87,17,2}

// ---------------------------------------------------------------------------
// 88 a 88 - Item do documento referenciado
// ---------------------------------------------------------------------------
#define F3008_NUM_ITEM_DOC_REFER               {88,3}

// ===========================================================================
// 89 a 125 - POSICOES INCLUIDAS PELO LEIAUTE v4
// ===========================================================================

// ---------------------------------------------------------------------------
// 89 a 96 - Campos reservados (FLEXFIELD) - release 322.0.0, OS MFS-1141061
//
// Uso exclusivo do cliente em processo customizado: o manual nao atribui
// conteudo a nenhum deles. Sao 5 alfanumericos de 50 e 3 numericos 015V002,
// identicos aos do cabecalho (safx3007.ch, 131 a 138).
// ---------------------------------------------------------------------------
#define F3008_DSC_RESERVADO1                   {89,50}
#define F3008_DSC_RESERVADO2                   {90,50}
#define F3008_DSC_RESERVADO3                   {91,50}
#define F3008_DSC_RESERVADO4                   {92,50}
#define F3008_DSC_RESERVADO5                   {93,50}
#define F3008_DSC_RESERVADO6                   {94,17,2}
#define F3008_DSC_RESERVADO7                   {95,17,2}
#define F3008_DSC_RESERVADO8                   {96,17,2}

// ---------------------------------------------------------------------------
// 97 a 98 - Percentual de devolucao (cashback) - release 323.1.0, OS MFS-1195004
//
// Percentual de devolucao conforme LC 214/25 art. 118. O percentual municipal
// correspondente esta na posicao 116, junto com o bloco municipal.
// Formato 003V002 -> {pos,5,2}.
// ---------------------------------------------------------------------------
#define F3008_PERC_DEV_IBS_UF                  {97,5,2}
#define F3008_PERC_DEV_CBS                     {98,5,2}

// ---------------------------------------------------------------------------
// 99 a 100 - Antecipacao de pagamento - release 323.1.0, OS MFS-1195004
// ---------------------------------------------------------------------------
#define F3008_CHAVE_ANT_PAG                    {99,44}
#define F3008_NUM_ITEM_ANT_PAG                 {100,3}

// ---------------------------------------------------------------------------
// 101 a 102 - Estorno de IBS e de CBS - release 323.1.0, OS MFS-1202803
// ---------------------------------------------------------------------------
#define F3008_IBS_ESTORNADO                    {101,17,2}
#define F3008_CBS_ESTORNADO                    {102,17,2}

// ---------------------------------------------------------------------------
// 103 a 103 - Indicador de doacao - release 323.1.0, OS MFS-1156716
//
// Dominio: 0 operacao normal sem doacao, 1 operacao com doacao.
// Critica de erros do importador: 913309.
// ---------------------------------------------------------------------------
#define F3008_IND_DOACAO                       {103,1}

// ---------------------------------------------------------------------------
// 104 a 104 - DF-e referenciado no item - OS MFS-1266217
//
// Chave de acesso do DF-e referenciado pelo proprio item (grupo
// DFeReferenciado, tag chaveAcesso), em complemento ao NUM_ITEM_DOC_REFER (88).
// ---------------------------------------------------------------------------
#define F3008_CHAVE_DFE_REF_ITEM               {104,44}

// ---------------------------------------------------------------------------
// 105 a 106 - CBS de referencia em ALC / ZFM - release 325.1.1, OS MFS-1253848
//
// Aliquota e valor que a operacao teria FORA de area ou regime incentivado.
// Calculo do manual: vBC x (pAliq de referencia).
// ---------------------------------------------------------------------------
#define F3008_ALIQ_EFET_REG_CBS_ALC_ZFM        {105,7,4}
#define F3008_VLR_TRIB_REG_CBS_ALC_ZFM         {106,17,2}

// ---------------------------------------------------------------------------
// 107 a 116 - IBS de competencia do Municipio - release 326.0.1, OS MFS-1300521
//
// Bloco que resolve a pendencia EST-04: ate o leiaute anterior o IBS municipal
// nao era detalhado por item, so no cabecalho (safx3007.ch, 48 a 55 e 68 a 69).
// Mesma estrutura do bloco municipal do cabecalho, acrescida do percentual de
// devolucao (116).
// ---------------------------------------------------------------------------
#define F3008_ALIQ_IBS_MUN                     {107,7,4}
#define F3008_VLR_IBS_MUN                      {108,17,2}
#define F3008_PERC_DIF_IBS_MUN                 {109,7,4}
#define F3008_VLR_DIF_IBS_MUN                  {110,17,2}
#define F3008_VLR_TRIB_DEV_IBS_MUN             {111,17,2}
#define F3008_PERC_RED_ALIQ_IBS_MUN            {112,7,4}
#define F3008_ALIQ_EFET_IBS_MUN                {113,7,4}
#define F3008_ALIQ_TRIB_REG_IBS_MUN            {114,7,4}
#define F3008_VLR_TRIB_REG_TRIB_IBS_MUN        {115,17,2}
#define F3008_PERC_DEV_IBS_MUN                 {116,5,2}

// ---------------------------------------------------------------------------
// 117 a 125 - Monofasia AD VALOREM - release 326.0.0, OS MFS-1289373
//
// Variante percentual da monofasia: base em VALOR (e nao em quantidade, como
// no bloco ad rem das posicoes 62 a 80) multiplicada por aliquota ad valorem.
// Identica ao bloco do cabecalho (safx3007.ch, 143 a 151).
// ---------------------------------------------------------------------------
#define F3008_VLR_BC_MONO_IBS_CBS              {117,17,2}
#define F3008_ALIQ_AD_VAL_MONO_IBS_UF          {118,7,4}
#define F3008_VLR_MONO_IBS_UF                  {119,17,2}
#define F3008_ALIQ_AD_VAL_MONO_IBS_MUN         {120,7,4}
#define F3008_VLR_MONO_IBS_MUN                 {121,17,2}
#define F3008_ALIQ_AD_VAL_MONO_CBS             {122,7,4}
#define F3008_VLR_BC_RET_MONO_IBS_CBS          {123,17,2}
#define F3008_ALIQ_AD_VAL_RET_IBS              {124,7,4}
#define F3008_ALIQ_AD_VAL_RET_CBS              {125,7,4}

// quantidade de colunas
#define SAFX3008_POSICOES    125

// titulo do erro
#define SAFX3008_ERROR_TITLE     "Falha da Exportacao SAFX3008"
#define SAFX3008_ERROR_OBRIGAT   "Obrigatorio - "
#define SAFX3008_ERROR_NIL       " Posicao do layout nao preenchida pela rotina "

// Avisos de conferencia - a linha e gravada, mas o item fica registrado no log
// para que a area fiscal confira. Incluidos em 18/12/2026.
#define SAFX3008_AVISO_TITLE     "Conferencia da Exportacao SAFX3008"
#define SAFX3008_AVISO_CST_VAZIO "CST de IBS/CBS nao localizado na CJ3 nem no XML (D1_ZZCSTIB). As posicoes 27 a 29 e 31 a 39 saem sem CST e serao criticadas na importacao (critica 913267). "
#define SAFX3008_AVISO_CST_GRUPO "CST que leva os valores em grupo nao exportado por esta rotina (monofasia, transferencia de credito, credito presumido em ZFM ou ajuste de competencia) - conferir manualmente. CST: "

// Campos obrigatorios, conforme a marca (*) do manual: posicoes 1 a 9 e 12 a
// 18. Inalterado na v4 - nenhuma das 37 posicoes novas e obrigatoria.
//
// COD_BEM (15) e COD_INC_BEM (16) ficam FORA da lista pelo proprio manual: com
// IND_BEM_PATR = "N" ele determina que os dois nao sejam preenchidos ("ao se
// informar N neste campo nao devem ser preenchidos os campos 15 e 16"). Como a
// interface exporta produto, e nao bem do ativo, exigi-los reprovaria toda
// linha. Mesmo tratamento que a SAFX08 ja da (DHLSafx08.prw:472-473).
#define VLD_3008_FIELD  {  {F3008_COD_EMPRESA    ,"CODIGO EMPRESA"},;
                           {F3008_COD_ESTAB      ,"CODIGO DO ESTABELECIMENTO"},;
                           {F3008_DATA_FISCAL    ,"DATA DA ESCRITA FISCAL"},;
                           {F3008_MOVTO_E_S      ,"MOVIMENTO ENTRADA/SAIDA"},;
                           {F3008_NORM_DEV       ,"NORMAL OU DEVOLUCAO"},;
                           {F3008_COD_DOCTO      ,"TIPO DO DOCUMENTO"},;
                           {F3008_IND_FIS_JUR    ,"INDICADOR PESSOA FISICA/JURIDICA"},;
                           {F3008_COD_FIS_JUR    ,"CODIGO DO DESTINATARIO/EMITENTE"},;
                           {F3008_NUM_DOCFIS     ,"NUMERO DO DOCUMENTO FISCAL"},;
                           {F3008_IND_BEM_PATR   ,"BEM PATRIMONIAL"},;
                           {F3008_IND_PRODUTO    ,"INDICADOR DO PRODUTO"},;
                           {F3008_COD_PRODUTO    ,"CODIGO DO PRODUTO"},;
                           {F3008_COD_UND_PADRAO ,"UNIDADE PADRAO"},;
                           {F3008_NUM_ITEM       ,"ITEM DA NOTA FISCAL"}  }

// Bem patrimonial (posicao 12): "S" associa o item a Tabela de Bens (SAFX13),
// "N" a Tabela de Produtos (SAFX2013). A interface exporta produto.
#define SAFX3008_BEM_PATRIM      "S"
#define SAFX3008_BEM_PRODUTO     "N"

// Item do documento referenciado (posicao 88): o manual determina "1" quando
// o documento referenciado nao tem item.
#define SAFX3008_ITEM_REF_UNICO  "1"

// Indicador de doacao (posicao 103), incluido pela v4.
#define SAFX3008_DOACAO_NAO      "0"
#define SAFX3008_DOACAO_SIM      "1"
