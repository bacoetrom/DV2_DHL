SELECT COUNT(*)                                                      AS QT_CJ3_TOTAL,
       SUM(CASE WHEN EXISTS (SELECT 1 FROM F2D100 F
                              WHERE F.F2D_ID = CJ3.CJ3_IDF2D
                                AND F.D_E_L_E_T_ = ' ')
                THEN 1 ELSE 0 END)                                   AS COM_F2D,
       SUM(CASE WHEN TRIM(CJ3.CJ3_IDF2D) IS NULL THEN 1 ELSE 0 END)  AS IDF2D_VAZIO
  FROM CJ3100 CJ3
 WHERE CJ3.D_E_L_E_T_ = ' '
;
