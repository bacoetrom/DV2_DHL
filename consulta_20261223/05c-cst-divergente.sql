SELECT D.IDREL,
       COUNT(*)                                   AS QT_CST_DIFERENTES,
       LISTAGG(D.CST, ' | ')
           WITHIN GROUP (ORDER BY D.CST)          AS CSTS,
       'cstEfetivo devolve VAZIO - campo sai em branco' AS EFEITO
  FROM ( SELECT DISTINCT F2D.F2D_IDREL IDREL, TRIM(CJ3.CJ3_CST) CST
           FROM F2D100 F2D
          INNER JOIN CJ3100 CJ3
                  ON CJ3.CJ3_IDF2D  = F2D.F2D_ID
                 AND CJ3.D_E_L_E_T_ = ' '
          WHERE F2D.F2D_TABELA IN ('SD1','SD2')
            AND F2D.F2D_DTEXCL  = ' '
            AND F2D.D_E_L_E_T_  = ' ' ) D
 GROUP BY D.IDREL
HAVING COUNT(*) > 1
 ORDER BY 2 DESC
 FETCH FIRST 200 ROWS ONLY
;
