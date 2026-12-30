SELECT F2B.F2B_FILIAL,
       F2B.F2B_REGRA                                                 AS REGRA,
       F2B.F2B_TRIB                                                  AS SIGLA,
       F2B.F2B_ALTERA,
       CASE WHEN F2B.F2B_ALTERA = '2'
            THEN 'VIGENTE - usado pelo nivel 1 do COALESCE'
            ELSE 'nao vigente - so o nivel 2 enxerga' END            AS SITUACAO,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_FILIAL = F2B.F2B_FILIAL
           AND F.F2D_TRIB   = F2B.F2B_REGRA
           AND F.F2D_DTEXCL = ' '
           AND F.D_E_L_E_T_ = ' ')                                   AS LINHAS_NA_F2D,
       (SELECT NVL(SUM(F.F2D_VALOR),0) FROM F2D100 F
         WHERE F.F2D_FILIAL = F2B.F2B_FILIAL
           AND F.F2D_TRIB   = F2B.F2B_REGRA
           AND F.F2D_DTEXCL = ' '
           AND F.D_E_L_E_T_ = ' ')                                   AS VALOR_NA_F2D
  FROM F2B100 F2B
 WHERE F2B.F2B_TRIB IN ('IBSEST','IBSMUN','CBSFED')
   AND F2B.D_E_L_E_T_ = ' '
 ORDER BY F2B.F2B_FILIAL, F2B.F2B_TRIB, F2B.F2B_REGRA, F2B.F2B_ALTERA
;
