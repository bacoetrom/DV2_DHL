SELECT COALESCE( (SELECT MAX(F2BV.F2B_TRIB) FROM F2B100 F2BV
                   WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BV.F2B_ALTERA = '2'
                     AND F2BV.D_E_L_E_T_ = ' ')
               , (SELECT MAX(F2BR.F2B_TRIB) FROM F2B100 F2BR
                   WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BR.D_E_L_E_T_ = ' ')
               , F2D.F2D_TRIB )                  AS SIGLA_USADA,
       COUNT(*)                                  AS QT_LINHAS_F2D,
       COUNT(DISTINCT F2D.F2D_IDREL)             AS QT_ITENS,
       MAX(F2D.F2D_BASE)                         AS BASE_MAX_ITEM,
       MAX(F2D.F2D_ALIQ)                         AS ALIQ_MAX,
       SUM(F2D.F2D_VALOR)                        AS VALOR_SOMADO
  FROM SFT100 SFT
 INNER JOIN F2D100 F2D
         ON F2D.F2D_FILIAL  = SFT.FT_FILIAL
        AND F2D.F2D_IDREL   = SFT.FT_IDTRIB
        AND F2D.F2D_TABELA  = 'SD2'
        AND F2D.F2D_DTEXCL  = ' '
        AND F2D.D_E_L_E_T_  = ' '
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.FT_TIPOMOV = 'S'
   AND SFT.D_E_L_E_T_ = ' '
 GROUP BY COALESCE( (SELECT MAX(F2BV.F2B_TRIB) FROM F2B100 F2BV
                      WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                        AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                        AND F2BV.F2B_ALTERA = '2'
                        AND F2BV.D_E_L_E_T_ = ' ')
                  , (SELECT MAX(F2BR.F2B_TRIB) FROM F2B100 F2BR
                      WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                        AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                        AND F2BR.D_E_L_E_T_ = ' ')
                  , F2D.F2D_TRIB )
 ORDER BY 1
;
