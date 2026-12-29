# Instalador 2: analizar, barras, pantalla ancha y vuelta atrás — diseño

Fecha: 2026-12-29 · Estado: propuesta aprobada, diseño por revisar · Maqueta: https://claude.ai/artifact/BnnXU7gk3BCnMxmrzfTCaf · Amplía: `2026-12-24-instalador-design.md`

## Intención

Quien prueba Ensō con muchas barras las ve desaparecer o amontonarse, y si se arrepiente no recupera su interfaz. El instalador debe mirar lo que la persona ya usa, proponer algo que no le quite nada y poder deshacerlo todo. En 3440 × 1440 todo debe quedar centrado y ordenado.

## Objetivos

1. **Nada cambia hasta aceptar.** Con Ensō recién instalado, la interfaz de Blizzard sigue igual detrás del instalador.
2. **Analizar** barras y gestor de reutilizaciones, y proponer a partir de eso.
3. **Paso «Barras»**: cuántas (1 a 8), cuáles, y ordenadas por Ensō o donde estaban.
4. **Pantalla ancha**: zona de juego centrada y ajustable.
5. **«Dejar todo como estaba»**, también en los demás personajes.

## No objetivos

- Leer la configuración de otros addons de barras. Lo que cuenta es qué espacios tienen hechizos, y eso se ve igual.
- Cambiar qué hechizos sigue el gestor de reutilizaciones ni su orden.
- Mover hechizos o teclas al instalar (ver «Copia»).
- Recolocar paneles de quien ya usa Ensō sin que abra el instalador.

## Anti-objetivos

- Que una barra con hechizos deje de verse sin que la persona la haya quitado.
- Que el diseño propio del Modo Edición de la persona cambie, aunque sea un ajuste.
- *Taint* en barras de Blizzard, o tocar algo protegido en combate.
- Prometer en pantalla algo que el código no hace (pasaba con la tarjeta 3440 × 1440).

## Restricciones

Las del spec anterior: Lua 5.1, mismo código en Retail y Forever, `L["español"]` más inglés, sin códigos tácticos en textos, «Enso» en ASCII, valores secretos, nada de código de otros addons. Un addon no puede crear archivos: la copia vive en `EnsoDB` / `EnsoCharDB` (carpeta WTF), que sobreviven a borrar la carpeta del addon.

## Causas encontradas en el código

| Qué pasa | Dónde |
|---|---|
| La barra 3 y la 5 vienen apagadas aunque tengan hechizos | `FREE_OVERRIDES` (ActionBars), `MINIMAL_SETTINGS.bars` (Arrange) |
| La barra 4 nace vertical y pisa la 1: la plantilla se capturó con ella horizontal | falta `orient = "H"` en `MINIMAL_SETTINGS.bars.bar4` |
| La barra 7 cae sobre el medidor | `MINIMAL_STD.frames.bar7` / `meter` |
| La tarjeta de resolución solo cambia la escala | `state.res` no llega a `IN.onFinish` |
| A los 3 s se escribe «12 iconos» en el diseño **propio** | `AB:SyncEditModeIcons` |
| A los 5 s se distribuye y se activa el diseño «Enso …», con el instalador aún abierto | `ipBottomV1` en Arrange → `HUI:Arrange` → `SyncEditModeLayout` |
| A los 6 s se ofrece vaciar la barra 3 en la 2 | `ENSO_MIGRATE_BAR3` |

## Enfoques considerados

**Cuándo se analiza**
- **A · En espera (elegido).** En la primera entrada no se crea ningún módulo salvo el instalador. Las barras siguen siendo las de Blizzard, así que se miden de verdad, y «nada se aplica» es cierto. Coste: aceptar y saltar siempre recargan.
- B · Cargar todo y leer después. Menos cambios, pero las barras ya están desmontadas (no se sabe dónde estaban) y la interfaz cambia antes de aceptar.

**Cómo se vuelve atrás**
- **A · Copia más «Ensō dormido» (elegido).** Repone y se queda sin crear módulos; al entrar con otro personaje repone lo suyo. Sirve para todos y no depende de qué personajes apaga `DisableAddOn`.
- B · Desactivar el addon. Los demás personajes se quedarían con el diseño «Enso …» activo y sin nadie que lo cambie.

**Pantalla ancha**
- **A · Una zona de juego (elegido).** Arrange trabaja en un rectángulo centrado más estrecho que la pantalla; vale para cualquier proporción y para todas las distribuciones.
- B · Plantilla propia para 3440 × 1440. Mejor control, pero no cubre 32:9 y habría que mantener otra.

## Cómo funciona

### Ensō en espera

`HUI:Waiting()` es verdadero si `db.off`, o si no hay estilo elegido ni instalador terminado. En espera:
- solo se activa el módulo `Installer`; tampoco actúa nada de lo que hoy corre al entrar fuera de los módulos (migrar teclas, distribuir, recordar el Modo Edición, oferta de la barra 3, aviso de placas);
- `/enso` abre el instalador. Los demás comandos, salvo `install` y `volver`, avisan de que Ensō espera a que termines el instalador.

Botones del instalador en la primera entrada:
- **RECARGAR LA INTERFAZ**: aplica lo elegido.
- **Saltar: usar lo recomendado**: igual, con los valores de partida, todas las barras en uso y sin tocar los ajustes del juego.
- Al pulsar Esc se pregunta: SEGUIR · USAR LO RECOMENDADO · **AHORA NO** (cierra, todo sigue como estaba, y vuelve a salir en la próxima entrada).

Quien ya usa Ensō no está nunca en espera, y saltar sigue sin tocarle nada.

### Copia de la interfaz anterior

Se hace sola, una vez por cuenta y una por personaje, **antes** de crear módulos. No se sobrescribe.

| Parte | Guarda | Vive en |
|---|---|---|
| Modo Edición | cuál estaba activo (predefinido o nombre) y una copia del diseño, más su texto para importar | personaje; el contenido, en la cuenta |
| Barras | cuáles estaban encendidas | personaje |
| Ajustes del juego | los que Ensō puede cambiar: escala, reutilizaciones, texto de combate, colores de placas y chat, tutoriales | cuenta o personaje, según dónde los guarde el juego |
| Chat | pestañas que había | personaje |

**Hechizos y teclas no se guardan** (cambio sobre la maqueta): el instalador deja de ofrecer moverlos, así que Ensō no los toca, y reponer una copia vieja borraría lo aprendido después.

Un diseño «Enso …» nunca se guarda como «el de antes». **El diseño propio no se modifica nunca**: los 12 iconos solo se escriben en los diseños «Enso …». Si la persona tiene desactivada esa sincronización, se le explica cómo ponerlos.

**Quien ya usaba Ensō** recibe una copia parcial marcada como tal: su diseño anterior si se conoce (`char.emPrev`) y, para los ajustes sin dato, los de fábrica del juego. La página lo dice.

### Dejar todo como estaba

En Configuración, botón **COPIA DE SEGURIDAD** (sustituye a RESTAURAR DISEÑO ANTERIOR; esa acción pasa a ser un enlace dentro de la página cuando exista). También `/enso volver`. La página muestra la fecha, qué se guarda, los personajes y el texto para el Modo Edición con COPIAR TEXTO (se selecciona para Ctrl+C: un addon no puede escribir en el portapapeles).

Al confirmar, fuera de combate: ajustes del juego → barras encendidas → chat (se cierra la pestaña de botín que creó Ensō y vuelven sus mensajes a General) → Modo Edición → `db.off = true` → recarga. Si el diseño anterior ya no existe se vuelve a crear desde la copia; si no hay hueco, se avisa y se ofrece el texto.

Dormido, cada personaje pendiente repone lo suyo en su primera entrada y lo anuncia. La página marca cada uno como «listo», «falta entrar» o «nunca entró con Enso». La configuración de Ensō se conserva y `/enso` ofrece despertarlo.

### Análisis de barras

Por cada barra del 1 al 8: encendida, hechizos (de 12), último espacio usado, filas, orientación, iconos y, si se ve, rectángulo en pantalla. Espacios: 1 → 1–12, 2 → 61–72, 3 → 49–60, 4 → 25–36, 5 → 37–48, 6 → 145–156, 7 → 157–168, 8 → 169–180. **En uso** = encendida con hechizos. La 1 siempre.

Una barra con hechizos pero apagada en Blizzard aparece sin marcar, con la nota «apagada, con N hechizos»: hoy no la ve, así que no se le añade sin pedirlo.

Otro addon de barras activo (Bartender4, Dominos, ElvUI, EllesmereUI): las barras de Blizzard no se ven, así que cuenta como en uso toda barra con hechizos y «Donde las tenía» no se ofrece.

Reutilizaciones: encendido y, de Esenciales, Utilidad y Beneficios, iconos por fila. Se copian los iconos por fila; tamaño y sitio son de Ensō.

### Paso «Barras»

El instalador pasa a 7 pasos: Bienvenida, Estilo, Pantalla, **Barras**, Rol, Ajustes, Listo. La casilla «Barras de Blizzard: activar y 12 iconos» desaparece de Ajustes: ahora va con este paso.

- **¿Cuántas barras quieres?** − N +. Quita la última marcada y añade la primera sin marcar; la 1 no se quita.
- Lista de las 8, con lo que tenía cada una.
- Quitar una con hechizos avisa: «Dejarán de verse: barra 6 (4 hechizos). Los hechizos no se borran.»
- **Ordenadas por Ensō** (de serie) / **Donde las tenía**, con vista previa.
- Resumen del gestor de reutilizaciones (solo si el juego lo tiene).

Cómo queda cada barra en Ensō:

| Estado | Resultado |
|---|---|
| marcada | se ve siempre |
| sin marcar y vacía | preparada: aparece sola si un personaje la usa |
| sin marcar y con hechizos | oculta, porque la persona lo decidió |

Las barras marcadas que Blizzard tenga apagadas se encienden con `SetActionBarToggles` **justo antes de recargar** (la recarga limpia cualquier contaminación). Si el juego no lo permite, se dan los pasos a mano, como hoy. Pendiente de comprobar en el juego.

### Dónde van

**Ordenadas por Ensō**, botones de 35 con hueco 1:
- 1, 2, 3 y 8: filas de 12, apiladas al centro desde abajo.
- 4 (izquierda) y 5 (derecha): bloques de 6 × 2 junto a la pila. 6 y 7: igual, encima de 4 y 5.

(En la maqueta 6 y 7 iban al borde derecho; ahí está la lista de misiones, que chocaría con ellas.)

**Donde las tenía**: mismo centro en pantalla, filas, orientación y tamaño físico de botón (entre 20 y 60 unidades), sin salirse de la zona ni bajar de la barra de datos.

**Nada se pisa**, en los dos casos las barras mandan y se aparta lo de Ensō:
1. Los paneles de la franja baja (profesiones, monturas, consumibles, munición, campamento, posturas…) salen hacia fuera, cada uno por su lado.
2. El bloque de combate (marcos, círculo, reutilizaciones, lanzamientos, mascota) sube **entero** lo justo, para no deshacer la composición.
3. En Sanador, el grupo se coloca después de las barras.

**Otro personaje** que usa una barra no prevista: aparece, se vuelve a comprobar que nada se pise y se avisa en el chat. Ctrl+Z lo deshace.

### Pantalla ancha

`db.zone` = parte del ancho que usa Ensō (nil = toda). Si la pantalla es más ancha que 2:1, el paso Pantalla muestra **Todo al centro** (de serie; 16:9 del alto, 74 % en 3440), **Intermedio** (mitad de camino) y **A los bordes** (100 %), más un control fino que baja hasta el 60 % (50 % en 32:9, que es su ancho 16:9).

Todas las distribuciones, las plantillas por rol, el Modo Edición, el chat y el contenido de la barra de datos usan la zona; el fondo de la barra de datos sigue a todo el ancho. Se añade la tarjeta **5120 × 1440 · Superpanorámica 32:9**. Después se cambia en Configuración › General. Con pantalla normal, `db.zone` es nil y todo queda exactamente igual que ahora.

## Riesgos que solo se ven en el juego

1. `SetActionBarToggles` justo antes de recargar: que se guarde y no deje avisos de «acción bloqueada».
2. Las barras de Blizzard se miden bien en la primera entrada en Retail y en Forever.
3. El Modo Edición repone el diseño tras recargar.
4. El texto exportado se importa bien.

## Orden

1. Espera, copia y vuelta atrás. 2. Análisis, paso Barras y colocación. 3. Pantalla ancha. 4. Pruebas y textos de la versión.

Cada etapa acaba con una prueba del autor en el juego.
