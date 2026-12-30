SELECT 1 AS H,
       'H1 - sigla do IBS-UF casa com F2B_TRIB'                       AS HIPOTESE,
       'IBSEST'                                                       AS MEDIDO,
       CASE WHEN EXISTS (SELECT 1 FROM F2B100
                          WHERE TRIM(F2B_TRIB) = 'IBSEST'
                            AND D_E_L_E_T_ = ' ')
            THEN 'OK'
            WHEN EXISTS (SELECT 1 FROM F2B100
                          WHERE TRIM(F2B_REGRA) = 'IBSEST'
                            AND D_E_L_E_T_ = ' ')
            THEN 'FALHA - e CODIGO DE REGRA, trocar o parametro por IBSEST'
            ELSE 'FALHA - nao existe na F2B' END                      AS VEREDITO
  FROM DUAL
UNION ALL
SELECT 2, 'H2 - sigla do IBS-MUN casa com F2B_TRIB',
       'IBSMUN',
       CASE WHEN EXISTS (SELECT 1 FROM F2B100
                          WHERE TRIM(F2B_TRIB) = 'IBSMUN'
                            AND D_E_L_E_T_ = ' ')
            THEN 'OK'
            WHEN EXISTS (SELECT 1 FROM F2B100
                          WHERE TRIM(F2B_REGRA) = 'IBSMUN'
                            AND D_E_L_E_T_ = ' ')
            THEN 'FALHA - e CODIGO DE REGRA, trocar o parametro por IBSMUN'
            ELSE 'FALHA - nao existe na F2B' END
  FROM DUAL
UNION ALL
SELECT 3, 'H3 - sigla da CBS casa com F2B_TRIB',
       'CBSFED',
       CASE WHEN EXISTS (SELECT 1 FROM F2B100
                          WHERE TRIM(F2B_TRIB) = 'CBSFED'
                            AND D_E_L_E_T_ = ' ')
            THEN 'OK'
            WHEN EXISTS (SELECT 1 FROM F2B100
                          WHERE TRIM(F2B_REGRA) = 'CBSFED'
                            AND D_E_L_E_T_ = ' ')
            THEN 'FALHA - e CODIGO DE REGRA, trocar o parametro por CBSFED'
            ELSE 'FALHA - nao existe na F2B' END
  FROM DUAL
UNION ALL
SELECT 4, 'H4 - comparacao exata, o fonte nao usa TRIM',
       TO_CHAR( (SELECT COUNT(*) FROM F2B100
                  WHERE F2B_TRIB = 'IBSEST'
                    AND D_E_L_E_T_ = ' ') ) || ' exatas / ' ||
       TO_CHAR( (SELECT COUNT(*) FROM F2B100
                  WHERE TRIM(F2B_TRIB) = 'IBSEST'
                    AND D_E_L_E_T_ = ' ') ) || ' com TRIM',
       CASE WHEN (SELECT COUNT(*) FROM F2B100
                   WHERE F2B_TRIB = 'IBSEST'
                     AND D_E_L_E_T_ = ' ') = 0
             AND (SELECT COUNT(*) FROM F2B100
                   WHERE TRIM(F2B_TRIB) = 'IBSEST'
                     AND D_E_L_E_T_ = ' ') > 0
            THEN 'FALHA - espaco a direita em F2B_TRIB, o fonte precisa de TRIM'
            ELSE 'OK' END
  FROM DUAL
UNION ALL
SELECT 5, 'H5 - F2B tem registro vigente, F2B_ALTERA = 2',
       TO_CHAR( (SELECT COUNT(*) FROM F2B100
                  WHERE F2B_ALTERA = '2' AND D_E_L_E_T_ = ' ') ) || ' linhas',
       CASE WHEN (SELECT COUNT(*) FROM F2B100
                   WHERE F2B_ALTERA = '2' AND D_E_L_E_T_ = ' ') = 0
            THEN 'ATENCAO - nivel 1 do COALESCE nunca resolve, cai no nivel 2'
            ELSE 'OK' END
  FROM DUAL
UNION ALL
SELECT 6, 'H6 - F2D com linha em SD1 ou SD2',
       TO_CHAR( (SELECT COUNT(*) FROM F2D100
                  WHERE F2D_TABELA IN ('SD1','SD2')
                    AND F2D_DTEXCL = ' '
                    AND D_E_L_E_T_ = ' ') ) || ' linhas',
       CASE WHEN (SELECT COUNT(*) FROM F2D100
                   WHERE F2D_TABELA IN ('SD1','SD2')
                     AND F2D_DTEXCL = ' '
                     AND D_E_L_E_T_ = ' ') = 0
            THEN 'FALHA - nada para ler, ver F2D_TABELA e DTEXCL na consulta 06'
            ELSE 'OK' END
  FROM DUAL
UNION ALL
SELECT 8, 'H8 - CJ3 cobre as linhas da F2D, origem do CST',
       TO_CHAR( (SELECT COUNT(*) FROM F2D100 F
                  WHERE F.F2D_TABELA IN ('SD1','SD2')
                    AND F.F2D_DTEXCL = ' ' AND F.D_E_L_E_T_ = ' '
                    AND NOT EXISTS (SELECT 1 FROM CJ3100 C
                                     WHERE C.CJ3_IDF2D = F.F2D_ID
                                       AND C.D_E_L_E_T_ = ' ')) ) || ' linhas sem CJ3',
       CASE WHEN (SELECT COUNT(*) FROM F2D100 F
                   WHERE F.F2D_TABELA IN ('SD1','SD2')
                     AND F.F2D_DTEXCL = ' ' AND F.D_E_L_E_T_ = ' '
                     AND NOT EXISTS (SELECT 1 FROM CJ3100 C
                                      WHERE C.CJ3_IDF2D = F.F2D_ID
                                        AND C.D_E_L_E_T_ = ' ')) > 0
            THEN 'ATENCAO - CST vem vazio nessas linhas, ver consulta 05'
            ELSE 'OK' END
  FROM DUAL
UNION ALL
SELECT 9, 'H9 - ZZ_SFXCCLT aponta campo valido da CJ3',
       NVL( (SELECT TRIM(MAX(X6_CONTEUD)) FROM SX6100
              WHERE X6_VAR = 'ZZ_SFXCCLT' AND D_E_L_E_T_ = ' '), '<vazio>'),
       CASE WHEN (SELECT TRIM(MAX(X6_CONTEUD)) FROM SX6100
                   WHERE X6_VAR = 'ZZ_SFXCCLT' AND D_E_L_E_T_ = ' ') IS NULL
            THEN 'FALHA - posicoes 28 e 38 saem em branco, ver consulta 07a'
            WHEN NOT EXISTS (SELECT 1 FROM SX3100
                              WHERE TRIM(X3_CAMPO) = (SELECT TRIM(MAX(X6_CONTEUD))
                                                        FROM SX6100
                                                       WHERE X6_VAR = 'ZZ_SFXCCLT'
                                                         AND D_E_L_E_T_ = ' ')
                                AND X3_ARQUIVO = 'CJ3' AND D_E_L_E_T_ = ' ')
            THEN 'FALHA - campo nao existe na CJ3, o fonte ignora e sai branco'
            ELSE 'OK' END
  FROM DUAL
UNION ALL
SELECT 10, 'H10 - D1_ZZCSTIB existe, fallback de CST so na ENTRADA',
       CASE WHEN EXISTS (SELECT 1 FROM SX3100
                          WHERE X3_CAMPO = 'D1_ZZCSTIB' AND D_E_L_E_T_ = ' ')
            THEN 'existe' ELSE 'nao existe' END,
       CASE WHEN EXISTS (SELECT 1 FROM SX3100
                          WHERE X3_CAMPO = 'D1_ZZCSTIB' AND D_E_L_E_T_ = ' ')
            THEN 'OK'
            ELSE 'ATENCAO - sem fallback, item sem CST na CJ3 sai sem CST' END
  FROM DUAL
UNION ALL
SELECT 11, 'H11 - SFT com FT_IDTRIB preenchido',
       TO_CHAR( (SELECT COUNT(*) FROM SFT100
                  WHERE TRIM(FT_IDTRIB) IS NULL
                    AND D_E_L_E_T_ = ' ') ) || ' itens sem ID',
       CASE WHEN (SELECT COUNT(*) FROM SFT100
                   WHERE TRIM(FT_IDTRIB) IS NULL
                     AND D_E_L_E_T_ = ' ') > 0
            THEN 'ATENCAO - esses itens saem zerados sem erro, ver consulta 06'
            ELSE 'OK' END
  FROM DUAL
UNION ALL
SELECT 12, 'H12 - nota 000038889 serie 101 tem F2D em SD2',
       TO_CHAR( (SELECT COUNT(*) FROM F2D100 F2D
                  WHERE F2D.F2D_TABELA = 'SD2'
                    AND F2D.F2D_DTEXCL = ' '
                    AND F2D.D_E_L_E_T_ = ' '
                    AND F2D.F2D_IDREL IN (SELECT S.FT_IDTRIB FROM SFT100 S
                                           WHERE S.FT_NFISCAL = '000038889'
                                             AND S.FT_SERIE   = '101'
                                             AND S.FT_TIPOMOV = 'S'
                                             AND TRIM(S.FT_IDTRIB) IS NOT NULL
                                             AND S.D_E_L_E_T_ = ' ')) ) || ' linhas',
       CASE WHEN (SELECT COUNT(*) FROM F2D100 F2D
                   WHERE F2D.F2D_TABELA = 'SD2'
                     AND F2D.F2D_DTEXCL = ' '
                     AND F2D.D_E_L_E_T_ = ' '
                     AND F2D.F2D_IDREL IN (SELECT S.FT_IDTRIB FROM SFT100 S
                                            WHERE S.FT_NFISCAL = '000038889'
                                              AND S.FT_SERIE   = '101'
                                              AND S.FT_TIPOMOV = 'S'
                                              AND TRIM(S.FT_IDTRIB) IS NOT NULL
                                              AND S.D_E_L_E_T_ = ' ')) = 0
            THEN 'FALHA - sem F2D para a nota, ver consultas 11d e 11e'
            ELSE 'OK - ha F2D, ver 11c para o valor por sigla' END
  FROM DUAL
 ORDER BY 1
;
