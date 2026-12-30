SELECT SFT.FT_FILIAL,
       SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       '[' || SFT.FT_IDTRIB || ']'                                   AS FT_IDTRIB,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_FILIAL = SFT.FT_FILIAL
           AND F.F2D_IDREL  = SFT.FT_IDTRIB
           AND F.F2D_TABELA = 'SD2'
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_TOTAL,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_FILIAL = SFT.FT_FILIAL
           AND F.F2D_IDREL  = SFT.FT_IDTRIB
           AND F.F2D_TABELA = 'SD2'
           AND F.F2D_DTEXCL = ' '
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_VIGENTE,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_FILIAL = SFT.FT_FILIAL
           AND F.F2D_IDREL  = SFT.FT_IDTRIB
           AND F.F2D_TABELA = 'SD2'
           AND TRIM(F.F2D_DTEXCL) IS NOT NULL
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_EXCLUIDA,
       (SELECT MAX(F.F2D_DTEXCL) FROM F2D100 F
         WHERE F.F2D_FILIAL = SFT.FT_FILIAL
           AND F.F2D_IDREL  = SFT.FT_IDTRIB
           AND F.F2D_TABELA = 'SD2'
           AND F.D_E_L_E_T_ = ' ')                                   AS DATA_EXCLUSAO,
       CASE WHEN TRIM(SFT.FT_IDTRIB) IS NULL
            THEN 'item SEM FT_IDTRIB - nunca apurado'
            WHEN (SELECT COUNT(*) FROM F2D100 F
                   WHERE F.F2D_FILIAL = SFT.FT_FILIAL
                     AND F.F2D_IDREL  = SFT.FT_IDTRIB
                     AND F.F2D_TABELA = 'SD2'
                     AND F.F2D_DTEXCL = ' '
                     AND F.D_E_L_E_T_ = ' ') > 0
            THEN 'OK - tem linha vigente'
            WHEN (SELECT COUNT(*) FROM F2D100 F
                   WHERE F.F2D_FILIAL = SFT.FT_FILIAL
                     AND F.F2D_IDREL  = SFT.FT_IDTRIB
                     AND F.F2D_TABELA = 'SD2'
                     AND F.D_E_L_E_T_ = ' ') > 0
            THEN 'CAUSA - toda a F2D do item esta EXCLUIDA'
            ELSE 'sem nenhuma linha na F2D'
       END                                                           AS VEREDITO
  FROM SFT100 SFT
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.FT_TIPOMOV = 'S'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_FILIAL, SFT.FT_ITEM
;
