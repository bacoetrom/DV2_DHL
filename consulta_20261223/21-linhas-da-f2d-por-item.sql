SELECT SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       SFT.FT_TIPOMOV,
       COALESCE( (SELECT MAX(F2BV.F2B_TRIB) FROM F2B100 F2BV
                   WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BV.F2B_ALTERA = '2'
                     AND F2BV.D_E_L_E_T_ = ' ')
               , (SELECT MAX(F2BR.F2B_TRIB) FROM F2B100 F2BR
                   WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                     AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                     AND F2BR.D_E_L_E_T_ = ' ')
               , F2D.F2D_TRIB )                                      SIGLA,
       F2D.F2D_BASE,
       F2D.F2D_ALIQ,
       F2D.F2D_VALOR,
       (SELECT MAX(CJ3CST.CJ3_CST) FROM CJ3100 CJ3CST
         WHERE CJ3CST.CJ3_IDF2D = F2D.F2D_ID
           AND CJ3CST.D_E_L_E_T_ = ' ')                              CJ3_CST,
       (SELECT MAX(CJ3CCT.CJ3_CCT) FROM CJ3100 CJ3CCT
         WHERE CJ3CCT.CJ3_IDF2D = F2D.F2D_ID
           AND CJ3CCT.D_E_L_E_T_ = ' ')                              CJ3_CCT,
       CASE WHEN F2D.F2D_VALOR <> 0
             AND RTRIM( (SELECT MAX(CJ3G.CJ3_CST) FROM CJ3100 CJ3G
                          WHERE CJ3G.CJ3_IDF2D = F2D.F2D_ID
                            AND CJ3G.D_E_L_E_T_ = ' ') ) NOT IN ('400','410','820')
            THEN 'NIVEL 1 - apurou valor com CST de grupo gIBSCBS'
            WHEN F2D.F2D_VALOR <> 0
            THEN 'NIVEL 2 - apurou valor'
            WHEN F2D.F2D_ALIQ <> 0
            THEN 'NIVEL 3 - so aliquota de referencia, NAO e apuracao'
            ELSE 'NIVEL 3 - linha zerada' END                        REGRA_NOVA,
       CASE WHEN F2D.F2D_VALOR <> 0 OR F2D.F2D_ALIQ <> 0
            THEN 'entrava no nivel 1 e disputava o MAX'
            ELSE 'ficava de fora do nivel 1' END                     REGRA_DE_24_12,
       F2D.F2D_ID,
       F2D.F2D_IDREL
  FROM SFT100 SFT
  INNER JOIN F2D100 F2D
     ON F2D.F2D_IDREL  = SFT.FT_IDTRIB
    AND F2D.F2D_DTEXCL = ' '
    AND F2D.D_E_L_E_T_ = ' '
 WHERE SFT.FT_NFISCAL = '999999999'
   AND SFT.FT_SERIE   = '999'
   AND SFT.FT_IDTRIB <> ' '
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_ITEM, SIGLA, F2D.F2D_VALOR DESC
;
