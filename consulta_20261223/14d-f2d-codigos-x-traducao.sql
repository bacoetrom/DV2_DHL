SELECT D.F2D_FILIAL,
       '[' || D.F2D_TRIB || ']'                                      AS F2D_TRIB,
       D.QT_LINHAS,
       D.VLR_TOTAL,
       (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
         WHERE B.F2B_FILIAL = D.F2D_FILIAL
           AND B.F2B_REGRA  = D.F2D_TRIB
           AND B.F2B_ALTERA = '2'
           AND B.D_E_L_E_T_ = ' ')                                   AS NIVEL1_VIGENTE,
       (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
         WHERE B.F2B_FILIAL = D.F2D_FILIAL
           AND B.F2B_REGRA  = D.F2D_TRIB
           AND B.D_E_L_E_T_ = ' ')                                   AS NIVEL2_QUALQUER,
       (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
         WHERE B.F2B_REGRA  = D.F2D_TRIB
           AND B.D_E_L_E_T_ = ' ')                                   AS SIGLA_OUTRA_FILIAL,
       COALESCE( (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
                   WHERE B.F2B_FILIAL = D.F2D_FILIAL
                     AND B.F2B_REGRA  = D.F2D_TRIB
                     AND B.F2B_ALTERA = '2'
                     AND B.D_E_L_E_T_ = ' ')
               , (SELECT MAX(B2.F2B_TRIB) FROM F2B100 B2
                   WHERE B2.F2B_FILIAL = D.F2D_FILIAL
                     AND B2.F2B_REGRA  = D.F2D_TRIB
                     AND B2.D_E_L_E_T_ = ' ')
               , D.F2D_TRIB )                                        AS SIGLA_FINAL,
       CASE
            WHEN TRIM( COALESCE( (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
                                   WHERE B.F2B_FILIAL = D.F2D_FILIAL
                                     AND B.F2B_REGRA  = D.F2D_TRIB
                                     AND B.F2B_ALTERA = '2'
                                     AND B.D_E_L_E_T_ = ' ')
                               , (SELECT MAX(B2.F2B_TRIB) FROM F2B100 B2
                                   WHERE B2.F2B_FILIAL = D.F2D_FILIAL
                                     AND B2.F2B_REGRA  = D.F2D_TRIB
                                     AND B2.D_E_L_E_T_ = ' ')
                               , D.F2D_TRIB ) ) IN ('IBSEST','IBSMUN','CBSFED')
                 THEN 'ENTRA no arquivo'
            WHEN (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
                   WHERE B.F2B_REGRA  = D.F2D_TRIB
                     AND B.D_E_L_E_T_ = ' ') IS NOT NULL
                 THEN 'DESCARTADO - a F2B so tem esta regra em OUTRA filial'
            ELSE 'DESCARTADO - regra nao traduz em sigla, ou nao e da Reforma'
       END                                                           AS VEREDITO
  FROM ( SELECT F2D_FILIAL,
                F2D_TRIB,
                COUNT(*)        QT_LINHAS,
                SUM(F2D_VALOR)  VLR_TOTAL
           FROM F2D100
          WHERE F2D_TABELA IN ('SD1','SD2')
            AND F2D_DTEXCL  = ' '
            AND D_E_L_E_T_  = ' '
          GROUP BY F2D_FILIAL, F2D_TRIB ) D
 ORDER BY D.VLR_TOTAL DESC
 FETCH FIRST 300 ROWS ONLY
;
