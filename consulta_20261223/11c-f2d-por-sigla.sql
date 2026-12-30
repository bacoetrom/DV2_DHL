SELECT X.SIGLA_USADA,
       COUNT(*)                                   AS QT_LINHAS,
       COUNT(DISTINCT X.IDREL)                    AS QT_ITENS,
       MAX(X.F2D_BASE)                            AS BASE_MAX,
       MAX(X.F2D_ALIQ)                            AS ALIQ_MAX,
       SUM(X.F2D_VALOR)                           AS VALOR_SOMADO,
       CASE WHEN TRIM(X.SIGLA_USADA) IN ('IBSEST','IBSMUN','CBSFED')
            THEN 'reconhecida pelo default do safxrtc.ch v3'
            ELSE '*** nao e sigla padrao - conferir cadastro da F2B ***' END AS VEREDITO
  FROM ( SELECT F2D.F2D_IDREL IDREL,
                F2D.F2D_BASE, F2D.F2D_ALIQ, F2D.F2D_VALOR,
                COALESCE( (SELECT MAX(B.F2B_TRIB) FROM F2B100 B
                            WHERE B.F2B_FILIAL = F2D.F2D_FILIAL
                              AND B.F2B_REGRA  = F2D.F2D_TRIB
                              AND B.F2B_ALTERA = '2'
                              AND B.D_E_L_E_T_ = ' ')
                        , (SELECT MAX(B2.F2B_TRIB) FROM F2B100 B2
                            WHERE B2.F2B_FILIAL = F2D.F2D_FILIAL
                              AND B2.F2B_REGRA  = F2D.F2D_TRIB
                              AND B2.D_E_L_E_T_ = ' ')
                        , F2D.F2D_TRIB ) SIGLA_USADA
           FROM F2D100 F2D
          WHERE F2D.F2D_TABELA  = 'SD2'
            AND F2D.F2D_DTEXCL  = ' '
            AND F2D.D_E_L_E_T_  = ' '
            AND F2D.F2D_IDREL IN ( SELECT S.FT_IDTRIB FROM SFT100 S
                                    WHERE S.FT_NFISCAL = '000038889'
                                      AND S.FT_SERIE   = '101'
                                      AND S.FT_TIPOMOV = 'S'
                                      AND TRIM(S.FT_IDTRIB) IS NOT NULL
                                      AND S.D_E_L_E_T_ = ' ' ) ) X
 GROUP BY X.SIGLA_USADA
 ORDER BY 6 DESC
;
