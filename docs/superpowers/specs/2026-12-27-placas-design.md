# Placas de nombre de Ensō — diseño

Fecha: 2026-12-27 · Estado: por aprobar · Maqueta aprobada: https://claude.ai/artifact/4aKvBikCJqwsV7kMjbhGmi

## Qué se quiere y por qué

Placas propias que queden **bien desde el primer momento según el estilo (ZEN o POP)**, como pasó con MF Nameplates al instalarlo, y con **todas las opciones a mano** para quien quiera algo completamente diferente. El usuario normal mueve lo mínimo; el exigente tiene un diseñador completo.

El primer intento no resultó por tres causas concretas:

1. La placa de Blizzard solo se volvía transparente, y algunas de sus piezas ignoran esa transparencia: de ahí el recuadro gris.
2. Nunca se declaró la zona de clic ni la de apilado, así que las placas se pisaban y se pulsaban mal.
3. El diseño era solo del estilo TÁCTICO. No había nada pensado para ZEN ni para POP.

## Objetivos

- Al elegir ZEN o POP, las placas salen terminadas, sin tocar nada.
- Mismo código en Retail 12.x y WoW Forever.
- Ajustes rápidos (cinco) y diseñador completo (todas las opciones de cada pieza, por tipo de unidad).
- Los cambios del usuario se guardan **aparte** del diseño de serie: si una versión mejora el diseño, llega sin borrar lo suyo.
- Convivir con otros addons de placas: si hay otro activo, las de Ensō no se encienden y lo dicen.

## Lo que no entra

- Rendimientos decrecientes del control (DR): necesitan el registro de combate, cerrado a los addons en los dos juegos.
- La regla de distancia del diseño táctico. Se mantiene atenuar lo que está fuera de alcance.
- Placas propias para TÁCTICO y ESTELAR (congelados): usan el diseño ZEN.
- Barra personal bajo tu personaje y placas de aliados en mazmorras y bandas: el juego las reserva, siguen siendo las de Blizzard.
- Copiar código de MF Nameplates o de cualquier otro addon. Solo ideas y funciones públicas del juego.

## Lo que sería un fracaso aunque funcione

- Que haya que entrar a la configuración para que se vean bien.
- Que vuelva alguno de los errores ya reportados (lista más abajo).
- Que un cambio del usuario se pierda al actualizar.
- Brillos, pulsos o recuadros que nadie pidió.

## Caminos considerados

| | Qué es | A favor | En contra |
|---|---|---|---|
| A | Arreglar las placas actuales | Menos trabajo | Arrastra el diseño táctico y la base que falló |
| **B (elegido)** | Base nueva, reutilizando la lógica buena y ampliando el diseñador | Ataca las tres causas; conserva lo que funcionaba | Más trabajo que A |
| C | Solo recolorear las placas de Blizzard | Muy estable | No permite ni el diseño aprobado ni un diseñador completo |

## Cómo se ven

Medidas en unidades de placa, tomadas de la maqueta aprobada.

### Común a los dos estilos

| Cosa | Valor |
|---|---|
| Hostil / neutral | `#d2453b` / `#e0b93f` |
| Jugador enemigo | color de su clase |
| Lanzamiento que puedes cortar | ZEN `#ff8a1e`, POP `#ff9a2e` |
| Lanzamiento que no puedes cortar | rayas `#8b929c` / `#6c737d` y escudo |
| Tus debuffs | arriba a la izquierda, 17 |
| Control de masas | **separado**, arriba a la derecha, 24 |
| Marca de banda | arriba a la derecha, 20 |
| Misión `! 3/8` (el signo de exclamación del juego) | `#ffd54a`, **fuera, a la derecha de la barra de vida** |
| Aliados | solo nombre (color de clase) y hermandad debajo |
| Tu objetivo | borde blanco, sin brillo; los demás al 86 % |
| Nivel | con el color de dificultad del juego |
| Mob sin experiencia (gris) o ya reclamado por otro | barra gris |

Rango, con el mismo dibujo del juego que ya usa el marco del objetivo, a la izquierda y mirando hacia la barra:

| Rango | Dibujo | Borde |
|---|---|---|
| Élite | dragón dorado | `#ffc93c` |
| Raro élite | dragón plateado | `#d6e8fa` |
| Raro | estrella plateada | `#d6e8fa` |
| Jefe | dragón dorado, 1,3 veces más grande | `#ff5a4a` |

Si es tu objetivo, el borde pasa a blanco y el dibujo se queda.

### Amenaza

| Situación | Color |
|---|---|
| Tanque: la tienes | `#2fb7c9` |
| Tanque: se te escapa | `#f2c230` |
| Tanque: la tiene otro | `#ff5fa2` |
| No tanque, en grupo: estás por quitarla | `#f2c230` |
| No tanque, en grupo: te ataca a ti | `#ff5fa2` |
| Jugando solo | sin colores de amenaza |

El juego dice si eres tanque; no hay que configurarlo. Las dos filas de «no tanque» son decisión mía, no estaban en la maqueta: el mismo rosa significa siempre «esto va mal».

### ZEN

- Barra de 162 × 9, sin caja, borde negro fino, letra Barlow Condensed.
- Encima: nivel (11), nombre (13,5) y porcentaje a la derecha (12).
- Lanzamiento: barra de 5 y debajo nombre y tiempo (11,5).
- Objetivo: además del borde blanco, dos flechas pequeñas `#3fd0e0` a los lados.
- Control de masas con borde cian. Dibujo de rango 26.

### POP

- Barra de 150 × 15, esquinas apenas redondeadas (5), borde negro de 2, relieve suave y porcentaje centrado dentro. Letra Nunito ExtraBold.
- Nombre encima (12). Nivel en un círculo de 30 sobre el extremo izquierdo, con el aro del color del rango o de la clase.
- Lanzamiento: barra de 13 con el texto dentro, metida 14 hacia la derecha.
- Control de masas con borde rosa `#ff6fae`. Dibujo de rango 27.

## Opciones

### Ajustes rápidos

1. **Tamaño** de todas las placas.
2. **Texto de vida**: porcentaje, cifra, los dos o nada.
3. **Debuffs**: los míos, todos o ninguno.
4. **Aliados**: solo nombre, con barra o nada.
5. **Apilar** las placas o dejar que se superpongan.

Y un botón para abrir el diseñador completo.

### Diseñador completo

- Vista previa con una placa de verdad: pulsas una pieza y la mueves (ratón con imán a las guías, o flechas del teclado).
- Por tipo de unidad: enemigo, jugador enemigo, aliado jugador y aliado PNJ.
- Cada pieza: mostrar, tamaño, posición y todo lo propio de ella: letra, contorno, textura, ancho y alto, bordes, colores, cantidad de iconos…
- Copiar el diseño a otro tipo de unidad, deshacer, y restablecer una pieza, un tipo o todo.
- Las opciones salen de **una sola lista** que describe cada pieza. Agregar una opción a esa lista la hace aparecer en el diseñador, así ninguna queda escondida.

## Cómo funciona por dentro

- **Diseño de serie + cambios.** El diseño de cada estilo son datos fijos del addon. En la configuración se guarda solo lo que el usuario cambió, separado por estilo. Volver a poner el valor de serie borra el cambio.
- **Placa de Blizzard fuera de verdad.** Su marco se guarda dentro de un marco oculto y deja de recibir eventos, en vez de quedar transparente. Los elementos de misión u objeto (barras de progreso, avisos) se rescatan y se siguen viendo.
- **Zona de clic y de apilado propias**, del tamaño de lo que se ve.
- **Debuffs y control** con el contenedor de auras del propio juego, que funciona en combate en los dos juegos. No se vuelve a mostrar la fila de Blizzard: era el origen del recuadro gris.
- **Datos ocultos por el juego en combate** (vida, amenaza, lanzamientos en Retail): nunca se opera con ellos; se entregan a las funciones del juego que los aceptan.
- **Ajustes del juego.** Solo se tocan los que hacen falta (tamaño y transparencia de las que no son tu objetivo, y apilar si el usuario lo elige). Se guarda el valor anterior y se devuelve al apagar las placas. Qué placas se muestran (aliados, enemigos) no se toca.

## Encendido

- **Mientras se construyen**: apagadas de serie. Se encienden a mano en MÓDULOS.
- **Al publicarlas**: encendidas en instalaciones nuevas (con su opción en el instalador). A quien ya usa Ensō se le pregunta una sola vez.
- **Con otro addon de placas activo** (MF Nameplates, Plater, Platynator, Kui, Threat Plates, NeatPlates, EllesmereUI Nameplates, o ElvUI con sus placas encendidas): no se encienden y se explica por qué.

## Errores que no pueden volver

Cada uno tiene su prueba:

1. Recuadro transparente bajo la placa, en Retail y en Forever.
2. Placas que desaparecen al reaparecer un bicho o al reutilizar el juego la misma placa.
3. Placas sobre objetos: sillas, objetos interactivos, unidades que solo tienen barra de progreso.
4. El control de masas moviéndose junto con los debuffs.
5. Un error en una pieza que deja la placa entera sin mostrar.

## Etapas

Cada etapa termina con una prueba tuya en Retail y en Forever antes de seguir.

1. **Base**: vida, nombre, nivel, porcentaje, dragones, objetivo y aliados, en ZEN y POP.
2. **Combate**: lanzamientos, debuffs, control, amenaza, marcas y misión.
3. **Opciones**: ajustes rápidos y diseñador completo.
4. **Publicar**: instalador, aviso a quienes ya usan Ensō y retirar las placas antiguas.

## Por confirmar en el juego

Lo que sigue lo sé por estudiar cómo lo hacen otros addons, no por haberlo probado con Ensō:

- Que la zona de clic y la de apilado se dejen cambiar igual en los dos juegos. Si alguna falla, la placa se ve igual y se usa la zona de Blizzard.
- Que el contenedor de auras funcione dentro de nuestras placas en Forever. Ya se usa en otros marcos de Ensō.
- Cuánto trabajo cuesta con 40 placas a la vista. Se mide en la etapa 2 con `/enso perf`.
