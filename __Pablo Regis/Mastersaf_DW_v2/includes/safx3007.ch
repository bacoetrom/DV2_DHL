// Layout Mastersaf / ONESOURCE Tax One - SAFX3007
// Documento fiscal (cabecalho) - Reforma Tributaria
//
// ===========================================================================
// LEIAUTE OFICIAL - 151 posicoes
// ===========================================================================
// Gerado a partir do manual recebido da Thomson Reuters:
//   __Pablo Regis/Mastersaf_DW/DHL - SAFX 3008 e 3007_v4.csv
// Conferencia campo a campo em:
//   plan/conformidade-leiaute-safx3007-3008-1.md
//
// A SAFX3007 e COMPLEMENTO da SAFX07, nao substituta: as posicoes 1 a 11 sao
// a chave de ligacao (mesma estrutura da SAFX08, com DATA_FISCAL na 3) e todo
// o restante e exclusivamente Reforma Tributaria. Dado do proprio documento -
// valor, CFOP, chave da NF-e, situacao, UF, municipio, frete, seguro e
// desconto - NAO existe neste leiaute: continua saindo pela SAFX07.
//
// Convencao de tamanho do manual: NNNVNN = inteiros V decimais. Portanto
// 003V002 -> {pos,5,2}, 003V004 -> {pos,7,4}, 015V002 -> {pos,17,2} e
// 011V004 -> {pos,15,4}, que e a mesma convencao dos demais includes da
// familia SAFX.
//
// Os defines usam o prefixo F3007_ de proposito: SAFX3007MSDW.prw inclui
// safx3007.ch e safx3008.ch no mesmo fonte e os nomes tecnicos colidem.
//
// ---------------------------------------------------------------------------
// MUDANCAS DO LEIAUTE v4 (releases 288.0.0 ate 326.0.1) EM RELACAO AO ANTERIOR
// ---------------------------------------------------------------------------
//   1. +21 posicoes no fim (131 a 151). As 130 primeiras nao mudaram de
//      posicao, nome, tamanho nem obrigatoriedade - a expansao e aditiva e nao
//      desloca nada do que ja era gerado;
//   2. CHAVE_DFE_REF (107) passou de tipo N para A no manual. Nada a alterar
//      aqui: o define so carrega posicao e tamanho, e a rotina sempre tratou a
//      chave como caractere;
//   3. os campos de quantidade (36, 82, 87 e 92) CONTINUAM 011V004 -> {pos,15,4}.
//      A revisao v3 do manual os havia ampliado para 015V004 ({pos,19,4}) e a
//      v4 reverteu. Os defines nunca chegaram a ser alterados, portanto estao
//      corretos tanto para a v4 quanto para o manual original;
//   4. as tabelas de dominio de TIPO_NF_DEBITO (17), TIPO_NF_CREDITO (18),
//      TIPO_OPERACAO (26) e TIPO_ENTE_GOVERN (27) foram revisadas - ver os
//      comentarios de cada grupo abaixo. Nenhum deles e emitido hoje pela
//      rotina (PEND-09 e PEND-10), logo a revisao nao muda o arquivo gerado.
//
// Pablo Regis 23/11/2026 - leiaute preliminar
// Pablo Regis 11/12/2026 - reescrito conforme o manual oficial
// Pablo Regis 15/12/2026 - atualizado para o leiaute v4 (151 posicoes)
// ===========================================================================

// ---------------------------------------------------------------------------
// 1 a 11 - Chave de ligacao com a SAFX07 - mesma estrutura da SAFX08
// ---------------------------------------------------------------------------
#define F3007_COD_EMPRESA                      {1,3}
#define F3007_COD_ESTAB                        {2,6}
#define F3007_DATA_FISCAL                      {3,8}
#define F3007_MOVTO_E_S                        {4,1}
#define F3007_NORM_DEV                         {5,1}
#define F3007_COD_DOCTO                        {6,5}
#define F3007_IND_FIS_JUR                      {7,1}
#define F3007_COD_FIS_JUR                      {8,14}
#define F3007_NUM_DOCFIS                       {9,12}
#define F3007_SERIE_DOCFIS                     {10,3}
#define F3007_SUB_SERIE_DOCFIS                 {11,2}

// ---------------------------------------------------------------------------
// 12 a 27 - Atributos da operacao introduzidos pela Reforma
// ---------------------------------------------------------------------------
#define F3007_COD_MUN_FT_GER_IBS_CBS           {12,7}
#define F3007_TIPO_CHAVE_DFE                   {13,1}
#define F3007_DESC_CHAVE_DFE                   {14,255}
#define F3007_FINALIDADE_EMISSAO_NFE           {15,1}
#define F3007_FINALIDADE_EMISSAO_NFSE          {16,1}
#define F3007_TIPO_NF_DEBITO                   {17,2}
#define F3007_TIPO_NF_CREDITO                  {18,2}
#define F3007_IND_OPER_FINAL                   {19,1}
#define F3007_IND_OPER_USO_CONS_PESSOAL        {20,1}
#define F3007_IND_OPER_FORNECIMENTO            {21,10}
#define F3007_IND_DESTINATARIO_SERVICO         {22,1}
#define F3007_IND_COMPRA_MOMENTO_OPER          {23,1}
#define F3007_IND_INTERM                       {24,1}
#define F3007_IND_COMPRA_GOVERN                {25,1}
#define F3007_TIPO_OPERACAO                    {26,1}
#define F3007_TIPO_ENTE_GOVERN                 {27,1}

// ---------------------------------------------------------------------------
// 28 a 28 - Compra governamental - reducao de aliquota
// ---------------------------------------------------------------------------
#define F3007_PERC_RED_ALIQ_COMPRA_GOVERN      {28,7,4}

// ---------------------------------------------------------------------------
// 29 a 36 - Imposto Seletivo
// ---------------------------------------------------------------------------
#define F3007_CST_IS                           {29,3}
#define F3007_CCLASS_IS                        {30,6}
#define F3007_BC_IS                            {31,17,2}
#define F3007_ALIQ_IS                          {32,7,4}
#define F3007_ALIQ_ESP_UNID_MED_APR_IS         {33,7,4}
#define F3007_VLR_IS                           {34,17,2}
#define F3007_UNID_MED_TRIBUT_IS               {35,6}
#define F3007_QTD_TRIB_IS                      {36,15,4}

// ---------------------------------------------------------------------------
// 37 a 40 - IBS e CBS - base, CST e classificacao comuns
// ---------------------------------------------------------------------------
#define F3007_CST_IBS_CBS                      {37,3}
#define F3007_CCLASS_IBS_CBS                   {38,6}
#define F3007_BC_IBS_CBS                       {39,17,2}
#define F3007_VLR_MON_DOCREF_N_INC_IBS_CBS     {40,17,2}

// ---------------------------------------------------------------------------
// 41 a 47 - IBS de competencia da UF
// ---------------------------------------------------------------------------
#define F3007_ALIQ_IBS_UF                      {41,7,4}
#define F3007_VLR_IBS_UF                       {42,17,2}
#define F3007_PERC_DIF_IBS_UF                  {43,7,4}
#define F3007_VLR_DIF_IBS_UF                   {44,17,2}
#define F3007_VLR_TRIB_DEV_IBS_UF              {45,17,2}
#define F3007_PERC_RED_ALIQ_IBS_UF             {46,7,4}
#define F3007_ALIQ_EFET_IBS_UF                 {47,7,4}

// ---------------------------------------------------------------------------
// 48 a 55 - IBS de competencia do Municipio
// ---------------------------------------------------------------------------
#define F3007_ALIQ_IBS_MUN                     {48,7,4}
#define F3007_VLR_IBS_MUN                      {49,17,2}
#define F3007_PERC_DIF_IBS_MUN                 {50,7,4}
#define F3007_VLR_DIF_IBS_MUN                  {51,17,2}
#define F3007_VLR_BRUTO_IBS_MUN                {52,17,2}
#define F3007_VLR_TRIB_DEV_IBS_MUN             {53,17,2}
#define F3007_PERC_RED_ALIQ_IBS_MUN            {54,7,4}
#define F3007_ALIQ_EFET_IBS_MUN                {55,7,4}

// ---------------------------------------------------------------------------
// 56 a 63 - CBS
// ---------------------------------------------------------------------------
#define F3007_ALIQ_CBS                         {56,7,4}
#define F3007_VLR_CBS                          {57,17,2}
#define F3007_PERC_DIF_CBS                     {58,7,4}
#define F3007_VLR_DIF_CBS                      {59,17,2}
#define F3007_VLR_BRUTO_CBS                    {60,17,2}
#define F3007_VLR_TRIB_DEV_CBS                 {61,17,2}
#define F3007_PERC_RED_ALIQ_CBS                {62,7,4}
#define F3007_ALIQ_EFET_CBS                    {63,7,4}

// ---------------------------------------------------------------------------
// 64 a 71 - Tributacao regular
// ---------------------------------------------------------------------------
#define F3007_CST_TRIB_REG_IBS_CBS             {64,3}
#define F3007_CCLASS_TRIB_REG_IBS_CBS          {65,6}
#define F3007_ALIQ_IBS_TRIB_REG_UF             {66,7,4}
#define F3007_VLR_TRIB_REG_TRIB_IBS_UF         {67,17,2}
#define F3007_ALIQ_TRIB_REG_IBS_MUN            {68,7,4}
#define F3007_VLR_TRIB_REG_TRIB_IBS_MUN        {69,17,2}
#define F3007_ALIQ_TRIB_REG_CBS                {70,7,4}
#define F3007_VLR_TRIB_REG_TRIB_CBS            {71,17,2}

// ---------------------------------------------------------------------------
// 72 a 81 - Credito presumido de IBS e de CBS
// ---------------------------------------------------------------------------
#define F3007_CCLASS_CRED_PRES_IBS             {72,3}
#define F3007_PERC_CRED_PRES_IBS               {73,7,4}
#define F3007_ALIQ_CRED_PRES_IBS               {74,7,4}
#define F3007_VLR_CRED_PRES_IBS                {75,17,2}
#define F3007_VLR_CRED_PRES_C_SUS_IBS          {76,17,2}
#define F3007_CCLASS_CRED_PRES_CBS             {77,3}
#define F3007_PERC_CRED_PRES_CBS               {78,7,4}
#define F3007_ALIQ_CRED_PRES_CBS               {79,7,4}
#define F3007_VLR_CRED_PRES_CBS                {80,17,2}
#define F3007_VLR_CRED_PRES_C_SUS_CBS          {81,17,2}

// ---------------------------------------------------------------------------
// 82 a 100 - Monofasia AD REM - quantidade, retencao e diferimento
//
// A monofasia tem duas variantes no leiaute: a ad rem, que multiplica
// QUANTIDADE por aliquota especifica (este bloco), e a ad valorem, que
// multiplica VALOR por aliquota percentual (143 a 151, incluida pela v4). Sao
// blocos independentes e nao se somam.
// ---------------------------------------------------------------------------
#define F3007_QTD_TRIB_MONO_IBS_CBS            {82,15,4}
#define F3007_ALIQ_AD_REM_IBS                  {83,7,4}
#define F3007_ALIQ_AD_REM_CBS                  {84,7,4}
#define F3007_VLR_MONO_IBS                     {85,17,2}
#define F3007_VLR_MONO_CBS                     {86,17,2}
#define F3007_QTD_TRIB_RET_MONO_IBS_CBS        {87,15,4}
#define F3007_ALIQ_AD_REM_RET_IBS              {88,7,4}
#define F3007_VLR_MONO_RET_IBS                 {89,17,2}
#define F3007_ALIQ_AD_REM_RET_CBS              {90,7,4}
#define F3007_VLR_MONO_RET_CBS                 {91,17,2}
#define F3007_QTD_TRIB_RET_ANT_IBS_CBS         {92,15,4}
#define F3007_ALIQ_AD_REM_RET_ANT_IBS          {93,7,4}
#define F3007_VLR_RET_ANT_IBS                  {94,17,2}
#define F3007_ALIQ_AD_REM_RET_ANT_CBS          {95,7,4}
#define F3007_VLR_RET_ANT_CBS                  {96,17,2}
#define F3007_PERC_DIF_MONO_IBS                {97,7,4}
#define F3007_VLR_MONO_DIF_IBS                 {98,17,2}
#define F3007_PERC_DIF_MONO_CBS                {99,7,4}
#define F3007_VLR_MONO_DIF_CBS                 {100,17,2}

// ---------------------------------------------------------------------------
// 101 a 106 - Compras governamentais
// ---------------------------------------------------------------------------
#define F3007_ALIQ_IBS_UF_COMPRA_GOVERN        {101,7,4}
#define F3007_VLR_IBS_UF_COMPRA_GOVERN         {102,17,2}
#define F3007_ALIQ_IBS_MUN_COMPRA_GOVERN       {103,7,4}
#define F3007_VLR_IBS_MUN_COMPRA_GOVERN        {104,17,2}
#define F3007_ALIQ_CBS_COMPRA_GOVERN           {105,7,4}
#define F3007_VLR_CBS_COMPRA_GOVERN            {106,17,2}

// ---------------------------------------------------------------------------
// 107 a 107 - DF-e referenciado
//
// Tipo A desde a release 323.1.0 (OS MFS-1195004) - era N. Sempre foi tratado
// como caractere pela rotina, portanto o define nao muda.
// ---------------------------------------------------------------------------
#define F3007_CHAVE_DFE_REF                    {107,44}

// ---------------------------------------------------------------------------
// 108 a 130 - Totais do documento
// ---------------------------------------------------------------------------
#define F3007_VLR_TOT_IS                       {108,17,2}
#define F3007_VLR_TOT_BC_IBS_CBS               {109,17,2}
#define F3007_VLR_TOT_DIF_IBS_UF               {110,17,2}
#define F3007_VLR_TOT_DEV_TRIB_IBS_UF          {111,17,2}
#define F3007_VLR_TOT_IBS_UF                   {112,17,2}
#define F3007_VLR_TOT_DIF_IBS_MUN              {113,17,2}
#define F3007_VLR_TOT_DEV_TRIB_IBS_MUN         {114,17,2}
#define F3007_VLR_TOT_IBS_MUN                  {115,17,2}
#define F3007_VLR_TOT_IBS                      {116,17,2}
#define F3007_VLR_TOT_CRED_PRES_IBS            {117,17,2}
#define F3007_VLR_TOT_CRED_PRES_C_SUS_IBS      {118,17,2}
#define F3007_VLR_TOT_CRED_PRES_CBS            {119,17,2}
#define F3007_VLR_TOT_CRED_PRES_C_SUS_CBS      {120,17,2}
#define F3007_VLR_TOT_DIF_CBS                  {121,17,2}
#define F3007_VLR_TOT_DEV_TRIB_CBS             {122,17,2}
#define F3007_VLR_TOT_CBS                      {123,17,2}
#define F3007_TOT_MONO_IBS                     {124,17,2}
#define F3007_TOT_MONO_CBS                     {125,17,2}
#define F3007_TOT_MONO_RET_IBS                 {126,17,2}
#define F3007_TOT_MONO_RET_CBS                 {127,17,2}
#define F3007_TOT_MONO_RET_ANT_IBS             {128,17,2}
#define F3007_TOT_MONO_RET_ANT_CBS             {129,17,2}
#define F3007_VLR_TOT_NF_IBS_CBS_IS            {130,17,2}

// ===========================================================================
// 131 a 151 - POSICOES INCLUIDAS PELO LEIAUTE v4
// ===========================================================================

// ---------------------------------------------------------------------------
// 131 a 138 - Campos reservados (FLEXFIELD) - release 322.0.0, OS MFS-1141061
//
// Uso exclusivo do cliente em processo customizado: o manual nao atribui
// conteudo a nenhum deles. Sao 5 alfanumericos de 50 e 3 numericos 015V002.
// ---------------------------------------------------------------------------
#define F3007_DSC_RESERVADO1                   {131,50}
#define F3007_DSC_RESERVADO2                   {132,50}
#define F3007_DSC_RESERVADO3                   {133,50}
#define F3007_DSC_RESERVADO4                   {134,50}
#define F3007_DSC_RESERVADO5                   {135,50}
#define F3007_DSC_RESERVADO6                   {136,17,2}
#define F3007_DSC_RESERVADO7                   {137,17,2}
#define F3007_DSC_RESERVADO8                   {138,17,2}

// ---------------------------------------------------------------------------
// 139 a 139 - Antecipacao de pagamento - release 323.1.0, OS MFS-1195004
//
// Dominio: 0 nao se aplica, 1 continuada, 2 nao continuada, 3 ambos.
// ---------------------------------------------------------------------------
#define F3007_TIPO_PAG_ANT                     {139,1}

// ---------------------------------------------------------------------------
// 140 a 141 - Estorno de IBS e de CBS - release 323.1.0, OS MFS-1202803
// ---------------------------------------------------------------------------
#define F3007_VLR_TOT_IBS_ESTORNADO            {140,17,2}
#define F3007_VLR_TOT_CBS_ESTORNADO            {141,17,2}

// ---------------------------------------------------------------------------
// 142 a 142 - Chave de acesso da NFS-e - release 324.0.0, OS MFS-1042296
//
// Chave no padrao nacional da NFS-e, distinta da CHAVE_DFE_REF (107), que e a
// chave do documento referenciado.
// ---------------------------------------------------------------------------
#define F3007_CHAVE_NFSE                       {142,50}

// ---------------------------------------------------------------------------
// 143 a 151 - Monofasia AD VALOREM - release 326.0.0, OS MFS-1289373
//
// Variante percentual da monofasia: base em VALOR (e nao em quantidade, como
// no bloco ad rem das posicoes 82 a 100) multiplicada por aliquota ad valorem.
// VLR_BC_MONO_IBS_CBS (143) e a base comum das tres competencias; a retencao
// tem base propria em VLR_BC_RET_MONO_IBS_CBS (149).
// ---------------------------------------------------------------------------
#define F3007_VLR_BC_MONO_IBS_CBS              {143,17,2}
#define F3007_ALIQ_AD_VAL_MONO_IBS_UF          {144,7,4}
#define F3007_VLR_MONO_IBS_UF                  {145,17,2}
#define F3007_ALIQ_AD_VAL_MONO_IBS_MUN         {146,7,4}
#define F3007_VLR_MONO_IBS_MUN                 {147,17,2}
#define F3007_ALIQ_AD_VAL_MONO_CBS             {148,7,4}
#define F3007_VLR_BC_RET_MONO_IBS_CBS          {149,17,2}
#define F3007_ALIQ_AD_VAL_RET_IBS              {150,7,4}
#define F3007_ALIQ_AD_VAL_RET_CBS              {151,7,4}

// quantidade de colunas
#define SAFX3007_POSICOES    151

// titulo do erro
#define SAFX3007_ERROR_TITLE     "Falha da Exportacao SAFX3007"
#define SAFX3007_ERROR_OBRIGAT   "Obrigatorio - "
#define SAFX3007_ERROR_NIL       " Posicao do layout nao preenchida pela rotina "

// Campos obrigatorios, conforme a marca (*) do manual: posicoes 1 a 9 e 13.
// Inalterado na v4 - nenhuma das 21 posicoes novas e obrigatoria.
// Campo de valor NAO entra aqui: formatValue() converte zero em "@" (nulo) e
// validRequired() trataria o zero legitimo como ausencia.
#define VLD_3007_FIELD  {  {F3007_COD_EMPRESA    ,"CODIGO EMPRESA"},;
                           {F3007_COD_ESTAB      ,"CODIGO DO ESTABELECIMENTO"},;
                           {F3007_DATA_FISCAL    ,"DATA DA ESCRITA FISCAL"},;
                           {F3007_MOVTO_E_S      ,"MOVIMENTO ENTRADA/SAIDA"},;
                           {F3007_NORM_DEV       ,"NORMAL OU DEVOLUCAO"},;
                           {F3007_COD_DOCTO      ,"TIPO DO DOCUMENTO"},;
                           {F3007_IND_FIS_JUR    ,"INDICADOR PESSOA FISICA/JURIDICA"},;
                           {F3007_COD_FIS_JUR    ,"CODIGO DO DESTINATARIO/EMITENTE"},;
                           {F3007_NUM_DOCFIS     ,"NUMERO DO DOCUMENTO FISCAL"},;
                           {F3007_TIPO_CHAVE_DFE ,"TIPO DE CHAVE DF-E"}  }

// Tipo de chave DF-e (posicao 13): 1 NFS-e, 2 NF-e, 3 CT-e, 9 Outro.
// A geracao do Mastersaf DW trata documento modelo 55, logo "2".
#define SAFX3007_TPCHV_NFE       "2"

// Valores de F3_TIPO criados pela Reforma, lidos do documento
#define RTC_TPDOC_CREDITO        "5"
#define RTC_TPDOC_DEBITO         "6"

// Finalidade da emissao da NF-e (posicao 15), conforme o manual: 1 normal,
// 2 complementar, 3 ajuste, 4 devolucao, 5 nota de credito, 6 nota de debito.
// Complementar e ajuste nao tem origem identificada na SF3.
#define SAFX3007_FIN_NORMAL      "1"
#define SAFX3007_FIN_DEVOLUCAO   "4"
#define SAFX3007_FIN_CREDITO     "5"
#define SAFX3007_FIN_DEBITO      "6"

// ---------------------------------------------------------------------------
// Tabelas de dominio revisadas pela v4 - registradas aqui para referencia da
// area fiscal. Nenhuma e emitida pela rotina hoje (PEND-09 e PEND-10).
// ---------------------------------------------------------------------------
//
// TIPO_NF_DEBITO (17) - release 322.1.0, OS MFS-1195057:
//   01 Transferencia de creditos para Cooperativas
//   02 Anulacao de Credito por Saidas Imunes/Isentas
//   03 Debitos de notas fiscais nao processadas na apuracao
//   04 Multa e juros
//   05 Transferencia de credito de sucessao
//   06 Pagamento antecipado
//   07 Perda em estoque (Perecimento, Perda, Furto, Roubo)   <- texto ampliado
//   08 Desenquadramento do SN                                <- INCLUIDO na v4
//
// TIPO_NF_CREDITO (18) - release 322.1.0, OS MFS-1195057:
//   01 Multa e juros
//   02 Apropriacao de credito presumido de IBS sobre o saldo devedor na ZFM
//      (art. 450, par. 1o, LC 214/25)
//   03 Retorno por recusa total na entrega ou por nao localizacao do
//      destinatario na tentativa de entrega                  <- INCLUIDO na v4
//   04 Reducao de valores                                    <- INCLUIDO na v4
//   05 Transferencia de credito na sucessao                  <- INCLUIDO na v4
//   06 Retorno por recusa parcial na entrega                 <- INCLUIDO na v4
//
// TIPO_OPERACAO (26) - release 323.1.0, OS MFS-1195004:
//   1 Fornecimento com pagamento posterior
//   2 Recebimento do pagamento com fornecimento ja realizado
//   3 Fornecimento com pagamento ja realizado
//   4 Recebimento do pagamento com fornecimento posterior
//   ATENCAO - o valor "5 Fornecimento e recebimento do pagamento
//   concomitantes" foi REMOVIDO pela v4. Qualquer regra que venha a emitir 5
//   sera criticada pelo importador.
//
// TIPO_ENTE_GOVERN (27) - release 323.1.0, OS MFS-1195004:
//   1 Uniao
//   2 Estado
//   3 Distrito Federal
//   4 Municipio
//   5 Consorcio Publico                                      <- INCLUIDO na v4
//   6 Comite Gestor do IBS                                   <- INCLUIDO na v4
//
// TIPO_PAG_ANT (139) - release 323.1.0, OS MFS-1195004:
//   0 Nao se aplica
//   1 Continuada
//   2 Nao continuada
//   3 Ambos (continuada e nao continuada)
