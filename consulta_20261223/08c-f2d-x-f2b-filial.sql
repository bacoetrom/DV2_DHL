SELECT F2D.F2D_FILIAL                             AS FILIAL_F2D,
       COUNT(*)                                   AS QT_LINHAS_F2D,
       SUM(CASE WHEN EXISTS ( SELECT 1 FROM F2B100 F2B
                               WHERE F2B.F2B_FILIAL = F2D.F2D_FILIAL
                                 AND F2B.F2B_REGRA  = F2D.F2D_TRIB
                                 AND F2B.D_E_L_E_T_ = ' ' )
                THEN 1 ELSE 0 END)                AS ACHA_NA_MESMA_FILIAL,
       SUM(CASE WHEN EXISTS ( SELECT 1 FROM F2B100 F2B
                               WHERE F2B.F2B_REGRA  = F2D.F2D_TRIB
                                 AND F2B.D_E_L_E_T_ = ' ' )
                     AND NOT EXISTS ( SELECT 1 FROM F2B100 F2B
                                       WHERE F2B.F2B_FILIAL = F2D.F2D_FILIAL
                                         AND F2B.F2B_REGRA  = F2D.F2D_TRIB
                                         AND F2B.D_E_L_E_T_ = ' ' )
                THEN 1 ELSE 0 END)                AS SO_ACHA_EM_OUTRA_FILIAL,
       SUM(CASE WHEN NOT EXISTS ( SELECT 1 FROM F2B100 F2B
                                   WHERE F2B.F2B_REGRA  = F2D.F2D_TRIB
                                     AND F2B.D_E_L_E_T_ = ' ' )
                THEN 1 ELSE 0 END)                AS NAO_ACHA_EM_LUGAR_NENHUM
  FROM F2D100 F2D
 WHERE F2D.F2D_TABELA IN ('SD1','SD2')
   AND F2D.F2D_DTEXCL = ' '
   AND F2D.D_E_L_E_T_ = ' '
 GROUP BY F2D.F2D_FILIAL
 ORDER BY 1
;
