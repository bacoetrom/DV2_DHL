SELECT 'F2B_TRIB'                                                    AS CAMPO,
       (SELECT MAX(X3_TAMANHO) FROM SX3100
         WHERE X3_CAMPO = 'F2B_TRIB' AND D_E_L_E_T_ = ' ')           AS TAM_DECLARADO,
       MAX(LENGTH(F2B.F2B_TRIB))                                     AS TAM_GRAVADO,
       MAX(LENGTH(TRIM(F2B.F2B_TRIB)))                               AS TAM_CONTEUDO,
       CASE WHEN MAX(LENGTH(F2B.F2B_TRIB)) > MAX(LENGTH(TRIM(F2B.F2B_TRIB)))
            THEN '*** gravado com espacos - comparacao contra literal pode falhar ***'
            ELSE 'ok' END                                            AS VEREDITO
  FROM F2B100 F2B
 WHERE F2B.D_E_L_E_T_ = ' '
   AND TRIM(F2B.F2B_TRIB) IS NOT NULL
UNION ALL
SELECT 'F2D_TRIB',
       (SELECT MAX(X3_TAMANHO) FROM SX3100
         WHERE X3_CAMPO = 'F2D_TRIB' AND D_E_L_E_T_ = ' '),
       MAX(LENGTH(F2D.F2D_TRIB)),
       MAX(LENGTH(TRIM(F2D.F2D_TRIB))),
       CASE WHEN MAX(LENGTH(F2D.F2D_TRIB)) > MAX(LENGTH(TRIM(F2D.F2D_TRIB)))
            THEN '*** gravado com espacos - comparacao contra literal pode falhar ***'
            ELSE 'ok' END
  FROM F2D100 F2D
 WHERE F2D.D_E_L_E_T_ = ' '
   AND TRIM(F2D.F2D_TRIB) IS NOT NULL
;
