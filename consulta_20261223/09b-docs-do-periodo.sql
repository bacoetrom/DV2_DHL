SELECT ITENS.F3_FILIAL,
       ITENS.TIPOMOV,
       COUNT(DISTINCT ITENS.CHAVE_DOC)                                AS QT_DOCS,
       COUNT(DISTINCT CASE WHEN ITENS.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                                AND ITENS.F2D_VALOR <> 0
                           THEN ITENS.CHAVE_DOC END)                  AS QT_COM_IBSCBS,
       COUNT(DISTINCT CASE WHEN TRIM(ITENS.FT_IDTRIB) IS NULL
                           THEN ITENS.CHAVE_DOC END)                  AS QT_SEM_IDTRIB,
       COUNT(DISTINCT CASE WHEN ITENS.TRIB IS NULL
                           THEN ITENS.CHAVE_DOC END)                  AS QT_SEM_F2D,
       SUM(CASE WHEN ITENS.TRIB IN ('IBSEST','IBSMUN','CBSFED')
                THEN ITENS.F2D_VALOR ELSE 0 END)                      AS VLR_QUE_SAI,
       SUM(CASE WHEN ITENS.TRIB IS NOT NULL
                     AND ITENS.TRIB NOT IN ('IBSEST','IBSMUN','CBSFED')
                THEN ITENS.F2D_VALOR ELSE 0 END)                      AS VLR_DESCARTADO
  FROM ( SELECT DOCS.F3_FILIAL,
                DOCS.TIPOMOV,
                DOCS.F3_NFISCAL || '|' || DOCS.F3_SERIE || '|' ||
                DOCS.F3_CLIEFOR || '|' || DOCS.F3_LOJA CHAVE_DOC,
                SFT.FT_IDTRIB,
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
                F2D.F2D_VALOR
           FROM ( SELECT SF3.F3_FILIAL,
                         CASE WHEN SF3.F3_CFO <= '4999' THEN 'E' ELSE 'S' END TIPOMOV,
                         SF3.F3_NFISCAL, SF3.F3_SERIE, SF3.F3_CLIEFOR, SF3.F3_LOJA
                    FROM SF3100 SF3
                   WHERE SF3.F3_ENTRADA BETWEEN '20261201' AND '20261231'
                     AND SF3.D_E_L_E_T_  = ' '
                   GROUP BY SF3.F3_FILIAL,
                            CASE WHEN SF3.F3_CFO <= '4999' THEN 'E' ELSE 'S' END,
                            SF3.F3_NFISCAL, SF3.F3_SERIE, SF3.F3_CLIEFOR,
                            SF3.F3_LOJA ) DOCS
          INNER JOIN SFT100 SFT
                  ON SFT.FT_FILIAL  = DOCS.F3_FILIAL
                 AND SFT.FT_TIPOMOV = DOCS.TIPOMOV
                 AND SFT.FT_NFISCAL = DOCS.F3_NFISCAL
                 AND SFT.FT_SERIE   = DOCS.F3_SERIE
                 AND SFT.FT_CLIEFOR = DOCS.F3_CLIEFOR
                 AND SFT.FT_LOJA    = DOCS.F3_LOJA
                 AND SFT.D_E_L_E_T_ = ' '
           LEFT JOIN F2D100 F2D
                  ON F2D.F2D_FILIAL  = SFT.FT_FILIAL
                 AND F2D.F2D_IDREL   = SFT.FT_IDTRIB
                 AND F2D.F2D_TABELA  = CASE WHEN DOCS.TIPOMOV = 'E'
                                            THEN 'SD1' ELSE 'SD2' END
                 AND F2D.F2D_DTEXCL  = ' '
                 AND F2D.D_E_L_E_T_  = ' ' ) ITENS
 GROUP BY ITENS.F3_FILIAL, ITENS.TIPOMOV
 ORDER BY 1, 2
;
