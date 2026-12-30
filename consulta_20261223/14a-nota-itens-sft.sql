SELECT SFT.FT_FILIAL,
       SFT.FT_TIPOMOV,
       SFT.FT_ITEM,
       SFT.FT_PRODUTO,
       SFT.FT_EMISSAO,
       SFT.FT_CLIEFOR,
       SFT.FT_LOJA,
       SFT.FT_TOTAL,
       SFT.FT_CFOP,
       '[' || SFT.FT_IDTRIB || ']'                                   AS FT_IDTRIB,
       LENGTH(SFT.FT_IDTRIB)                                         AS TAM_IDTRIB,
       SFT.D_E_L_E_T_                                                AS DELETADO
  FROM SFT100 SFT
 WHERE SFT.FT_NFISCAL = '000038889'
   AND SFT.FT_SERIE   = '101'
 ORDER BY SFT.FT_FILIAL, SFT.FT_TIPOMOV, SFT.FT_ITEM
;
