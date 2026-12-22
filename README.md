# FutbolWebApp

Sprints 1 a 6 de DataFlex en las prácticas de Data Control (DAW, CESUR).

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
- `feature/dd-clases`, `feature/nacionalidades`, `feature/despedir-entrenador`, `feature/nombres-no-modificables`,
  `feature/null-dataflex`, `feature/equipos-liga`: Sprint 4 (Data Dictionaries, DD1).
- `feature/jugador-posicion`, `feature/arrastrar-posiciones`: Sprint 5.
- `feature/filtros-jugadores`, `feature/filtros-entrenador`, `feature/subir-ficheros`: Sprint 6.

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

## Sprint 4: Data Dictionaries (DD1)

El enunciado se llama "Sprint 4 - DD1" (en la diapositiva pone Sprint 3).

Antes de compilar hay que ejecutar `sql/sprint4_dd1.sql` en MySQL con el usuario root.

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
- `sql/sprint4_dd1.sql` pasa los jugadores y entrenadores a guardar el código en vez del texto.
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
- `sql/sprint4_dd1.sql` deja el contador cuadrado con los equipos reales.
- Probado: mover el Atlético a la Premier deja LaLiga en 2 y la Premier en 4; con el máximo de LaLiga a 2,
  devolverlo a LaLiga muestra "Liga completa" y no guarda nada.

## Sprint 5: JugadorPosicion

Posiciones de cada jugador a través de la tabla intermedia `jugadorposicion` (JugadorID, PosicionID,
unique la combinación de las dos).

### ZoomJugador

- Lista **Posiciones del jugador** debajo de los botones. Jugador y posición no tienen relación directa
  (solo a través de la tabla intermedia), así que la lista se alimenta con un DD de `jugadorposicion`
  (padres: jugador y posición) con `Constrain_File` a jugador, y muestra `posicion.Nombre` del padre.
- Botón **Editar posiciones**: navega a `SelectJugadorPosicion` (FromParent: de jugador a su hijo
  `jugadorposicion`, que llega restringido al jugador). Sale en modo edición y con un jugador guardado.

### SelectJugadorPosicion

- Izquierda, **Todas las posiciones**: lista con un DD de posición aparte (`oPosicionesTotales_DD`), sin
  unir a la estructura. Si fuera el padre de `jugadorposicion`, al pulsar en la lista de la derecha el
  Relate cambiaría la posición cargada y la selección de la izquierda. Como nadie la rellena, se carga en
  `OnNavigateForward` con `RefreshListFromDD`.
- Derecha, **Posiciones del jugador**: lista del DD principal (`jugadorposicion`), ya restringida por la
  navegación FromParent.
- La fila elegida en cada lista se lee con `psCurrentRowId` y se carga en su DD con `FindByRowId`.
- **Añadir al jugador**:
  1. Búsqueda en `jugadorposicion` por el índice 2 (JugadorID, PosicionID): `Clear`, `Move` de los dos IDs
     al file buffer y `Request_Find ... EQ`. El resultado se guarda enseguida desde la global `Found`.
  2. Si existe, aviso "El jugador ya tiene esa posición" y no se guarda (evita el error del unique en MySQL).
  3. Si no, se busca la posición por su ID en el DD padre (`oposicion_DD`) y se hace `Request_Save` del DD
     de `jugadorposicion`, que está vacío (new record): el Attach pone en sus foreign keys los IDs de
     jugador y posición.
- **Quitar al jugador**: `Request_Delete` del DD de `jugadorposicion` con la fila elegida a la derecha.
- Después de añadir o quitar se refresca la lista de la derecha.
- **Arrastrar y soltar** (`cWebDragDropHelper`): las dos listas son origen (`C_WebDragListRow`) y destino
  (`C_WebDropOnControl`). En `OnDrop`, de izquierda a derecha se añade la posición y de derecha a izquierda se
  quita; soltar en la misma lista avisa de que no se ha hecho ningún cambio. La fila arrastrada no tiene por
  qué ser la seleccionada, así que su RowId sale de `DragData` (`tWebListDragData.data.sRowId`). `DragData`
  devuelve un Variant: se recoge en una variable Variant y después se pasa a la estructura (recogerlo
  directamente en una variable llamada igual que la función daba el error 4381).
- Botones y arrastre usan los mismos procedimientos de la vista, `AnadirPosicion` y `QuitarPosicion`.
- Probado con Courtois: añadir Portero, aviso al repetir Portero, añadir y quitar Pepito; al volver a la
  ficha la lista muestra Portero.

## Sprint 6: filtros y subida de ficheros

### Filtros del listado de jugadores

- Tres desplegables encima de la lista: **Nacionalidad**, **Equipo** y **Liga**, con la opción vacía
  ("Todas"/"Todos") para no filtrar. Botones **Filtrar** y **Quitar filtros**.
- Los desplegables no tienen `Entry_Item`, se rellenan a mano en `OnFill`: se recorre la tabla con
  `Find GE` / `Find GT` sobre el file buffer y cada fila se añade con `AddComboItem` (valor = código o ID,
  texto = descripción o nombre). Las nacionalidades salen de `CodeMast` (tipo `NACION`), así que una
  nacionalidad nueva aparece sola.
- Cada filtro está en el DD de su tabla, dentro de `OnConstrain` del objeto de la vista (no en la clase):
  `jugador.Nacionalidad`, `equipo.ID` y `liga.ID` se comparan con el valor elegido (`WebGet psValue`).
  `ojugador_DD` y `oequipo_DD` tienen `pbInheritConstraints` a True para heredar los filtros de sus padres.
- **Filtrar** hace `Rebuild_Constraints` de los tres DDs (quita el conjunto de restricciones y lo vuelve a
  construir con `OnConstrain`) y `RefreshListFromDD` de la lista. Los filtros se suman (AND).
- **Quitar filtros** deja los tres desplegables vacíos y hace lo mismo que Filtrar.
- Probado: Francés da 7 jugadores, Francés + Real Madrid da 3 (Mendy, Camavinga, Mbappé), Francés +
  Premier League da 2 (Konaté y Saliba) y Quitar filtros vuelve a la lista completa.

### Filtros del listado de entrenadores

- Igual que en jugadores: mismos tres desplegables, mismo `OnConstrain` en `oliga_DD`, `oequipo_DD` y
  `oentrenador_DD` (este con `entrenador.Nacionalidad`) y el mismo procedimiento `AplicarFiltros`.
- Probado: Español da 3 (Guardiola, Arteta, Arbeloa), Español + Premier League da 2 (Guardiola y Arteta)
  y Quitar filtros vuelve a la lista completa (incluido Arbeloa, que no tiene equipo).

### Vista Subir PDF (`oSubirFiles`)

- Tarjeta **Subir PDF** en el Dashboard. Los ficheros se guardan en dos carpetas del proyecto:
  `blanco` y `negro` (en git solo va la carpeta con un `.gitkeep`; los PDF subidos se ignoran).
- **Botón Subir PDF** (`cWebFileUploadButton`): guarda siempre en `blanco`.
- **Dos grupos para arrastrar** ficheros (`cWebDragDropFileHelper` con `RegisterDropTarget ... C_WebDropOnControl`):
  según `hoDropTarget` en `OnFileDrop` se guarda en `blanco` o en `negro`.
- `OnFileUpload` / `OnFileDrop` devuelven la ruta completa donde guardar el fichero, o `""` para cancelar.
  La comprobación está en una función de la vista (`DestinoPdf`) que usan las dos:
  - la extensión tiene que ser `.PDF` (`Uppercase(Right(sFileName, 4))`); el MIME no se usa porque no es fiable;
  - el tamaño no puede pasar de 1 MB (1048576 bytes).
- La ruta de cada carpeta sale de `psHome` del workspace (función `CarpetaSubida`), y las dos se registran
  con `RegisterUploadFolder of ghoWebResourceManager` en `End_Construct_Object` de la vista; sin
  registrarlas el servidor no deja guardar ahí.
- `OnFileFinished` muestra "Subida correcta" con la ruta del fichero.
- Probado: un PDF con el botón queda en `blanco`, uno arrastrado al grupo negro queda en `negro`,
  `notas.txt` se rechaza por no ser PDF y `grande.PDF` (1,2 MB) por tamaño.
