SELECT RTCX.IDREL,
       MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED') THEN RTCX.CST ELSE ' ' END) CST_CJ3,
       MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED') THEN RTCX.CCT ELSE ' ' END) CCT_CJ3,
       COALESCE( NULLIF(RTRIM(MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                        AND (RTCX.VALOR <> 0 OR RTCX.ALIQ <> 0)
                                       THEN RTCX.CLSTRIB ELSE ' ' END)), '')
               , NULLIF(RTRIM(MAX(CASE WHEN RTCX.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                       THEN RTCX.CLSTRIB ELSE ' ' END)), '')
               , ' ' )                                                  CCLASS_IBS_CBS,
       COUNT(*)                                                         LINHAS_F2D,
       SUM(CASE WHEN RTCX.CCT IS NULL THEN 1 ELSE 0 END)                SEM_CJ3,
       SUM(CASE WHEN NULLIF(RTRIM(RTCX.CCT), '') IS NULL THEN 1 ELSE 0 END) CCT_EM_BRANCO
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
                F2D.F2D_ALIQ  ALIQ,
                F2D.F2D_VALOR VALOR,
                (SELECT MAX(CJ3CST.CJ3_CST) FROM CJ3100 CJ3CST
                  WHERE CJ3CST.CJ3_IDF2D = F2D.F2D_ID
                    AND CJ3CST.D_E_L_E_T_ = ' ') CST,
                (SELECT MAX(CJ3CCT.CJ3_CCT) FROM CJ3100 CJ3CCT
                  WHERE CJ3CCT.CJ3_IDF2D = F2D.F2D_ID
                    AND CJ3CCT.D_E_L_E_T_ = ' ') CCT,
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
            AND F2D.F2D_IDREL IN ( SELECT SFTRTC.FT_IDTRIB
                                     FROM SFT100 SFTRTC
                                    WHERE SFTRTC.FT_TIPOMOV = 'S'
                                      AND SFTRTC.FT_NFISCAL = '000038889'
                                      AND SFTRTC.FT_SERIE   = '101'
                                      AND SFTRTC.FT_IDTRIB <> ' '
                                      AND SFTRTC.D_E_L_E_T_ = ' ' )
       ) RTCX
 GROUP BY RTCX.IDREL
 ORDER BY RTCX.IDREL
;
