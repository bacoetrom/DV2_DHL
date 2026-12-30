SELECT SX6.X6_FIL,
       SX6.X6_VAR,
       SX6.X6_TIPO,
       '[' || SX6.X6_CONTEUD || ']'              AS CONTEUDO,
       SX6.X6_DESCRIC,
       CASE SX6.X6_VAR
            WHEN 'ZZ_TRIBSUF' THEN 'Sigla do IBS estadual - esperado IBSEST'
            WHEN 'ZZ_TRIBSMU' THEN 'Sigla do IBS municipal - esperado IBSMUN'
            WHEN 'ZZ_TRIBCBS' THEN 'Sigla da CBS - esperado CBSFED'
            WHEN 'ZZ_TRIBSEL' THEN 'Imposto Seletivo - vazio mantem IS zerado (OK)'
            WHEN 'ZZ_SFXCCLT' THEN 'Campo CJ3_ do cClassTrib - vazio deixa pos. 28 e 38 em branco'
            WHEN 'ZZ_SFX3007' THEN 'Liga/desliga a geracao - hoje forcado .T. no fonte'
            WHEN 'ZZ_SFX3DAT' THEN 'Data base do periodo - 1 = F3_ENTRADA, 2 = F3_EMISSAO'
            WHEN 'ZZ_SFX3TOT' THEN 'Composicao da posicao 130'
            ELSE ''
       END                                       AS O_QUE_E,
       CASE
            WHEN SX6.X6_VAR IN ('ZZ_TRIBSUF','ZZ_TRIBSMU','ZZ_TRIBCBS')
                 AND TRIM(SX6.X6_CONTEUD) IN ('IBSEST','IBSMUN','CBSFED')
                 THEN 'OK - sigla'
            WHEN SX6.X6_VAR IN ('ZZ_TRIBSUF','ZZ_TRIBSMU','ZZ_TRIBCBS')
                 AND TRIM(SX6.X6_CONTEUD) IS NULL
                 THEN 'CAUSA - existe mas esta VAZIO, compara contra vazio'
            WHEN SX6.X6_VAR IN ('ZZ_TRIBSUF','ZZ_TRIBSMU','ZZ_TRIBCBS')
                 THEN 'CAUSA - nao e sigla, parece codigo de regra'
            ELSE ''
       END                                       AS VEREDITO
  FROM SX6100 SX6
 WHERE SX6.X6_VAR IN ( 'ZZ_TRIBSUF', 'ZZ_TRIBSMU', 'ZZ_TRIBCBS', 'ZZ_TRIBSEL',
                       'ZZ_SFXCCLT', 'ZZ_SFX3007', 'ZZ_SFX3008', 'ZZ_SFX3DAT',
                       'ZZ_SFX3TOT', 'ZZ_TXTINUT' )
   AND SX6.D_E_L_E_T_ = ' '
 ORDER BY SX6.X6_VAR, SX6.X6_FIL
;
