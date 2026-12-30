SELECT OWNER,
       TABLE_NAME,
       CASE
            WHEN TABLE_NAME LIKE 'SX6%' THEN 'SX6 - parametros'
            WHEN TABLE_NAME LIKE 'SX3%' THEN 'SX3 - campos'
            WHEN TABLE_NAME LIKE 'SX2%' THEN 'SX2 - modo de acesso'
            ELSE 'outra'
       END AS O_QUE_E
  FROM ALL_TABLES
 WHERE ( TABLE_NAME LIKE 'SX6%'
      OR TABLE_NAME LIKE 'SX3%'
      OR TABLE_NAME LIKE 'SX2%' )
 ORDER BY O_QUE_E, OWNER, TABLE_NAME
;
