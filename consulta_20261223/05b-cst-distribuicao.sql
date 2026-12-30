SELECT TRIM(CJ3.CJ3_CST)                          AS CST,
       COUNT(*)                                   AS QT_LINHAS,
       COUNT(DISTINCT CJ3.CJ3_IDF2D)              AS QT_F2D,
       CASE
            WHEN TRIM(CJ3.CJ3_CST) IN ('400','410','820')
                 THEN 'ZERA base/aliq/valor de IBS-CBS (cstSemBase)'
            WHEN TRIM(CJ3.CJ3_CST) IN ('620','800','810','811')
                 THEN 'NAO EXPORTADO - so vai para o log (cstOutroGrupo)'
            WHEN TRIM(CJ3.CJ3_CST) IS NULL
                 THEN 'SEM CST - sem fallback na saida, sai em branco'
            ELSE 'exporta normalmente'
       END                                        AS EFEITO_NO_ARQUIVO
  FROM CJ3100 CJ3
 WHERE CJ3.D_E_L_E_T_ = ' '
   AND EXISTS ( SELECT 1 FROM F2D100 F2D
                 WHERE F2D.F2D_ID      = CJ3.CJ3_IDF2D
                   AND F2D.F2D_TABELA IN ('SD1','SD2')
                   AND F2D.F2D_DTEXCL  = ' '
                   AND F2D.D_E_L_E_T_  = ' ' )
 GROUP BY TRIM(CJ3.CJ3_CST)
 ORDER BY 2 DESC
;
