-- CASO 1
SELECT
    id_profesional AS ID,
    nombre_completo AS PROFESIONAL,
    SUM(nro_asesorias_banca) AS "NRO ASESORIA BANCA",
    SUM(monto_banca) AS "MONTO_TOTAL_BANCA",
    SUM(nro_asesorias_retail) AS "NRO ASESORIAS RETAIL",
    SUM(monto_retail) AS "MONTO_TOTAL_RETAIL",
    SUM(nro_asesorias_banca + nro_asesorias_retail) AS "TOTAL ASESORIAS",
    SUM(monto_banca + monto_retail) AS "TOTAL_HONORARIOS"
FROM (
    --SUBCONSULTA A
    SELECT
        p.id_profesional,
        INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS nombre_completo,
        COUNT(*) AS nro_asesorias_banca,
        SUM(a.honorario) AS monto_banca,
        0 AS nro_asesorias_retail,
        0 AS monto_retail
    FROM asesoria a
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
    JOIN profesional p ON a.id_profesional = p.id_profesional
    WHERE e.cod_sector = 3
    GROUP BY
        p.id_profesional,
        p.appaterno,
        p.apmaterno,
        p.nombre
        
UNION ALL
    -- SUBCONSULTA B
    SELECT
        p.id_profesional,
        INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS nombre_completo,
        0 AS nro_asesorias_banca,
        0 AS monto_banca,
        COUNT(*) AS nro_asesorias_retail,
        SUM(a.honorario) AS monto_retail
    FROM asesoria a
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
    JOIN profesional p ON a.id_profesional = p.id_profesional
    WHERE e.cod_sector = 4
    GROUP BY
        p.id_profesional,
        p.appaterno,
        p.apmaterno,
        p.nombre
) x
GROUP BY
       id_profesional,
       nombre_completo
HAVING
    SUM(nro_asesorias_banca)  > 0
AND SUM(nro_asesorias_retail) > 0
ORDER BY
       id_profesional;
       
-- CASO 2
--Elimino tabla
DROP TABLE REPORTE_MES PURGE;

-- Crear tabla
CREATE TABLE REPORTE_MES (
    id_prof           NUMBER(10),
    nombre_completo   VARCHAR2(80),
    nombre_profesion  VARCHAR2(50),
    nom_comuna        VARCHAR2(30),
    nro_asesorias     NUMBER,
    monto_total_honorarios NUMBER,
    promedio_honorario     NUMBER,
    honorario_minimo       NUMBER,
    honorario_maximo       NUMBER
);

INSERT INTO REPORTE_MES (
    id_prof,
    nombre_completo,
    nombre_profesion,
    nom_comuna,
    nro_asesorias,
    monto_total_honorarios,
    promedio_honorario,
    honorario_minimo,
    honorario_maximo
)
SELECT
    p.id_profesional AS id_prof,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS nombre_completo,
    pr.nombre_profesion AS nombre_profesion,
    c.nom_comuna AS nom_comuna,
    COUNT(*) AS nro_asesorias,
    ROUND(SUM(a.honorario)) AS monto_total_honorarios,
    ROUND(AVG(a.honorario)) AS promedio_honorario,
    ROUND(MIN(a.honorario)) AS honorario_minimo,
    ROUND(MAX(a.honorario)) AS honorario_maximo
FROM
    asesoria   a
    JOIN profesional p ON a.id_profesional = p.id_profesional
    JOIN profesion   pr ON p.cod_profesion = pr.cod_profesion
    JOIN comuna      c  ON p.cod_comuna    = c.cod_comuna
WHERE
    
    a.fin_asesoria IS NOT NULL
    AND EXTRACT(MONTH FROM a.fin_asesoria) = 4
    AND EXTRACT(YEAR  FROM a.fin_asesoria) =
    EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre,
    pr.nombre_profesion,
    c.nom_comuna
ORDER BY
    p.id_profesional;
    

--CASO 3
-- REPORTE ANTES
SELECT
    SUM(a.honorario) AS "HONORARIO",
    p.id_profesional AS "ID_PROFESIONAL",
    p.numrun_prof AS "NUMRUN_PROF",
    p.sueldo AS "SUELDO"
FROM
    asesoria a
    JOIN profesional p ON a.id_profesional = p.id_profesional
WHERE
    a.fin_asesoria IS NOT NULL
    AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
    AND EXTRACT(YEAR  FROM a.fin_asesoria) =
        EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
GROUP BY
    p.id_profesional,
    p.numrun_prof,
    p.sueldo
ORDER BY
    p.id_profesional;
    
-- Actualización de sueldos
-- 10% a los que tienen menos de 1 millon
UPDATE profesional p
SET sueldo = ROUND(p.sueldo *1.10)
WHERE p.id_profesional IN (
    SELECT
        a.id_profesional
    FROM asesoria a
    WHERE a.fin_asesoria IS NOT NULL
        AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
        AND EXTRACT(YEAR FROM a.fin_asesoria) =
        EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
    GROUP BY a.id_profesional
    HAVING SUM(a.honorario) < 1000000
);

-- 15% a los que tienen 1 millon o mas
UPDATE profesional p
SET sueldo = ROUND(p.sueldo * 1.15)
WHERE p.id_profesional IN (
    SELECT
        a.id_profesional
    FROM asesoria a
    WHERE a.fin_asesoria IS NOT NULL
      AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
      AND EXTRACT(YEAR  FROM a.fin_asesoria) =
          EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
    GROUP BY a.id_profesional
    HAVING SUM(a.honorario) >= 1000000
);

--REPORTE DESPUES
SELECT
    SUM(a.honorario) AS "HONORARIO",
    p.id_profesional AS "ID_PROFESIONAL",
    p.numrun_prof AS "NUMRUN_PROF",
    p.sueldo AS "SUELDO"
FROM
    asesoria a
    JOIN profesional p ON a.id_profesional = p.id_profesional
WHERE
    a.fin_asesoria IS NOT NULL
    AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
    AND EXTRACT(YEAR  FROM a.fin_asesoria) =
        EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
GROUP BY
    p.id_profesional,
    p.numrun_prof,
    p.sueldo
ORDER BY
    p.id_profesional;