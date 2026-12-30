SELECT RTCX.IDREL,

       MAX(CASE WHEN RTCX.TRIB = 'IBSEST' THEN RTCX.BASE  ELSE 0   END) RTCBASUF,
       MAX(CASE WHEN RTCX.TRIB = 'IBSEST' THEN RTCX.ALIQ  ELSE 0   END) RTCALQUF,
       SUM(CASE WHEN RTCX.TRIB = 'IBSEST' THEN RTCX.VALOR ELSE 0   END) RTCVLRUF,
       MAX(CASE WHEN RTCX.TRIB = 'IBSEST' THEN RTCX.CST   ELSE ' ' END) RTCCSTUF,

       MAX(CASE WHEN RTCX.TRIB = 'IBSMUN' THEN RTCX.BASE  ELSE 0   END) RTCBASMU,
       MAX(CASE WHEN RTCX.TRIB = 'IBSMUN' THEN RTCX.ALIQ  ELSE 0   END) RTCALQMU,
       SUM(CASE WHEN RTCX.TRIB = 'IBSMUN' THEN RTCX.VALOR ELSE 0   END) RTCVLRMU,
       MAX(CASE WHEN RTCX.TRIB = 'IBSMUN' THEN RTCX.CST   ELSE ' ' END) RTCCSTMU,

       MAX(CASE WHEN RTCX.TRIB = 'CBSFED' THEN RTCX.BASE  ELSE 0   END) RTCBASCB,
       MAX(CASE WHEN RTCX.TRIB = 'CBSFED' THEN RTCX.ALIQ  ELSE 0   END) RTCALQCB,
       SUM(CASE WHEN RTCX.TRIB = 'CBSFED' THEN RTCX.VALOR ELSE 0   END) RTCVLRCB,
       MAX(CASE WHEN RTCX.TRIB = 'CBSFED' THEN RTCX.CST   ELSE ' ' END) RTCCSTCB,

       SUM(CASE WHEN RTCX.TRIB NOT IN ('IBSEST','IBSMUN','CBSFED')
                     OR RTCX.TRIB IS NULL
                THEN RTCX.VALOR ELSE 0 END)                            VLR_DESCARTADO,

       LISTAGG(RTCX.TRIB, ' | ')
           WITHIN GROUP (ORDER BY RTCX.TRIB)                           SIGLAS_NO_ITEM

  FROM ( SELECT F2D.F2D_IDREL IDREL,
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
                        , F2D.F2D_TRIB ) TRIB,
                F2D.F2D_BASE  BASE,
                F2D.F2D_ALIQ  ALIQ,
                F2D.F2D_VALOR VALOR,
                (SELECT MAX(CJ3CST.CJ3_CST) FROM CJ3100 CJ3CST
                  WHERE CJ3CST.CJ3_IDF2D = F2D.F2D_ID
                    AND CJ3CST.D_E_L_E_T_ = ' ') CST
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
