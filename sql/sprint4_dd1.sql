-- Sprint 4 (Data Dictionaries, DD1) - cambios en la base de datos futbol
-- Ejecutar en MySQL Workbench con el usuario root.
USE futbol;

-- 1) Tabla de validación de nacionalidades (CodeType + CodeMast)
--    Type = NACION; Code = código del país; Description = nacionalidad tal como se ve en la app.
DELETE FROM CodeMast WHERE Type = 'NACION';
DELETE FROM CodeType WHERE Type = 'NACION';

INSERT INTO CodeType (Type, Description, Comment)
VALUES ('NACION', 'Nacionalidad', 'Nacionalidades de jugadores y entrenadores (Sprint 4)');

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
--    Se resuelve en DataFlex (Attach_Main_File + DF_FIELD_IS_NULL en centrenadorDataDictionary).
--    Una primera version lo hacia con triggers en MySQL; se quitan por si estaban creados.
DROP TRIGGER IF EXISTS trg_entrenador_bi_equipo_null;
DROP TRIGGER IF EXISTS trg_entrenador_bu_equipo_null;

-- 4) Contador de equipos de cada liga: se deja cuadrado con los equipos reales.
--    A partir de aqui lo mantiene la clase cequipoDataDictionary (Backout/Update).
SET SQL_SAFE_UPDATES = 0;
UPDATE liga l SET l.Equipos = (SELECT COUNT(*) FROM equipo e WHERE e.LigaID = l.ID);
SET SQL_SAFE_UPDATES = 1;
SELECT ID, Nombre, Equipos, EquiposMax FROM liga;
