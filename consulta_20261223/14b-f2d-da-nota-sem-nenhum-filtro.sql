SELECT F2D.F2D_FILIAL,
       F2D.F2D_TABELA,
       F2D.F2D_ID,
       F2D.F2D_IDREL,
       '[' || F2D.F2D_TRIB || ']'                                    AS F2D_TRIB,
       F2D.F2D_BASE,
       F2D.F2D_ALIQ,
       F2D.F2D_VALOR,
       '[' || F2D.F2D_DTEXCL || ']'                                  AS F2D_DTEXCL,
       F2D.D_E_L_E_T_                                                AS DELETADO
  FROM F2D100 F2D
 WHERE F2D.F2D_IDREL IN ( SELECT S.FT_IDTRIB
                            FROM SFT100 S
                           WHERE S.FT_NFISCAL = '000038889'
                             AND S.FT_SERIE   = '101'
                             AND TRIM(S.FT_IDTRIB) IS NOT NULL )
 ORDER BY F2D.F2D_IDREL, F2D.F2D_ID
;
