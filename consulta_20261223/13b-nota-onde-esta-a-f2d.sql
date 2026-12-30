SELECT SFT.FT_FILIAL,
       SFT.FT_TIPOMOV,
       SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       SFT.FT_EMISSAO,
       SFT.FT_CLIEFOR,
       SFT.FT_LOJA,
       SFT.FT_TOTAL,
       '[' || SFT.FT_IDTRIB || ']'                                   AS FT_IDTRIB,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_IDREL = SFT.FT_IDTRIB
           AND TRIM(F.F2D_IDREL) IS NOT NULL
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_QUALQUER,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_IDREL = SFT.FT_IDTRIB
           AND F.F2D_TABELA = 'SD2'
           AND TRIM(F.F2D_IDREL) IS NOT NULL
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_SD2,
       (SELECT COUNT(*) FROM F2D100 F
         WHERE F.F2D_IDREL = SFT.FT_IDTRIB
           AND F.F2D_TABELA = 'SD1'
           AND TRIM(F.F2D_IDREL) IS NOT NULL
           AND F.D_E_L_E_T_ = ' ')                                   AS F2D_SD1,
       (SELECT MAX(F.F2D_TABELA) FROM F2D100 F
         WHERE F.F2D_IDREL = SFT.FT_IDTRIB
           AND TRIM(F.F2D_IDREL) IS NOT NULL
           AND F.D_E_L_E_T_ = ' ')                                   AS TABELA_NA_F2D,
       (SELECT MAX(F.F2D_FILIAL) FROM F2D100 F
         WHERE F.F2D_IDREL = SFT.FT_IDTRIB
           AND TRIM(F.F2D_IDREL) IS NOT NULL
           AND F.D_E_L_E_T_ = ' ')                                   AS FILIAL_NA_F2D,
       CASE WHEN TRIM(SFT.FT_IDTRIB) IS NULL
            THEN 'item SEM FT_IDTRIB - nunca passou pelo Configurador'
            WHEN NOT EXISTS ( SELECT 1 FROM F2D100 F
                               WHERE F.F2D_IDREL = SFT.FT_IDTRIB
                                 AND TRIM(F.F2D_IDREL) IS NOT NULL
                                 AND F.D_E_L_E_T_ = ' ' )
            THEN 'tem ID mas a F2D nao tem nenhuma linha para ele'
            ELSE 'tem F2D - conferir tabela e filial nas colunas ao lado'
       END                                                           AS VEREDITO
  FROM SFT100 SFT
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_FILIAL, SFT.FT_TIPOMOV, SFT.FT_ITEM
;
