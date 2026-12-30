SELECT COUNT(*)                                                      AS QT_LINHAS_SX6,
       COUNT(DISTINCT SX6.X6_VAR)                                    AS QT_PARAMETROS,
       SUM(CASE WHEN SX6.X6_VAR LIKE 'ZZ_%' THEN 1 ELSE 0 END)       AS QT_CUSTOMIZADOS,
       MIN(SX6.X6_VAR)                                               AS PRIMEIRO,
       MAX(SX6.X6_VAR)                                               AS ULTIMO
  FROM SX6100 SX6
 WHERE SX6.D_E_L_E_T_ = ' '
;
