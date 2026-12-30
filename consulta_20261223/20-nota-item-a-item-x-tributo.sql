SELECT SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       SFT.FT_IDTRIB,
       NVL( (SELECT MAX(SD2I.D2_IDTRIB) FROM SD2100 SD2I
              WHERE SD2I.D2_FILIAL  = SFT.FT_FILIAL
                AND SD2I.D2_DOC     = SFT.FT_NFISCAL
                AND SD2I.D2_SERIE   = SFT.FT_SERIE
                AND SD2I.D2_CLIENTE = SFT.FT_CLIEFOR
                AND SD2I.D2_LOJA    = SFT.FT_LOJA
                AND SD2I.D2_ITEM    = SFT.FT_ITEM
                AND SD2I.D_E_L_E_T_ = ' '), ' ')                     D2_IDTRIB,
       CASE WHEN RTRIM(NVL(SFT.FT_IDTRIB, ' ')) =
                 RTRIM(NVL( (SELECT MAX(SD2C.D2_IDTRIB) FROM SD2100 SD2C
                              WHERE SD2C.D2_FILIAL  = SFT.FT_FILIAL
                                AND SD2C.D2_DOC     = SFT.FT_NFISCAL
                                AND SD2C.D2_SERIE   = SFT.FT_SERIE
                                AND SD2C.D2_CLIENTE = SFT.FT_CLIEFOR
                                AND SD2C.D2_LOJA    = SFT.FT_LOJA
                                AND SD2C.D2_ITEM    = SFT.FT_ITEM
                                AND SD2C.D_E_L_E_T_ = ' '), ' '))
            THEN 'IGUAL AO XML' ELSE 'DIVERGE DO XML' END            CHAVE_DO_ITEM,
       RTC.CST                                                       CST_SAFX,
       RTC.CCLASS                                                    CCLASS_SAFX,
       RTC.BASUF                                                     BASE_SAFX,
       RTC.VLRUF                                                     VLR_IBS_UF_SAFX,
       RTC.VLRCB                                                     VLR_CBS_SAFX
  FROM SFT100 SFT
  LEFT JOIN ( SELECT RTCX.IDREL,
                     MAX(CASE WHEN RTCX.TRIB = 'IBSEST' THEN RTCX.BASE  ELSE 0 END) BASUF,
                     SUM(CASE WHEN RTCX.TRIB = 'IBSEST' THEN RTCX.VALOR ELSE 0 END) VLRUF,
                     SUM(CASE WHEN RTCX.TRIB = 'CBSFED' THEN RTCX.VALOR ELSE 0 END) VLRCB,
                     COALESCE( NULLIF(RTRIM(MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                                      AND (RTCX.VALOR <> 0 OR RTCX.ALIQ <> 0)
                                                     THEN RTCX.CST ELSE ' ' END)), '')
                             , NULLIF(RTRIM(MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                                     THEN RTCX.CST ELSE ' ' END)), '')
                             , ' ' )                                                 CST,
                     COALESCE( NULLIF(RTRIM(MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                                      AND (RTCX.VALOR <> 0 OR RTCX.ALIQ <> 0)
                                                     THEN RTCX.CLSTRIB ELSE ' ' END)), '')
                             , NULLIF(RTRIM(MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                                     THEN RTCX.CLSTRIB ELSE ' ' END)), '')
                             , ' ' )                                                 CCLASS
                FROM ( SELECT F2D.F2D_IDREL IDREL,
                              COALESCE( (SELECT MAX(F2BV.F2B_TRIB) FROM F2B100 F2BV
                                          WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                                            AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                                            AND F2BV.F2B_ALTERA = '2'
                                            AND F2BV.D_E_L_E_T_ = ' ')
                                      , (SELECT MAX(F2BR.F2B_TRIB) FROM F2B100 F2BR
                                          WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                                            AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                                            AND F2BR.D_E_L_E_T_ = ' ')
                                      , F2D.F2D_TRIB ) TRIB,
                              F2D.F2D_BASE  BASE,
                              F2D.F2D_ALIQ  ALIQ,
                              F2D.F2D_VALOR VALOR,
                              (SELECT MAX(CJ3CST.CJ3_CST) FROM CJ3100 CJ3CST
                                WHERE CJ3CST.CJ3_IDF2D = F2D.F2D_ID
                                  AND CJ3CST.D_E_L_E_T_ = ' ') CST,
                              (SELECT MAX(CASE WHEN NULLIF(RTRIM(CJ3CLS.CJ3_CST), '') IS NULL
                                                 OR NULLIF(RTRIM(CJ3CLS.CJ3_CCT), '') IS NULL
                                               THEN ' '
                                               ELSE CONCAT(RTRIM(CJ3CLS.CJ3_CST), RTRIM(CJ3CLS.CJ3_CCT)) END)
                                 FROM CJ3100 CJ3CLS
                                WHERE CJ3CLS.CJ3_IDF2D = F2D.F2D_ID
                                  AND CJ3CLS.D_E_L_E_T_ = ' ') CLSTRIB
                         FROM F2D100 F2D
                        WHERE F2D.F2D_TABELA = 'SD2'
                          AND F2D.F2D_DTEXCL = ' '
                          AND F2D.F2D_IDREL <> ' '
                          AND F2D.D_E_L_E_T_ = ' '
                          AND F2D.F2D_IDREL IN ( SELECT SFTX.FT_IDTRIB FROM SFT100 SFTX
                                                  WHERE SFTX.FT_TIPOMOV = 'S'
                                                    AND SFTX.FT_NFISCAL = '999999999'
                                                    AND SFTX.FT_SERIE   = '999'
                                                    AND SFTX.FT_IDTRIB <> ' '
                                                    AND SFTX.D_E_L_E_T_ = ' '
                                                  UNION
                                                 SELECT SD2X.D2_IDTRIB FROM SD2100 SD2X
                                                  WHERE SD2X.D2_DOC   = '999999999'
                                                    AND SD2X.D2_SERIE = '999'
                                                    AND SD2X.D2_IDTRIB <> ' '
                                                    AND SD2X.D_E_L_E_T_ = ' ' )
                     ) RTCX
               GROUP BY RTCX.IDREL ) RTC
    ON RTC.IDREL = SFT.FT_IDTRIB
 WHERE SFT.FT_TIPOMOV = 'S'
   AND SFT.FT_NFISCAL = '999999999'
   AND SFT.FT_SERIE   = '999'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_ITEM
;
