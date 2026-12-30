SELECT X.F2D_IDREL                                                   AS IDREL,
       X.SIGLA,
       COUNT(*)                                                      AS QT_LINHAS,
       COUNT(DISTINCT X.CST)                                         AS QT_CST_DIFERENTES,
       MAX(X.CST)                                                    AS CST_QUE_O_FONTE_ESCOLHE,
       MAX(CASE WHEN X.F2D_VALOR <> 0 THEN X.CST ELSE ' ' END)       AS CST_DA_LINHA_COM_VALOR,
       MAX(X.F2D_BASE)                                               AS BASE,
       MAX(X.F2D_ALIQ)                                               AS ALIQ,
       SUM(X.F2D_VALOR)                                              AS VALOR,
       CASE
            WHEN COUNT(DISTINCT X.CST) <= 1
                 THEN 'ok - CST unico'
            WHEN MAX(X.CST) IN ('400','410','820')
                 AND SUM(X.F2D_VALOR) <> 0
                 THEN 'BUG - o MAX escolhe CST sem base e ZERA um tributo que tem valor'
            ELSE 'ATENCAO - mais de um CST para a mesma sigla'
       END                                                           AS VEREDITO
  FROM ( SELECT F2D.F2D_IDREL,
                F2D.F2D_BASE,
                F2D.F2D_ALIQ,
                F2D.F2D_VALOR,
                COALESCE( (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
                            WHERE B.F2B_FILIAL = F2D.F2D_FILIAL
                              AND B.F2B_REGRA  = F2D.F2D_TRIB
                              AND B.F2B_ALTERA = '2'
                              AND B.D_E_L_E_T_ = ' ')
                        , (SELECT MAX(B2.F2B_TRIB) FROM F2B100 B2
                            WHERE B2.F2B_FILIAL = F2D.F2D_FILIAL
                              AND B2.F2B_REGRA  = F2D.F2D_TRIB
                              AND B2.D_E_L_E_T_ = ' ')
                        , F2D.F2D_TRIB ) SIGLA,
                (SELECT MAX(C.CJ3_CST) FROM CJ3100 C
                  WHERE C.CJ3_IDF2D  = F2D.F2D_ID
                    AND C.D_E_L_E_T_ = ' ') CST
           FROM F2D100 F2D
          WHERE F2D.F2D_TABELA = 'SD2'
            AND F2D.D_E_L_E_T_ = ' '
            AND F2D.F2D_IDREL IN ( SELECT S.FT_IDTRIB FROM SFT100 S
                                    WHERE S.FT_NFISCAL = '000038889'
                                      AND S.FT_SERIE   = '101'
                                      AND S.FT_TIPOMOV = 'S'
                                      AND TRIM(S.FT_IDTRIB) IS NOT NULL
                                      AND S.D_E_L_E_T_ = ' ' ) ) X
 GROUP BY X.F2D_IDREL, X.SIGLA
 ORDER BY X.F2D_IDREL, X.SIGLA
;
