# Taller: automatizaciones de profesiones (diseño)

Fecha: 2026-12-31 · Aprobado por el usuario el mismo día («dale con todo el resto no más»).

## Para qué
Desencantar, moler, prospectar y fabricar sin ir objeto por objeto ni ventana por ventana, en Forever y Retail. El juego exige una pulsación real por hechizo: Ensō prepara el siguiente, nunca lanza solo.

## Una ventana, una tecla
`Enso_Workshop` con pestañas DESENCANTAR · MOLER Y PROSPECTAR (solo Retail) · COLA · AVISOS y un botón grande SIGUIENTE. El botón, su tecla (KEYBINDS) y la rueda encima del botón hacen lo mismo: el siguiente paso de la pestaña abierta. Se abre desde las bolsas, la ventana de profesión, `/enso taller` y la propia tecla.

## Reglas
- Nunca entran en la lista: protegidos, fijados, piezas de un conjunto y posibles mejoras. De serie, solo verdes.
- Antes de cada pulsación se comprueba que en esa casilla sigue la misma pieza (GUID); si no, no se hace nada y se rehace la lista.
- Nada con vendedor, correo, comercio, subasta o banco abiertos. Al entrar en combate se cierra y el botón queda sin acción.
- Nunca compra. La búsqueda en la subasta solo escribe el nombre.
- Encantamientos y refabricaciones no van a la cola: necesitan un objeto elegido a mano.

## Etapas
1. Desencantar en cadena, con resumen de lo obtenido.
2. Retail: un montón entero por pulsación con `CraftSalvage` (por comprobar en el juego). Ambos: cola de recetas con `CraftRecipe`.
3. Materiales de la cola: qué falta y dónde está; sacar del banco; buscar en la subasta.
4. Avisos: tope de habilidad (Forever), concentración llena, conocimiento sin gastar o pendiente de la semana (Retail), recetas con reutilización lista en cualquier personaje.

## Enfoques considerados
- Ampliar las acciones rápidas de las bolsas: menos código, pero sigue siendo objeto por objeto.
- Un panel por profesión: duplica la ventana de Blizzard.
- **Elegido:** una ventana propia con una sola tecla.

## Piezas
`Modules/WorkshopCore.lua` (lógica pura, con pruebas) · `Modules/Workshop.lua` (datos, eventos y acciones) · `Modules/WorkshopUI.lua` (ventana).

## Por comprobar en el juego
`CraftSalvage` desde un addon; identificadores de las misiones semanales (vienen de un foro de Blizzard y de Method); niveles de personaje para cada rango en Forever.
