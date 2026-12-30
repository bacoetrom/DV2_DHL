SELECT D.F2B_FILIAL,
       D.F2B_REGRA                               AS REGRA,
       COUNT(*)                                  AS QT_SIGLAS,
       LISTAGG(D.F2B_TRIB, ' | ')
           WITHIN GROUP (ORDER BY D.F2B_TRIB)    AS SIGLAS,
       (SELECT COUNT(*) FROM F2B100 V
         WHERE V.F2B_FILIAL = D.F2B_FILIAL
           AND V.F2B_REGRA  = D.F2B_REGRA
           AND V.F2B_ALTERA = '2'
           AND V.D_E_L_E_T_ = ' ')               AS QT_VIGENTES
  FROM ( SELECT DISTINCT F2B.F2B_FILIAL, F2B.F2B_REGRA, F2B.F2B_TRIB
           FROM F2B100 F2B
          WHERE F2B.D_E_L_E_T_ = ' ' ) D
 GROUP BY D.F2B_FILIAL, D.F2B_REGRA
HAVING COUNT(*) > 1
 ORDER BY 3 DESC, 2
;
