SELECT SIGLAS.TRIB                                AS SIGLA_RESOLVIDA,
       SIGLAS.F2D_TABELA,
       COUNT(*)                                   AS QT_LINHAS,
       COUNT(DISTINCT SIGLAS.IDREL)               AS QT_ITENS,
       SUM(SIGLAS.F2D_VALOR)                      AS VALOR_TOTAL,
       CASE WHEN TRIM(SIGLAS.TRIB) IN ('IBSEST','IBSMUN','CBSFED')
            THEN 'sim - entra no arquivo'
            ELSE '*** nao - DESCARTADO pela rotina ***' END AS RECONHECIDA
  FROM ( SELECT F2D.F2D_TABELA,
                F2D.F2D_IDREL IDREL,
                F2D.F2D_VALOR,
                COALESCE( (SELECT MAX(F2BV.F2B_TRIB) FROM F2B100 F2BV
                            WHERE F2BV.F2B_FILIAL = F2D.F2D_FILIAL
                              AND F2BV.F2B_REGRA  = F2D.F2D_TRIB
                              AND F2BV.F2B_ALTERA = '2'
                              AND F2BV.D_E_L_E_T_ = ' ')
                        , (SELECT MAX(F2BR.F2B_TRIB) FROM F2B100 F2BR
                            WHERE F2BR.F2B_FILIAL = F2D.F2D_FILIAL
                              AND F2BR.F2B_REGRA  = F2D.F2D_TRIB
                              AND F2BR.D_E_L_E_T_ = ' ')
                        , F2D.F2D_TRIB ) TRIB
           FROM F2D100 F2D
          WHERE F2D.F2D_TABELA IN ('SD1','SD2')
            AND F2D.F2D_DTEXCL  = ' '
            AND F2D.D_E_L_E_T_  = ' ' ) SIGLAS
 GROUP BY SIGLAS.TRIB, SIGLAS.F2D_TABELA
 ORDER BY 5 DESC
;
