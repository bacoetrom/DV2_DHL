SELECT SX6.X6_VAR                                AS PARAMETRO,
       '[' || SX6.X6_CONTEUD || ']'              AS CONTEUDO,

       (SELECT COUNT(*) FROM F2B100 B1
         WHERE TRIM(B1.F2B_TRIB)  = TRIM(SX6.X6_CONTEUD)
           AND B1.D_E_L_E_T_ = ' ')              AS BATE_COMO_SIGLA,

       (SELECT COUNT(*) FROM F2B100 B2
         WHERE TRIM(B2.F2B_REGRA) = TRIM(SX6.X6_CONTEUD)
           AND B2.D_E_L_E_T_ = ' ')              AS BATE_COMO_REGRA,

       CASE
            WHEN TRIM(SX6.X6_CONTEUD) IS NULL
                 THEN '*** CAUSA - parametro VAZIO ***'
            WHEN (SELECT COUNT(*) FROM F2B100 B3
                   WHERE TRIM(B3.F2B_TRIB) = TRIM(SX6.X6_CONTEUD)
                     AND B3.D_E_L_E_T_ = ' ') > 0
                 THEN 'OK - e sigla, a rotina vai casar'
            WHEN (SELECT COUNT(*) FROM F2B100 B4
                   WHERE TRIM(B4.F2B_REGRA) = TRIM(SX6.X6_CONTEUD)
                     AND B4.D_E_L_E_T_ = ' ') > 0
                 THEN '*** CAUSA CONFIRMADA - e CODIGO DE REGRA, nunca casa ***'
            ELSE '*** CAUSA CONFIRMADA - nao existe na F2B ***'
       END                                       AS VEREDITO

  FROM SX6100 SX6
 WHERE SX6.X6_VAR IN ('ZZ_TRIBSUF','ZZ_TRIBSMU','ZZ_TRIBCBS')
   AND SX6.D_E_L_E_T_ = ' '
 ORDER BY SX6.X6_VAR
;
