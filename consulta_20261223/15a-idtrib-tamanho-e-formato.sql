SELECT SFT.FT_FILIAL,
       SFT.FT_TIPOMOV,
       SFT.FT_ITEM,
       '[' || SFT.FT_IDTRIB || ']'                                   AS FT_IDTRIB,
       LENGTH(SFT.FT_IDTRIB)                                         AS TAM_GRAVADO,
       LENGTH(TRIM(SFT.FT_IDTRIB))                                   AS TAM_CONTEUDO,
       CASE WHEN SFT.FT_IDTRIB = UPPER(SFT.FT_IDTRIB)
            THEN 'maiuscula' ELSE 'TEM MINUSCULA' END                AS CAIXA,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_IDREL = SFT.FT_IDTRIB
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_EXATO,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE TRIM(F.F2D_IDREL) = TRIM(SFT.FT_IDTRIB)
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_COM_TRIM,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE UPPER(TRIM(F.F2D_IDREL)) = UPPER(TRIM(SFT.FT_IDTRIB))
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_TRIM_UPPER,
       CASE
            WHEN TRIM(SFT.FT_IDTRIB) IS NULL
                 THEN 'item SEM FT_IDTRIB'
            WHEN (SELECT COUNT(*) FROM F2D100 F
                   WHERE F.F2D_IDREL = SFT.FT_IDTRIB
                     AND F.D_E_L_E_T_ = ' ') > 0
                 THEN 'OK - o join do fonte encontra'
            WHEN (SELECT COUNT(*) FROM F2D100 F
                   WHERE TRIM(F.F2D_IDREL) = TRIM(SFT.FT_IDTRIB)
                     AND F.D_E_L_E_T_ = ' ') > 0
                 THEN 'CAUSA - so casa com TRIM, o fonte precisa de TRIM no join'
            WHEN (SELECT COUNT(*) FROM F2D100 F
                   WHERE UPPER(TRIM(F.F2D_IDREL)) = UPPER(TRIM(SFT.FT_IDTRIB))
                     AND F.D_E_L_E_T_ = ' ') > 0
                 THEN 'CAUSA - so casa com TRIM e UPPER, caixa diferente'
            ELSE 'a F2D nao tem linha para este ID de jeito nenhum'
       END                                                           AS VEREDITO
  FROM SFT100 SFT
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_FILIAL, SFT.FT_TIPOMOV, SFT.FT_ITEM
;
