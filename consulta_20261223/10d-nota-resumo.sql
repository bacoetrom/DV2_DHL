SELECT COUNT(DISTINCT SFT.FT_ITEM)                                   AS QT_ITENS,
       COUNT(DISTINCT CASE WHEN TRIM(SFT.FT_IDTRIB) IS NULL
                           THEN SFT.FT_ITEM END)                     AS ITENS_SEM_IDTRIB,
       COUNT(F2D.F2D_ID)                                             AS QT_LINHAS_F2D,
       NVL(SUM(F2D.F2D_VALOR),0)                                     AS VLR_TOTAL_F2D,
       CASE WHEN COUNT(F2D.F2D_ID) = 0
            THEN 'sem F2D para a nota - a apuracao nao gerou tributo'
            WHEN NVL(SUM(F2D.F2D_VALOR),0) = 0
            THEN 'ha F2D mas com valor ZERO - apuracao rodou vazia'
            ELSE 'ha tributo na F2D - se o arquivo saiu zerado, comparar 11c com 04b'
       END                                                           AS VEREDITO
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
;
