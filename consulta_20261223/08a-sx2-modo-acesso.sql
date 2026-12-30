SELECT SX2.X2_CHAVE                               AS TABELA,
       SX2.X2_NOME,
       SX2.X2_MODO,
       CASE SX2.X2_MODO
            WHEN 'C' THEN 'COMPARTILHADA - xFilial() devolve BRANCO'
            WHEN 'E' THEN 'EXCLUSIVA - xFilial() devolve a filial corrente'
            ELSE 'modo nao esperado' END          AS EFEITO_NO_XFILIAL,
       SX2.X2_UNICO
  FROM SX2100 SX2
 WHERE SX2.X2_CHAVE IN ('F2D','F2B','CJ3','SFT','SF3','SD1','SD2','SB1','SA1','SA2')
   AND SX2.D_E_L_E_T_ = ' '
 ORDER BY SX2.X2_CHAVE
;
