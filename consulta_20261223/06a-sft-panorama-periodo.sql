SELECT SFT.FT_FILIAL,
       SFT.FT_TIPOMOV,
       COUNT(*)                                                      AS QT_ITENS,
       SUM(CASE WHEN TRIM(SFT.FT_IDTRIB) IS NULL
                THEN 1 ELSE 0 END)                                   AS SEM_IDTRIB,
       SUM(CASE WHEN TRIM(SFT.FT_IDTRIB) IS NOT NULL
                      AND NOT EXISTS ( SELECT 1 FROM F2D100 F2D
                                        WHERE F2D.F2D_FILIAL = SFT.FT_FILIAL
                                          AND F2D.F2D_IDREL  = SFT.FT_IDTRIB
                                          AND F2D.F2D_DTEXCL = ' '
                                          AND F2D.D_E_L_E_T_ = ' ' )
                THEN 1 ELSE 0 END)                                   AS IDTRIB_SEM_F2D,
       SUM(CASE WHEN EXISTS ( SELECT 1 FROM F2D100 F2D
                               WHERE F2D.F2D_FILIAL = SFT.FT_FILIAL
                                 AND F2D.F2D_IDREL  = SFT.FT_IDTRIB
                                 AND F2D.F2D_DTEXCL = ' '
                                 AND F2D.D_E_L_E_T_ = ' ' )
                THEN 1 ELSE 0 END)                                   AS COM_F2D
  FROM SFT100 SFT
 WHERE SFT.FT_EMISSAO BETWEEN '20261201' AND '20261231'
   AND SFT.D_E_L_E_T_  = ' '
 GROUP BY SFT.FT_FILIAL, SFT.FT_TIPOMOV
 ORDER BY 1, 2
;
