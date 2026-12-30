SELECT F2D.F2D_FILIAL,
       F2D.F2D_TABELA,
       COUNT(*)                                   AS QT_LINHAS,
       COUNT(DISTINCT F2D.F2D_IDREL)              AS QT_IDREL,
       SUM(F2D.F2D_VALOR)                         AS VALOR_TOTAL,
       CASE WHEN F2D.F2D_TABELA IN ('SD1','SD2') THEN 'lido pela rotina'
            ELSE '*** IGNORADO pelo filtro F2D_TABELA ***' END AS SITUACAO
  FROM F2D100 F2D
 WHERE F2D.F2D_DTEXCL = ' '
   AND F2D.D_E_L_E_T_ = ' '
 GROUP BY F2D.F2D_FILIAL, F2D.F2D_TABELA
 ORDER BY 1, 3 DESC
;
