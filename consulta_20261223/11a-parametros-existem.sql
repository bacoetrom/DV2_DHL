SELECT 'ZZ_TRIBSUF' AS PARAMETRO,
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBSUF' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE '*** NAO EXISTE - vale o default do .ch compilado ***' END AS SITUACAO,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_TRIBSUF' AND D_E_L_E_T_ = ' '), '<null>') AS CONTEUDO
  FROM DUAL
UNION ALL
SELECT 'ZZ_TRIBSMU',
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBSMU' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE '*** NAO EXISTE - vale o default do .ch compilado ***' END,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_TRIBSMU' AND D_E_L_E_T_ = ' '), '<null>')
  FROM DUAL
UNION ALL
SELECT 'ZZ_TRIBCBS',
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBCBS' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE '*** NAO EXISTE - vale o default do .ch compilado ***' END,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_TRIBCBS' AND D_E_L_E_T_ = ' '), '<null>')
  FROM DUAL
UNION ALL
SELECT 'ZZ_SFXCCLT',
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_SFXCCLT' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE 'NAO EXISTE - posicoes 28/38 saem em branco' END,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_SFXCCLT' AND D_E_L_E_T_ = ' '), '<null>')
  FROM DUAL
;
