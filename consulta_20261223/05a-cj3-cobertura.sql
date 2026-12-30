SELECT F2D.F2D_FILIAL,
       F2D.F2D_TABELA,
       COUNT(*)                                                      AS QT_LINHAS_F2D,
       SUM(CASE WHEN EXISTS (SELECT 1 FROM CJ3100 C
                              WHERE C.CJ3_IDF2D = F2D.F2D_ID
                                AND C.D_E_L_E_T_ = ' ')
                THEN 1 ELSE 0 END)                                   AS COM_CJ3,
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM CJ3100 C
                                  WHERE C.CJ3_IDF2D = F2D.F2D_ID
                                    AND C.D_E_L_E_T_ = ' ')
                THEN 1 ELSE 0 END)                                   AS SEM_CJ3,
       SUM(CASE WHEN TRIM( (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
                             WHERE C.CJ3_IDF2D = F2D.F2D_ID
                               AND C.D_E_L_E_T_ = ' ') ) IS NULL
                THEN 1 ELSE 0 END)                                   AS CJ3_SEM_CST
  FROM F2D100 F2D
 WHERE F2D.F2D_TABELA IN ('SD1','SD2')
   AND F2D.F2D_DTEXCL  = ' '
   AND F2D.D_E_L_E_T_  = ' '
 GROUP BY F2D.F2D_FILIAL, F2D.F2D_TABELA
 ORDER BY 1, 2
;
