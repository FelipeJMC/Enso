# Mejoras en la subasta (Forever) — diseño

Fecha: 2026-12-25 · Estado: aprobado por el autor (maqueta); revisado (preguntas del revisor resueltas por quien escribe) · Maqueta aprobada: https://claude.ai/artifact/Frk28JXNmRQVqBu2rRqwcQ

## Intención

Mientras sube de nivel en WoW Forever, el autor quiere abrir la casa de subastas y ver de un vistazo qué piezas le mejoran, cuánto cuestan de verdad y cuáles puede pagar **sin quedar en la ruina** (le tiene que quedar para el entrenador y para la montura). Hay addons que hacen partes de esto (One For All, Polestar), pero ninguno cruza la mejora con el oro disponible y todos dependen de otros addons o de bases de datos ajenas. Ensō debe hacerlo **solo**, sin depender de ningún otro addon.

## Objetivos

1. **Pestaña «Ensō · Mejoras»** dentro de la casa de subastas de Blizzard (Forever), con la lista de piezas que mejoran al personaje, su precio, su costo neto y un veredicto.
2. **Escaneo propio** de la subasta (sin Auctionator ni TSM), guardado por reino y facción.
3. **Puntaje propio**: pesos de estadísticas de Ensō por clase y árbol de talentos, ajustables por el jugador.
4. **Presupuesto**: oro − reserva (entrenamiento de los próximos niveles + ahorro para la montura) = disponible. Nada que deje al jugador por debajo de la reserva sale como COMPRAR.
5. **Mejor combinación**: la mejor compra posible (una pieza por ranura) que cabe en lo disponible.
6. **Línea en el tooltip** de las piezas que mejoran, y **columna «Ensō»** en la búsqueda normal de Blizzard.
7. **Página de configuración «MEJORAS»** con los pesos, la reserva y los interruptores.

## No objetivos

- **Nada de misiones**: ni comparar con recompensas de misión, ni bases de datos de misiones, ni scraping de webs (decisión del autor: no vale el esfuerzo).
- No compra solo: Ensō busca el objeto en la subasta y el jugador confirma en la ventana de Blizzard.
- No funciona en Retail (ahí los objetos escalan y la subasta no sirve para subir de nivel): el módulo no se activa, la página no aparece.
- Ni listas BiS, ni planificador de equipo, ni alts, ni listas de deseos.
- No se leen APIs de otros addons (Pawn, Forever Leveling BiS, Auctionator) aunque estén instalados.

## Anti-objetivos (fracaso aunque "funcione")

- Recomendar como COMPRAR algo que el personaje no puede usar (tipo de armadura, arma, clase o nivel).
- Recomendar como COMPRAR algo que deja el oro por debajo de la reserva.
- Que el escaneo trabe el juego (hay que leerlo por partes) o que gaste el escaneo de Blizzard sin que el jugador lo pida.
- Taint o errores en la casa de subastas de Blizzard (la compra de Blizzard debe seguir funcionando igual con Ensō encendido).
- Copiar código de One For All, Polestar (ambos GPL-3; Ensō es MIT) o de cualquier otro addon. Las ideas genéricas sí; el código y los datos no.
- Brillos o pulsos (gusto del autor: nada de glow).

## Restricciones

- Lua 5.1. Mismo código para Retail y Forever (`HUI.IS_FOREVER`); este módulo solo actúa en Forever. Forever 1.60.1 (interfaz 16001) usa la casa de subastas moderna (`AuctionHouseFrame`, `C_AuctionHouse`, evento `AUCTION_HOUSE_SHOW`) y tiene `C_AuctionHouse.ReplicateItems` (escaneo completo, una vez cada 15 min para todos los addons juntos).
- Tras cada cambio: `sh sync_forever.sh`. Archivos nuevos en el TOC: reiniciar el juego entero (no basta `/reload`).
- Cada texto nuevo: clave en español en `L["…"]` y su inglés en `Locale.lua`. `python3 -I tests/missing_locale.py .` debe dar 0 faltantes.
- Sin códigos tácticos (HUB-1, UF-1…) en textos visibles. "Enso" en ASCII en el código.
- Pruebas fuera del juego: `lua5.1 tests/run.lua` (hoy 241 pasan) y `luac5.1 -p` en todos los `.lua` nuevos o tocados.
- Dinero con los símbolos de Blizzard (`GOLD_AMOUNT_SYMBOL`, `SILVER_AMOUNT_SYMBOL`, `COPPER_AMOUNT_SYMBOL`): «84o 12p» en español, «84g 12s» en inglés.
- Sigue el estilo activo (ZEN o POP): acento, esquinas y letras del look, como `Modules/Installer.lua`.

## Enfoques considerados

- **A · Todo propio, sin otros addons (elegido).** Escaneo propio, pesos propios, costo del entrenador leído al abrirlo. Coste: hay que escribir y afinar los pesos; no sabe de misiones (fuera de alcance).
- B · Usar Forever Leveling BiS / Auctionator si están instalados. Descartado por el autor: Ensō debe ser lo más independiente posible.
- C · Base de datos de misiones (propia o de terceros) para comparar con recompensas. Descartado: la única fuente es copiar datos ajenos (QuestieDB, GPL) o hacer scraping; no vale el esfuerzo.

## Lo que decidió el autor (maqueta aprobada)

### Pestaña en la subasta

Una pestaña más al final de las de Blizzard («Comprar · Vender · Subastas · **Ensō · Mejoras**»). Al elegirla, el cuerpo de la ventana muestra:

- **Cabecera**: «MEJORAS», clase · árbol · nivel; tres cifras: **ORO**, **RESERVA**, **DISPONIBLE** (resaltada en acento); botón **ESCANEAR** con «hace N min · M piezas» debajo. El botón queda desactivado mientras Blizzard no permite otro escaneo (con el tiempo restante).
- **Filtros**: ranura (Todas, Cabeza, Cuello, Hombros, Espalda, Pecho, Muñecas, Manos, Cintura, Piernas, Pies, Dedos, Abalorios, Armas, A distancia) y orden (**Valor por oro** por defecto, **Mayor mejora**, **Más barato**).
- **Lista**: icono, nombre en color de calidad, «ranura · nivel N», barra y «+N%» de mejora, **PRECIO**, **NETO** (precio − lo que el vendedor paga por la pieza que reemplaza), **VEREDICTO**:
  - **COMPRAR** (acento): usable hoy, mejora ≥ mínima, neto ≤ disponible.
  - **CARO** (naranja): usable hoy, mejora ≥ mínima, neto > disponible.
  - **NIVEL N** (gris): requiere 1–2 niveles más (solo si «Incluir piezas de los próximos 2 niveles» está encendido).
  - Las que no mejoran o no se pueden usar **no salen**.
- **Detalle** (clic en una fila): «comparado con lo que llevas», el nombre, «en vez de <pieza actual>» (o «(vacío)»), diferencia por estadística (verde/acento si sube, naranja si baja), puntaje de equipo «41,2 → 46,1 (+12%)», «el viejo se vende por X · neto Y», «+N% por cada oro gastado», botón **BUSCAR EN LA SUBASTA** («La compra la confirmas tú en la ventana de Blizzard»).
- **Mejor combinación con <disponible>**: lista de piezas elegidas con su neto y el total (+% y oro).
- **Pie**: «Reserva: entrenamiento niv. A–B <oro> (leído del entrenador)» y el interruptor **Ahorro para la montura <oro>**, que cambia lo disponible y los veredictos en el momento.

### Tooltip y búsqueda de Blizzard

- Tooltip de cualquier pieza (bolsas, subasta, enlaces) que mejore: separador, «▲ Ensō · mejora +12% (Pecho)» en acento y, si hay datos del escaneo, «En la subasta desde X · neto Y». Si es de un nivel futuro: «Ensō · mejora +7% al nivel 27». Si no mejora o no sirve: el tooltip queda como el de Blizzard.
- Búsqueda normal de la subasta de Blizzard: un texto fino por fila con «+N%», «—» si no sirve, o «niv. N» si aún no se puede usar. Cada variante («del Mono», «del Oso») se puntúa por separado.

### Configuración «MEJORAS» (solo Forever)

- **Cuánto vale cada estadística**: deslizadores por estadística para la clase y árbol activos (Agilidad = 1 como referencia en la maqueta), botón **Valores de Ensō** para volver a los de serie.
- **Para no quedar en la ruina**: «Reservar el entrenamiento de los próximos N niveles» (− / +, 0–5, de serie 2; «Precios leídos de tu entrenador la última vez que lo abriste») y «Ahorro para la montura» (deslizador de oro).
- «Mejora mínima» (deslizador 0–5%, de serie 0,5%).
- Interruptores: línea de mejora en el tooltip · columna «Ensō» en la búsqueda de Blizzard · avisar al abrir la subasta si hay una mejora que cabe en lo disponible · incluir piezas de los próximos 2 niveles.

## Reglas de cálculo

- **Puntaje de una pieza** = Σ (valor de la estadística × peso). Las estadísticas salen de `C_Item.GetItemStats` / `GetItemStats` (claves `ITEM_MOD_*`, `RESISTANCE0_NAME` para armadura, `ITEM_MOD_DAMAGE_PER_SECOND_SHORT` para el DPS del arma). Claves desconocidas no suman. Los pesos van por punto de estadística (también los índices: por punto de índice, sin convertir a %).
- **Puntaje de equipo** = suma de los puntajes de lo que lleva puesto. **Mejora %** = (puntaje de equipo con la pieza nueva − actual) / actual × 100. Con equipo vacío (puntaje 0) se usa la diferencia en puntos.
- **Con qué se compara**: la ranura de la pieza; anillos y abalorios contra el más débil de los dos; un arma de dos manos contra mano principal + secundaria; un arma de una mano contra la mano principal (y contra la secundaria si el personaje puede llevar dos armas, quedándose con la mejor ganancia); ranura vacía = 0. **Con un arma de dos manos puesta**: un arma de una mano se compara contra el arma de dos manos (normalmente pierde y no sale), y escudos, piezas de mano izquierda y armas solo para la secundaria **no se sugieren** (comprar solo eso implica quitarse el arma de dos manos).
- **Usable**: nivel requerido ≤ nivel del personaje (o hasta +2 para «NIVEL N»), tipo de armadura y arma que el personaje sabe usar, y sin restricción de clase que lo excluya. En la duda, no se recomienda.
- **Árbol activo**: el de más puntos de talento; sin talentos (menos de nivel 10), pesos generales de la clase.
- **Reserva** = costo de los hechizos aún no aprendidos que el entrenador de clase enseña hasta el nivel actual + N (leído en `TRAINER_SHOW`, guardado por personaje) + ahorro para la montura si está encendido. Sin datos del entrenador, la parte de entrenamiento es 0 y el pie dice «abre tu entrenador para calcularla».
- **Disponible** = oro − reserva (puede ser negativo: entonces nada es COMPRAR).
- **Neto** = precio de compra más barato del escaneo − precio de venta al vendedor de la pieza que reemplaza (nunca menor que 0).
- **Valor por oro** = mejora % / (neto en oro).
- **Mejor combinación**: maximiza la suma de mejoras % con una pieza por ranura (dos anillos y dos abalorios cuentan como dos ranuras) y neto total ≤ disponible; solo piezas usables hoy.
- **Escaneo (cambiado el 2026-12-27)**: ya no usa `ReplicateItems`. En el juego nunca llegó a guardar datos, y su espera de 15 min no servía. Ahora usa la búsqueda normal (`C_AuctionHouse.SendBrowseQuery` con armas y armaduras, páginas con `RequestMoreBrowseResults` hasta `HasFullBrowseResults`, turnos con `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`), sin espera. Guarda el `minPrice` de cada `itemKey` (id + sufijo). Escanea solo al abrir la subasta (`scanOnOpen`). Otra búsqueda, cerrar, un fallo o 90 s sin terminar lo cortan sin borrar lo anterior. Lo que sigue describe el diseño original.
- **Escaneo (original)**: botón ESCANEAR → `C_AuctionHouse.ReplicateItems()`; al llegar los datos, se leen por partes (sin trabar el juego) y se guarda **solo equipo** (armadura y armas que se pueden equipar y comerciar: se liga al equiparse o no se liga nunca; lo que se liga al recogerlo no está en la subasta), con la compra más barata por variante (el enlace con su sufijo aleatorio). Se guarda en `EnsoDB` por reino-facción con la hora del escaneo. Un escaneo completo que empiece otro addon también se aprovecha. `ReplicateItems` funciona en Forever (lo usan otros addons de Forever en producción); aun así la primera tarea del plan deja un comando de prueba (`/enso mejoras escaneo`) para que el autor confirme en el juego que llegan enlaces con sufijo y precios de compra.

## Lo que queda a criterio del constructor

- Los valores exactos de los pesos de serie por clase y árbol (punto de partida propio; el autor los afina jugando). Se pueden agrupar por arquetipo (cuerpo a cuerpo agilidad, cuerpo a cuerpo fuerza, tanque, lanzador, sanador, cazador a distancia) y mapear cada árbol a uno.
- Cómo se detecta si el personaje sabe usar un tipo de armadura o arma (habilidades del personaje, tooltip, etc.), respetando «en la duda, no se recomienda».
- El algoritmo de la mejor combinación (exacto, con el oro discretizado si hace falta).
- Cómo se dibuja la columna en la búsqueda de Blizzard sin causar taint (texto añadido a las filas, enganchado a su refresco).
- Cómo «BUSCAR EN LA SUBASTA» lleva a la búsqueda de Blizzard con el nombre del objeto.
- Medidas exactas de la pestaña dentro de `AuctionHouseFrame`.

## Decisiones de quien escribe esto (el autor puede corregirlas)

- **Ahorro para la montura de serie: encendido, 50 de oro.** Es un ajuste del jugador; no se intenta adivinar el precio real de la montura en Forever.
- **Mejora % = sobre el puntaje de todo el equipo** (como el detalle de la maqueta). Como una sola ranura suele mover el total entre 0,5% y 5%, **la mejora mínima para salir en la lista es 0,5%**, ajustable en la configuración (0–5%, deslizador «Mejora mínima»). La misma mínima vale para la lista, el tooltip, la columna, el aviso y la mejor combinación.
- **«Incluir piezas de los próximos 2 niveles»: encendido de serie**, como en la maqueta.
- **Pesos personalizados por personaje y por árbol** (en `EnsoCharDB`); los de serie en un archivo de datos propio.
- **El aviso al abrir la subasta** usa el último escaneo guardado: una línea en el chat («N mejoras caben en lo disponible») y nada más.
- **Interruptor del módulo** en MÓDULOS: «Mejoras en la subasta», solo listado en Forever.
