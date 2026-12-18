-- ===========================================================================
-- Diagnostico da origem dos tributos da Reforma por item do documento fiscal
-- SAFX3007 / SAFX3008 - Pablo Regis - 18/12/2026
-- ===========================================================================
-- Mostra, item a item, TODAS as linhas da F2D que alimentam o arquivo, com a
-- sigla de tributo em que cada uma cai e o CST que a CJ3 devolve.
--
-- Use esta consulta para confirmar, na nota que for validada:
--
--   1. QT_LINHAS_SIGLA > 1 em alguma sigla do mesmo item
--      -> o item tem mais de uma linha da F2D para o mesmo tributo. Com a
--         correcao de 18/12/2026 a base deixou de ser somada (MAX), entao o
--         arquivo sai certo, mas vale entender por que ha duplicidade;
--
--   2. QT_SIGLAS_F2B > 1
--      -> a MESMA regra de calculo aparece na F2B com mais de uma sigla de
--         tributo. Era a causa provavel da base dobrada: o MAX escolhia a
--         maior sigla em ordem alfabetica (IBSMUN > IBSEST > CBSFED) e jogava
--         a linha no tributo errado. A correcao passou a priorizar o registro
--         vigente (F2B_ALTERA = '2'), mesmo criterio do ERBFIS01;
--
--   3. CST_CJ3 nulo ou em branco
--      -> o Configurador nao gravou CST para a linha. Nas entradas o arquivo
--         agora cai no CST do XML (CST_XML, campo D1_ZZCSTIB); nas saidas o
--         campo sai sem conteudo e o item vai para o log de conferencia.
--
-- AJUSTAR ANTES DE RODAR:
--   - sufixo das tabelas (010 abaixo) conforme a empresa;
--   - FILIAL, DOC, SERIE e TIPOMOV ('E' entrada / 'S' saida);
--   - F2D_TABELA: 'SD1' na entrada, 'SD2' na saida.
-- ===========================================================================

SELECT SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       SFT.FT_IDTRIB,
       F2D.F2D_ID,
       F2D.F2D_TRIB,

       -- sigla efetivamente usada pela rotina (regra vigente da F2B)
       COALESCE( (SELECT MAX(F2BV.F2B_TRIB)
                    FROM F2B010 F2BV
                   WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BV.F2B_ALTERA = '2'
                     AND F2BV.D_E_L_E_T_ = ' ')
               , (SELECT MAX(F2BR.F2B_TRIB)
                    FROM F2B010 F2BR
                   WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BR.D_E_L_E_T_ = ' ')
               , F2D.F2D_TRIB )                              AS SIGLA_USADA,

       -- quantas siglas diferentes a F2B devolve para a mesma regra
       (SELECT COUNT(DISTINCT F2BQ.F2B_TRIB)
          FROM F2B010 F2BQ
         WHERE F2BQ.F2B_FILIAL = F2D.F2D_FILIAL
           AND F2BQ.F2B_REGRA  = F2D.F2D_TRIB
           AND F2BQ.D_E_L_E_T_ = ' ')                        AS QT_SIGLAS_F2B,

       F2D.F2D_BASE,
       F2D.F2D_ALIQ,
       F2D.F2D_VALOR,

       (SELECT MAX(CJ3.CJ3_CST)
          FROM CJ3010 CJ3
         WHERE CJ3.CJ3_IDF2D = F2D.F2D_ID
           AND CJ3.D_E_L_E_T_ = ' ')                         AS CST_CJ3,

       -- CST do XML gravado pelo ProcTaxes (so existe na entrada)
       (SELECT MAX(SDX.D1_ZZCSTIB)
          FROM SD1010 SDX
         WHERE SDX.D1_FILIAL = SFT.FT_FILIAL
           AND SDX.D1_DOC    = SFT.FT_NFISCAL
           AND SDX.D1_SERIE  = SFT.FT_SERIE
           AND SDX.D1_ITEM   = SFT.FT_ITEM
           AND SDX.D_E_L_E_T_ = ' ')                         AS CST_XML,

       -- quantas linhas da F2D caem na mesma sigla para este item
       (SELECT COUNT(*)
          FROM F2D010 F2DQ
         WHERE F2DQ.F2D_FILIAL = F2D.F2D_FILIAL
           AND F2DQ.F2D_IDREL  = F2D.F2D_IDREL
           AND F2DQ.F2D_TABELA = F2D.F2D_TABELA
           AND F2DQ.F2D_TRIB   = F2D.F2D_TRIB
           AND F2DQ.F2D_DTEXCL = ' '
           AND F2DQ.D_E_L_E_T_ = ' ')                        AS QT_LINHAS_SIGLA

  FROM SFT010 SFT
 INNER JOIN F2D010 F2D
         ON F2D.F2D_FILIAL  = SFT.FT_FILIAL
        AND F2D.F2D_IDREL   = SFT.FT_IDTRIB
        AND F2D.F2D_TABELA  = 'SD1'            -- 'SD2' na saida
        AND F2D.F2D_DTEXCL  = ' '
        AND F2D.D_E_L_E_T_  = ' '
 WHERE SFT.FT_FILIAL  = '01'
   AND SFT.FT_NFISCAL = '<numero>'
   AND SFT.FT_SERIE   = '<serie>'
   AND SFT.FT_TIPOMOV = 'E'                    -- 'S' na saida
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_ITEM, F2D.F2D_ID
