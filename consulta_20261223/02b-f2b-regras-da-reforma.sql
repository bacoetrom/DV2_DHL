SELECT F2B.F2B_FILIAL,
       F2B.F2B_TRIB                              AS SIGLA,
       F2B.F2B_REGRA                             AS REGRA,
       F2B.F2B_ALTERA,
       CASE WHEN F2B.F2B_ALTERA = '2' THEN 'VIGENTE (usado pelo nivel 1)'
            ELSE 'nao vigente' END               AS SITUACAO,
       CASE WHEN TRIM(F2B.F2B_REGRA) IN ('TR0001','TR0002','TR0003')
            THEN '<<< era o conteudo antigo do parametro'
            ELSE '' END                          AS OBS
  FROM F2B100 F2B
 WHERE F2B.F2B_TRIB IN ('IBSEST','IBSMUN','CBSFED')
   AND F2B.D_E_L_E_T_ = ' '
 ORDER BY F2B.F2B_TRIB, F2B.F2B_REGRA, F2B.F2B_ALTERA
;
