SELECT SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       F2D.F2D_ID,
       '[' || F2D.F2D_TRIB || ']'                 AS F2D_TRIB,
       F2D.F2D_BASE,
       F2D.F2D_VALOR,
       TRIM( (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
               WHERE C.CJ3_IDF2D = F2D.F2D_ID
                 AND C.D_E_L_E_T_ = ' ') )        AS CST_CJ3,
       CASE
            WHEN TRIM( (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
                         WHERE C.CJ3_IDF2D = F2D.F2D_ID
                           AND C.D_E_L_E_T_ = ' ') ) IN ('400','410','820')
                 THEN '*** ZERA base/aliq/valor de IBS-CBS no arquivo ***'
            WHEN TRIM( (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
                         WHERE C.CJ3_IDF2D = F2D.F2D_ID
                           AND C.D_E_L_E_T_ = ' ') ) IN ('620','800','810','811')
                 THEN '*** NAO EXPORTADO - so log ***'
            WHEN TRIM( (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
                         WHERE C.CJ3_IDF2D = F2D.F2D_ID
                           AND C.D_E_L_E_T_ = ' ') ) IS NULL
                 THEN 'SEM CST - sai em branco (saida nao tem fallback)'
            ELSE 'exporta normalmente'
       END                                        AS EFEITO
  FROM SFT100 SFT
 INNER JOIN F2D100 F2D
         ON F2D.F2D_FILIAL  = SFT.FT_FILIAL
        AND F2D.F2D_IDREL   = SFT.FT_IDTRIB
        AND F2D.F2D_TABELA  = 'SD2'
        AND F2D.F2D_DTEXCL  = ' '
        AND F2D.D_E_L_E_T_  = ' '
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.FT_TIPOMOV = 'S'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_ITEM, F2D.F2D_ID
;
