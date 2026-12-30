SELECT SFT.FT_FILIAL,
       SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       '[' || SFT.FT_IDTRIB || ']'               AS FT_IDTRIB,
       SFT.FT_TOTAL,
       F2D.F2D_ID,
       F2D.F2D_TABELA,
       '[' || F2D.F2D_TRIB || ']'                AS F2D_TRIB,

       COALESCE( (SELECT MAX(F2BV.F2B_TRIB)
                    FROM F2B100 F2BV
                   WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BV.F2B_ALTERA = '2'
                     AND F2BV.D_E_L_E_T_ = ' ')
               , (SELECT MAX(F2BR.F2B_TRIB)
                    FROM F2B100 F2BR
                   WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BR.D_E_L_E_T_ = ' ')
               , F2D.F2D_TRIB )                  AS SIGLA_USADA,

       CASE
            WHEN (SELECT MAX(F2B1.F2B_TRIB) FROM F2B100 F2B1
                   WHERE F2B1.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2B1.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2B1.F2B_ALTERA = '2'
                     AND F2B1.D_E_L_E_T_ = ' ') IS NOT NULL THEN '1-VIGENTE'
            WHEN (SELECT MAX(F2B2.F2B_TRIB) FROM F2B100 F2B2
                   WHERE F2B2.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2B2.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2B2.D_E_L_E_T_ = ' ') IS NOT NULL THEN '2-SEM FILTRO'
            ELSE '3-F2D_TRIB CRU'
       END                                       AS NIVEL,

       (SELECT COUNT(DISTINCT F2BQ.F2B_TRIB)
          FROM F2B100 F2BQ
         WHERE F2BQ.F2B_FILIAL = F2D.F2D_FILIAL
           AND F2BQ.F2B_REGRA  = F2D.F2D_TRIB
           AND F2BQ.D_E_L_E_T_ = ' ')            AS QT_SIGLAS_F2B,

       F2D.F2D_BASE,
       F2D.F2D_ALIQ,
       F2D.F2D_VALOR,
       '[' || F2D.F2D_DTEXCL || ']'              AS F2D_DTEXCL,

       (SELECT MAX(CJ3.CJ3_CST)
          FROM CJ3100 CJ3
         WHERE CJ3.CJ3_IDF2D  = F2D.F2D_ID
           AND CJ3.D_E_L_E_T_ = ' ')             AS CST_CJ3,

       (SELECT COUNT(*)
          FROM CJ3100 CJ3Q
         WHERE CJ3Q.CJ3_IDF2D  = F2D.F2D_ID
           AND CJ3Q.D_E_L_E_T_ = ' ')            AS QT_CJ3,

       (SELECT COUNT(*)
          FROM F2D100 F2DQ
         WHERE F2DQ.F2D_FILIAL = F2D.F2D_FILIAL
           AND F2DQ.F2D_IDREL  = F2D.F2D_IDREL
           AND F2DQ.F2D_TABELA = F2D.F2D_TABELA
           AND F2DQ.F2D_TRIB   = F2D.F2D_TRIB
           AND F2DQ.F2D_DTEXCL = ' '
           AND F2DQ.D_E_L_E_T_ = ' ')            AS QT_LINHAS_SIGLA

  FROM SFT100 SFT
  LEFT JOIN F2D100 F2D
         ON F2D.F2D_FILIAL  = SFT.FT_FILIAL
        AND F2D.F2D_IDREL   = SFT.FT_IDTRIB
        AND F2D.F2D_TABELA  = 'SD2'
        AND F2D.F2D_DTEXCL  = ' '
        AND F2D.D_E_L_E_T_  = ' '
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.FT_TIPOMOV = 'S'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_FILIAL, SFT.FT_ITEM, F2D.F2D_ID
;
