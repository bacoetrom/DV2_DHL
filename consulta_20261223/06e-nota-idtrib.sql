SELECT SFT.FT_FILIAL, SFT.FT_TIPOMOV, SFT.FT_ITEM, SFT.FT_PRODUTO,
       SFT.FT_EMISSAO, SFT.FT_TOTAL, SFT.FT_CLIEFOR, SFT.FT_LOJA,
       '[' || SFT.FT_IDTRIB || ']'                AS FT_IDTRIB,
       CASE WHEN TRIM(SFT.FT_IDTRIB) IS NULL
            THEN '*** SEM ID - item sai zerado sem erro ***'
            WHEN NOT EXISTS ( SELECT 1 FROM F2D100 F2D
                               WHERE F2D.F2D_FILIAL = SFT.FT_FILIAL
                                 AND F2D.F2D_IDREL  = SFT.FT_IDTRIB
                                 AND F2D.F2D_DTEXCL = ' '
                                 AND F2D.D_E_L_E_T_ = ' ' )
            THEN '*** ID preenchido mas sem F2D ***'
            ELSE 'ok - tem F2D' END               AS VEREDITO
  FROM SFT100 SFT
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
   AND SFT.D_E_L_E_T_ = ' '
 ORDER BY SFT.FT_FILIAL, SFT.FT_TIPOMOV, SFT.FT_ITEM
;
