SELECT F2B.F2B_FILIAL,
       F2B.F2B_TRIB                              AS SIGLA,
       F2B.F2B_ALTERA,
       COUNT(*)                                  AS QT_REGRAS,
       MIN(F2B.F2B_REGRA)                        AS REGRA_MIN,
       MAX(F2B.F2B_REGRA)                        AS REGRA_MAX
  FROM F2B100 F2B
 WHERE F2B.D_E_L_E_T_ = ' '
 GROUP BY F2B.F2B_FILIAL, F2B.F2B_TRIB, F2B.F2B_ALTERA
 ORDER BY F2B.F2B_FILIAL, F2B.F2B_TRIB, F2B.F2B_ALTERA
;
