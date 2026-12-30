SELECT '[' || F2D.F2D_FILIAL || ']'               AS F2D_FILIAL,
       F2D.F2D_TABELA,
       '[' || F2D.F2D_DTEXCL || ']'               AS F2D_DTEXCL,
       F2D.D_E_L_E_T_                             AS DELETADO,
       COUNT(*)                                   AS QT_LINHAS,
       SUM(F2D.F2D_VALOR)                         AS VALOR,
       CASE WHEN F2D.F2D_TABELA NOT IN ('SD1','SD2')
            THEN '*** F2D_TABELA fora do filtro da rotina ***'
            WHEN TRIM(F2D.F2D_DTEXCL) IS NOT NULL
            THEN '*** excluida logicamente no Configurador ***'
            WHEN F2D.D_E_L_E_T_ <> ' '
            THEN '*** deletada ***'
            ELSE 'passaria no filtro - conferir a filial' END         AS VEREDITO
  FROM F2D100 F2D
 WHERE F2D.F2D_IDREL IN ( SELECT S.FT_IDTRIB FROM SFT100 S
                           WHERE S.FT_NFISCAL = '000038889'
                             AND S.FT_SERIE   = '101'
                             AND S.FT_TIPOMOV = 'S'
                             AND TRIM(S.FT_IDTRIB) IS NOT NULL
                             AND S.D_E_L_E_T_ = ' ' )
 GROUP BY F2D.F2D_FILIAL, F2D.F2D_TABELA, F2D.F2D_DTEXCL, F2D.D_E_L_E_T_
 ORDER BY 5 DESC
;
