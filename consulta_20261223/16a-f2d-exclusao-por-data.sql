SELECT '[' || F2D.F2D_DTEXCL || ']'                                  AS F2D_DTEXCL,
       F2D.F2D_TABELA,
       COUNT(*)                                                      AS QT_LINHAS,
       COUNT(DISTINCT F2D.F2D_IDREL)                                 AS QT_ITENS,
       COUNT(DISTINCT F2D.F2D_FILIAL)                                AS QT_FILIAIS,
       SUM(F2D.F2D_VALOR)                                            AS VLR_TOTAL,
       CASE WHEN TRIM(F2D.F2D_DTEXCL) IS NULL
            THEN 'VIGENTE - a rotina le'
            ELSE 'EXCLUIDA - a rotina ignora' END                    AS SITUACAO
  FROM F2D100 F2D
 WHERE F2D.F2D_TABELA IN ('SD1','SD2')
   AND F2D.D_E_L_E_T_ = ' '
 GROUP BY F2D.F2D_DTEXCL, F2D.F2D_TABELA
 ORDER BY 1, 2
;
