SELECT 'H7 - valor da F2D descartado por sigla'                      AS HIPOTESE,
       SUM(CASE WHEN S.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                THEN S.F2D_VALOR ELSE 0 END)                         AS VLR_QUE_ENTRA,
       SUM(CASE WHEN S.TRIB NOT IN ('IBSEST','IBSMUN','CBSFED')
                     OR S.TRIB IS NULL
                THEN S.F2D_VALOR ELSE 0 END)                         AS VLR_DESCARTADO,
       CASE WHEN SUM(CASE WHEN S.TRIB NOT IN ('IBSEST','IBSMUN','CBSFED')
                               OR S.TRIB IS NULL
                          THEN S.F2D_VALOR ELSE 0 END) > 0
            THEN 'FALHA - ha tributo na F2D que o arquivo nao exporta, ver 09a'
            ELSE 'OK' END                                            AS VEREDITO
  FROM ( SELECT F2D.F2D_VALOR,
                COALESCE( (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
                            WHERE B.F2B_FILIAL = F2D.F2D_FILIAL
                              AND B.F2B_REGRA  = F2D.F2D_TRIB
                              AND B.F2B_ALTERA = '2'
                              AND B.D_E_L_E_T_ = ' ')
                        , (SELECT MAX(B2.F2B_TRIB) FROM F2B100 B2
                            WHERE B2.F2B_FILIAL = F2D.F2D_FILIAL
                              AND B2.F2B_REGRA  = F2D.F2D_TRIB
                              AND B2.D_E_L_E_T_ = ' ')
                        , F2D.F2D_TRIB ) TRIB
           FROM F2D100 F2D
          WHERE F2D.F2D_TABELA IN ('SD1','SD2')
            AND F2D.F2D_DTEXCL  = ' '
            AND F2D.D_E_L_E_T_  = ' ' ) S
;
