# FutbolWebApp

Sprints 1, 2 y 3 de DataFlex en las prácticas de Data Control (DAW, CESUR).

Aplicación web (DataFlex 25, Web Mobile Project) sobre la base de datos MySQL `futbol`:
vistas Select y Zoom de entrenador, jugador, posición, equipo y liga, y sus tarjetas en el Dashboard.

## Puesta en marcha

1. Crear la base de datos con el script `futbol.sql` en MySQL 8.
2. Crear el usuario de servicio `futbol_app` con permisos SELECT, INSERT, UPDATE y DELETE sobre `futbol`.
3. Crear un DSN de sistema ODBC de 64 bits llamado `futbol` (MySQL ODBC Unicode Driver).
4. Copiar `Data/DFConnId.ini.ejemplo` a `Data/DFConnId.ini` y guardar la contraseña desde
   DataFlex Studio (Database > SQL Connection Manager).
5. Abrir `FutbolWebApp.sws` en DataFlex Studio 25 y ejecutar (F5).

## Ramas (gitflow)

- `main`: versión entregada.
- `develop`: rama de trabajo donde se integran las features.
- `feature/<tabla>`: vistas Select y Zoom de cada tabla; `feature/dashboard`: tarjetas del Dashboard.
- `feature/navegacion-*`: navegaciones del Sprint 2.
- `feature/dd-clases`, `feature/nacionalidades`, `feature/despedir-entrenador`: Sprint 3.

## Sprint 2: Navegación

Las vistas siguen la filosofía drill down (Dashboard > Select > Zoom). Cada navegación se clasifica
según la relación entre las tablas que alimentan la vista de origen y la de destino.

| Tipo | Dónde | Cómo |
|---|---|---|
| Undefined (ntNavigateForwardCustom) | Tarjetas del Dashboard hacia cada Select | `WebRegisterPath ntNavigateForwardCustom oSelect<X>` en cada tarjeta. No hay intercambio de información. |
| Undefined (ntNavigateForward) | Zoom jugador > Select posición | Botón "Ver posiciones". jugador y posicion solo se relacionan a través de `jugadorposicion`, sus DDs no tienen relación directa, así que no se aplica ninguna restricción. |
| FromMain | Select > Zoom de la misma tabla | Al pulsar la fila (`OnRowClick` de `oList`, cuando se viene del Dashboard) o el botón de detalle (`oDetailButton`). |
| FromChild | Zoom equipo > Select liga; Zoom jugador y Zoom entrenador > Select equipo | Formulario del padre con `pbPromptButton`. Al elegir una fila, el Select hace `NavigateClose` y el Zoom recibe el padre nuevo. |
| FromParent | Zoom liga > equipos de la liga | 1) Botón "Ver equipos de esta liga" que navega a Select equipo, restringido a esa liga. 2) Lista "Equipos de esta liga" dentro del propio Zoom, con un DD hijo (`oequipo_DD`) con `Constrain_File` a liga. |

### Participantes y eventos

- **InvokingView**: vista desde la que salgo. **InvokedView**: vista a la que llego.
- **InvokingObject**: objeto que lanza la navegación. **InvokedObject**: objeto de la vista destino que permite volver (`NavigateClose`).
- `OnGetNavigateForwardData` se declara en el InvokingObject, `OnNavigateForward` en la InvokedView,
  `OnGetNavigateBackData` en el InvokedObject y `OnNavigateBack` en el InvokingObject.

### FromMain: ¿qué pasa con el InvokingObject?

En Select > Zoom la vista de origen y la de destino son las mismas en los dos caminos, pero el
InvokingObject cambia:

- Si pulso la fila, el InvokingObject es la lista `oList` (lanza la navegación desde `OnRowClick`).
- Si pulso el botón de detalle, el InvokingObject es `oDetailButton` (desde su `OnClick`).
- Si pulso "Nuevo", es `oNewButton`.

Por eso `OnGetNavigateForwardData` está declarado en cada uno de esos objetos: en la lista y en el
botón de detalle marca `bReadOnly` (el Zoom se abre en modo consulta) y en "Nuevo" marca `bNewRecord`.
Si solo estuviera declarado en la vista no se ejecutaría. A la vuelta, la InvokedView del Zoom es
también el InvokedObject (`OnViewSaved` hace `NavigateClose Self`), y `OnNavigateBack` llegaría al
objeto que inició la navegación (la lista o el botón), no a la vista.

### Nota sobre ZoomLiga

`ZoomLiga.wo` no incluye `SelectEquipo.wo` con `Use` porque se formaría un ciclo
(SelectEquipo > ZoomEquipo > SelectLiga > ZoomLiga). Se declara el objeto con `Register_Object`
y el botón registra el camino con `WebRegisterPath ntNavigateForward oSelectEquipo` y navega con
`Send NavigatePath`. En DataFlex 25 la navegación tiene que estar registrada: con un
`NavigateForward` sin registrar salta el error 4402 "Unregistered forward navigation path".

## Sprint 3: Data Dictionaries

Antes de compilar hay que ejecutar `sql/sprint3.sql` en MySQL con el usuario root.

### Clases DD

- Todas las clases marcan el ID como campo clave (`Key_Field_State`), que además protege su valor.
- Los campos NOT NULL de texto son obligatorios (`DD_REQUIRED`): nombre y apellido de jugador y entrenador,
  nombre de equipo y posición, y nombre y país de liga. Así DataFlex avisa antes de que MySQL dé error.
  Los numéricos NOT NULL (`Equipos`, `EquiposMax`) no lo llevan: DataFlex nunca manda NULL en un número, manda 0.
- `Cascade_Delete_State` va en consonancia con las foreign keys de MySQL: liga, jugador y posición borran en
  cascada. Equipo no: en MySQL sus jugadores y entrenador quedarían a NULL (`ON DELETE SET NULL`), y como
  DataFlex no deja hijos a NULL, no se permite borrar un equipo con jugadores o entrenador.

### Nacionalidades

- Tabla de validación de códigos: tipo `NACION` en `CodeType` y un código por nacionalidad en `CodeMast`
  (ES = Español, FR = Francés...), con las 19 que había en los datos.
- `sql/sprint3.sql` pasa los jugadores y entrenadores a guardar el código en vez del texto.
- En las clases de jugador y entrenador, un `CodeValidationTable` asociado al campo `Nacionalidad`.
- En los Zoom el formulario es ahora un `cWebCombo`: se elige de la lista y se ve la descripción.
- Para añadir una nacionalidad basta con insertar una fila en `CodeMast`; no hay que recompilar.

### Nombres no modificables

- Probados los tres atributos de campo en la clase: `DD_NOENTER`, `DD_NOPUT` y `DD_DISPLAYONLY` impiden
  cambiar el nombre, pero también impiden escribirlo en un registro nuevo. Como el nombre es obligatorio
  (`DD_REQUIRED`), no se podría crear ningún jugador, equipo, liga... (probado con `DD_NOENTER`).
- Solución elegida: el nombre (y el apellido en jugador y entrenador) solo se escribe al crear el registro.
  En `SetActionButtons` de cada Zoom, `WebSet pbReadOnly` del formulario a `bHasRecord`: con un registro
  ya guardado queda en solo lectura, también al pulsar Editar.

### Despedir entrenador y el NULL

- `Set ParentNullAllowed equipo.File_Number to True` en la clase de entrenador permite guardarlo sin equipo.
- El botón **Despedir** de Zoom entrenador hace `Clear` del DD de equipo (que se propaga a liga) y guarda.
  Durante el Attach, el equipo vacío pone `EquipoID = 0` en el entrenador. Solo se muestra con un
  entrenador ya guardado.
- DataFlex no implementa NULL: sin equipo es 0, y MySQL rechazaría el 0 por la foreign key.
  En la clase `centrenadorDataDictionary`, `Attach_Main_File` (último paso antes de mandar la fila a MySQL)
  comprueba si `EquipoID` es 0 y, en ese caso, pone `DF_FIELD_IS_NULL` del campo a True: DataFlex sigue con
  su 0 y a MySQL llega NULL. La foreign key se mantiene en la base de datos.
- Otras opciones vistas en clase y descartadas: quitar la foreign key en MySQL (relación *soft*, la base de
  datos pierde robustez) o crear un equipo con ID 0 "Sin equipo" (es un equipo más y sale en todos los listados).
- Probado: al despedir a un entrenador queda con `EquipoID` a NULL en MySQL, y se le puede volver a asignar
  equipo con la lupa.

### Número de equipos de cada liga

En `cequipoDataDictionary`, con el file buffer porque ya se ha hecho el volcado desde el DD:

- `Backout` (registros originales): resta 1 a `liga.Equipos` de la liga en la que estaba el equipo.
- `Update` (registros nuevos): suma 1 a la liga en la que queda. Al editar sin cambiar de liga se resta y se
  suma en la misma; al borrar solo se lanza `Backout`; al crear, solo `Update`.
- `Validate_Save` (validación final): si `liga.Equipos` supera `liga.EquiposMax`, avisa con `UserError`
  ("Liga completa") y devuelve error: se cancela la transacción y el rollback deshace también la resta.
- `liga.Equipos` es `DD_DISPLAYONLY` en la clase de liga, porque lo calcula la aplicación.
- `sql/sprint3.sql` deja el contador cuadrado con los equipos reales.
- Probado: mover el Atlético a la Premier deja LaLiga en 2 y la Premier en 4; con el máximo de LaLiga a 2,
  devolverlo a LaLiga muestra "Liga completa" y no guarda nada.
