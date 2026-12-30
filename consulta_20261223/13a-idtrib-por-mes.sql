SELECT SUBSTR(SFT.FT_EMISSAO,1,6)                                    AS MES,
       SFT.FT_TIPOMOV,
       COUNT(*)                                                      AS QT_ITENS,
       SUM(CASE WHEN TRIM(SFT.FT_IDTRIB) IS NOT NULL
                THEN 1 ELSE 0 END)                                   AS COM_IDTRIB,
       SUM(CASE WHEN TRIM(SFT.FT_IDTRIB) IS NULL
                THEN 1 ELSE 0 END)                                   AS SEM_IDTRIB,
       SUM(CASE WHEN EXISTS ( SELECT 1 FROM F2D100 F
                               WHERE F.F2D_IDREL  = SFT.FT_IDTRIB
                                 AND F.F2D_DTEXCL = ' '
                                 AND F.D_E_L_E_T_ = ' '
                                 AND TRIM(F.F2D_IDREL) IS NOT NULL )
                THEN 1 ELSE 0 END)                                   AS COM_F2D
  FROM SFT100 SFT
 WHERE SFT.FT_EMISSAO >= '20260101'
   AND SFT.D_E_L_E_T_  = ' '
 GROUP BY SUBSTR(SFT.FT_EMISSAO,1,6), SFT.FT_TIPOMOV
 ORDER BY 1, 2
;
