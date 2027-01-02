# Grupo y banda nuevos, en ZEN y POP

Fecha: 2027-01-02 · Aprobado por el usuario.

Muestras: [grupo](2027-01-02-grupo-muestra.png) · [banda](2027-01-02-banda-muestra.png)

## Por qué

La banda de ZEN sigue con las cajas oscuras del estilo antiguo y la de POP va llena de color. En las dos, el estado (muerto, desconectado) puede pisar el nombre. El grupo no muestra cuál es tu objetivo ni avisa bien de lo que puedes disipar. Grupo y banda tienen que parecer del mismo addon que las placas, las barras y los objetivos.

## Qué se ve

Cada estilo tiene dos diseños. El usuario elige en el diseñador, por separado para grupo, banda de hasta 20 y banda de 21 a 40.

| | A (de serie) | B |
|---|---|---|
| ZEN | **LÍNEA**: sin caja, nombre con contorno y barra fina | **LIENZO**: la casilla entera es la vida |
| POP | **PANEL**: un panel oscuro por grupo, con etiqueta y filas | **CÁPSULA**: círculo y cápsula con el nombre dentro |

Un tercer valor, **ANTERIOR**, deja los marcos como hasta la 1.9.1.

### Común a los cuatro

- **Nombre** tal cual (no en mayúsculas). Se acorta con «…» antes de tocar lo que tenga a la derecha.
- **Porcentaje** siempre a la vista; por debajo del 35 %, en rojo. Muerto o desconectado: la palabra ocupa su sitio y el nombre se apaga.
- **Objetivo**: borde blanco. En LÍNEA, también dos flechas, como en las placas.
- **Disipable por ti**: borde del color del tipo (magia, maldición, veneno, enfermedad) y su icono. Si además es tu objetivo, manda el borde blanco y queda el icono.
- **Sanación entrante y absorciones**, como ahora. **Lejos**: apagado, como ahora.

### Grupo

- Cifra de vida junto al porcentaje.
- Recurso de todos, de lado a lado.
- Nivel solo si es distinto del tuyo.
- POP: el rol va pegado al retrato, en vez de suelto delante del nombre.
- Buffs a la derecha, detrás de los disipables. Siguen apagados de serie; quien los tenga encendidos los conserva.

### Banda

- Cada columna es un grupo real, con su número encima. Hoy, con grupos incompletos, las columnas se mezclan.
- Recurso solo de los sanadores. Nivel apagado de serie.
- ZEN: icono de rol solo en tanques y sanadores. POP: en todos, dentro del círculo.
- 21 a 40: el mismo dibujo, más bajo y estrecho, para que quepan ocho grupos.

## Opciones

En el diseñador de GRUPO Y BANDA, encima de las piezas: **DISEÑO** (los dos del estilo y ANTERIOR). La muestra cambia al momento; los marcos de verdad, al recargar (el aviso de siempre).

Opciones nuevas: cifra de vida, recurso (todos, sanadores, nadie), nivel (siempre, si es distinto, nunca), número de grupo, flechas. Lo demás sigue igual: mostrar, tamaño y posición de cada pieza, medidas, separación, letra y textura.

## Lo que ya tenía cada uno

- Al actualizar, todos pasan al diseño A.
- Las piezas movidas se guardan **por diseño**. Lo de ahora queda guardado en ANTERIOR, sin tocar: elegirlo lo devuelve igual.
- Las medidas (ancho, alto, separación…) también son **por diseño**: las de ahora estaban pensadas para otro dibujo y quedan en ANTERIOR. Escala y posición en pantalla se conservan.
- ZEN coloca de serie varias piezas del grupo (`MINIMAL_STD`, en `Arrange.lua`). Eso pasa a ser parte de ANTERIOR: LÍNEA y LIENZO salen bien sin mover nada.
- El primer arranque lo cuenta la ventana de novedades, con un botón al diseñador.

## Cómo se hace

Enfoques:

1. **Piel aparte, elegida por marco (el que se usa).** Cada diseño es una función que crea y coloca las piezas; grupo y banda comparten las cuatro. El resto (unidades, sucesos, diseñador) casi no cambia.
2. Retocar las pieles de ahora con condiciones. Menos archivos, pero mezcla cinco aspectos en el mismo código y no deja elegir.
3. Motor de piezas como el de las placas. El más flexible, pero obliga a rehacer el diseñador de miembros para el mismo resultado.

Piezas del código:

- `Modules/MemberSkins.lua` (nuevo): las cuatro pieles, los estados (objetivo, disipable, muerto, lejos) y el panel de POP. Lo usan `Party.lua` y `Raid.lua`; las pieles de hoy se quedan para ANTERIOR.
- **Grupos reales:** una cabecera segura de Blizzard por grupo, encadenadas de izquierda a derecha. Las vacías casi no ocupan y el juego las recoloca también en combate. El panel y el número van en marcos propios no protegidos, anclados a su cabecera.
- **Rojo con poca vida:** en Retail la vida es un valor secreto en combate; se usa la curva de color del juego. En Forever, la cuenta normal.
- **Borde de disipable:** lo tiñe el contenedor de auras del juego, el mismo que ya pinta el borde de los iconos. Sin contenedor, no sale.
- Todo lo protegido, solo fuera de combate.

## Lo que no entra

Atajos de curación nuevos, ordenar por rol, mascotas de banda, barras de lanzamiento de los miembros y TÁCTICO / ESTELAR (siguen con lo suyo).

## Comprobación

- Fuera del juego: las cuatro pieles en grupo y banda con textos largos, muerto, desconectado, lejos, objetivo y disipable; que el nombre nunca toque lo de su derecha; cambio de diseño ida y vuelta sin perder lo movido; grupos incompletos y vacíos; textos en los dos idiomas.
- Dibujos hechos con el código real, para compararlos con las muestras.
- En el juego (usuario): `/enso test grupo` · `/enso test party`, `/enso test banda` · `/enso test raid`, un grupo de verdad y, cuando se pueda, una banda con combate. El borde de disipable y las cabeceras por grupo solo se pueden confirmar ahí.

## Etapas

1. Grupo: las cuatro pieles, la elección en el diseñador y conservar lo que había.
2. Banda: grupos reales, 20 y 40.
3. Textos en los dos idiomas, novedades, README y página de CurseForge.

Entra en la 1.10.0, con los minijuegos.
