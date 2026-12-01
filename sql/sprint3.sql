-- Sprint 3 (Data Dictionaries) - cambios en la base de datos futbol
-- Ejecutar en MySQL Workbench con el usuario root.
USE futbol;

-- 1) Tabla de validación de nacionalidades (CodeType + CodeMast)
--    Type = NACION; Code = código del país; Description = nacionalidad tal como se ve en la app.
DELETE FROM CodeMast WHERE Type = 'NACION';
DELETE FROM CodeType WHERE Type = 'NACION';

INSERT INTO CodeType (Type, Description, Comment)
VALUES ('NACION', 'Nacionalidad', 'Nacionalidades de jugadores y entrenadores (Sprint 3)');

INSERT INTO CodeMast (Type, Code, Description) VALUES
 ('NACION','DE','Alemán'),
 ('NACION','AR','Argentino'),
 ('NACION','BE','Belga'),
 ('NACION','BR','Brasileño'),
 ('NACION','CO','Colombiano'),
 ('NACION','EG','Egipcio'),
 ('NACION','SCO','Escocés'),
 ('NACION','SI','Esloveno'),
 ('NACION','ES','Español'),
 ('NACION','FR','Francés'),
 ('NACION','HU','Húngaro'),
 ('NACION','ENG','Inglés'),
 ('NACION','IT','Italiano'),
 ('NACION','MZ','Mozambiqueño'),
 ('NACION','NL','Neerlandés'),
 ('NACION','NO','Noruego'),
 ('NACION','PL','Polaco'),
 ('NACION','PT','Portugués'),
 ('NACION','UY','Uruguayo');

-- 2) Los jugadores y entrenadores pasan a guardar el código en vez del texto
SET SQL_SAFE_UPDATES = 0;
UPDATE jugador j JOIN CodeMast c ON c.Type = 'NACION' AND c.Description = j.Nacionalidad
   SET j.Nacionalidad = c.Code;
UPDATE entrenador e JOIN CodeMast c ON c.Type = 'NACION' AND c.Description = e.Nacionalidad
   SET e.Nacionalidad = c.Code;
SET SQL_SAFE_UPDATES = 1;

-- Comprobación: no debería salir ninguna fila
SELECT 'jugador' AS tabla, ID, Nacionalidad FROM jugador
 WHERE Nacionalidad IS NOT NULL AND Nacionalidad NOT IN (SELECT Code FROM CodeMast WHERE Type = 'NACION')
UNION ALL
SELECT 'entrenador', ID, Nacionalidad FROM entrenador
 WHERE Nacionalidad IS NOT NULL AND Nacionalidad NOT IN (SELECT Code FROM CodeMast WHERE Type = 'NACION');

-- 3) NULL en el equipo del entrenador
--    DataFlex no maneja NULL: un entrenador sin equipo lo guarda con EquipoID = 0,
--    y como no existe el equipo 0 la foreign key daría error. Estos triggers
--    convierten el 0 en NULL justo antes de escribir la fila (antes de comprobar la foreign key).
DROP TRIGGER IF EXISTS trg_entrenador_bi_equipo_null;
DROP TRIGGER IF EXISTS trg_entrenador_bu_equipo_null;
DELIMITER $$
CREATE TRIGGER trg_entrenador_bi_equipo_null BEFORE INSERT ON entrenador
FOR EACH ROW
BEGIN
  IF NEW.EquipoID = 0 THEN SET NEW.EquipoID = NULL; END IF;
END$$
CREATE TRIGGER trg_entrenador_bu_equipo_null BEFORE UPDATE ON entrenador
FOR EACH ROW
BEGIN
  IF NEW.EquipoID = 0 THEN SET NEW.EquipoID = NULL; END IF;
END$$
DELIMITER ;
