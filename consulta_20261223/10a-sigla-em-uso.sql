SELECT 'ZZ_TRIBSUF'                                                  AS PARAMETRO,
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBSUF' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE 'NAO EXISTE - vale o default do .ch' END            AS SITUACAO,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_TRIBSUF' AND D_E_L_E_T_ = ' '), '<null>') AS CONTEUDO_SX6,
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBSUF' AND D_E_L_E_T_ = ' ')
            THEN NVL( (SELECT TRIM(MAX(X6_CONTEUD)) FROM SX6100
                        WHERE X6_VAR = 'ZZ_TRIBSUF' AND D_E_L_E_T_ = ' ')
                    , '<vazio>')
            ELSE 'IBSEST (default do .ch v3)' END                    AS SIGLA_EM_USO
  FROM DUAL
UNION ALL
SELECT 'ZZ_TRIBSMU',
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBSMU' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE 'NAO EXISTE - vale o default do .ch' END,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_TRIBSMU' AND D_E_L_E_T_ = ' '), '<null>'),
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBSMU' AND D_E_L_E_T_ = ' ')
            THEN NVL( (SELECT TRIM(MAX(X6_CONTEUD)) FROM SX6100
                        WHERE X6_VAR = 'ZZ_TRIBSMU' AND D_E_L_E_T_ = ' ')
                    , '<vazio>')
            ELSE 'IBSMUN (default do .ch v3)' END
  FROM DUAL
UNION ALL
SELECT 'ZZ_TRIBCBS',
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBCBS' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE 'NAO EXISTE - vale o default do .ch' END,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_TRIBCBS' AND D_E_L_E_T_ = ' '), '<null>'),
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_TRIBCBS' AND D_E_L_E_T_ = ' ')
            THEN NVL( (SELECT TRIM(MAX(X6_CONTEUD)) FROM SX6100
                        WHERE X6_VAR = 'ZZ_TRIBCBS' AND D_E_L_E_T_ = ' ')
                    , '<vazio>')
            ELSE 'CBSFED (default do .ch v3)' END
  FROM DUAL
UNION ALL
SELECT 'ZZ_SFXCCLT',
       CASE WHEN EXISTS (SELECT 1 FROM SX6100
                          WHERE X6_VAR = 'ZZ_SFXCCLT' AND D_E_L_E_T_ = ' ')
            THEN 'existe no SX6'
            ELSE 'NAO EXISTE - posicoes 28 e 38 em branco' END,
       NVL( (SELECT '[' || MAX(X6_CONTEUD) || ']' FROM SX6100
              WHERE X6_VAR = 'ZZ_SFXCCLT' AND D_E_L_E_T_ = ' '), '<null>'),
       'campo da CJ3 com o cClassTrib'
  FROM DUAL
;
