SELECT SFT.FT_FILIAL,
       SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       '[' || SFT.FT_IDTRIB || ']'                AS FT_IDTRIB,
       F2D.F2D_ID,
       '[' || F2D.F2D_TRIB || ']'                 AS F2D_TRIB_CRU,
       LENGTH(F2D.F2D_TRIB)                       AS TAM_GRAVADO,
       LENGTH(TRIM(F2D.F2D_TRIB))                 AS TAM_CONTEUDO,
       F2D.F2D_TABELA,
       '[' || F2D.F2D_FILIAL || ']'               AS F2D_FILIAL,
       F2D.F2D_BASE,
       F2D.F2D_ALIQ,
       F2D.F2D_VALOR,
       '[' || F2D.F2D_DTEXCL || ']'               AS F2D_DTEXCL,

       (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
         WHERE B.F2B_FILIAL = F2D.F2D_FILIAL
           AND B.F2B_REGRA  = F2D.F2D_TRIB
           AND B.F2B_ALTERA = '2'
           AND B.D_E_L_E_T_ = ' ')                AS SIGLA_VIGENTE,
       (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
         WHERE B.F2B_FILIAL = F2D.F2D_FILIAL
           AND B.F2B_REGRA  = F2D.F2D_TRIB
           AND B.D_E_L_E_T_ = ' ')                AS SIGLA_QUALQUER,
       (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
         WHERE B.F2B_REGRA  = F2D.F2D_TRIB
           AND B.D_E_L_E_T_ = ' ')                AS SIGLA_SEM_FILIAL,

       (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
         WHERE C.CJ3_IDF2D  = F2D.F2D_ID
           AND C.D_E_L_E_T_ = ' ')                AS CST_CJ3

  FROM SFT100 SFT
  LEFT JOIN F2D100 F2D
         ON F2D.F2D_FILIAL  = SFT.FT_FILIAL
        AND F2D.F2D_IDREL   = SFT.FT_IDTRIB
        AND F2D.F2D_TABELA  = 'SD2'
        AND F2D.F2D_DTEXCL  = ' '
        AND F2D.D_E_L_E_T_  = ' '
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.FT_TIPOMOV = 'S'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_FILIAL, SFT.FT_ITEM, F2D.F2D_ID
;
