# Serpiente y Pila al nivel de GRIFO

Fecha: 2027-01-02 · Aprobado y construido (las tres etapas); pendiente de probar en el juego.

![Muestra](2027-01-02-minijuegos-muestra.png)

## Para qué
El usuario pidió «mejorar los otros mini juegos para dejarlos iguales gráficamente y mejorar la experiencia». Hoy son cuadrados de color en una pantalla simple; GRIFO tiene dibujos, portada, efectos, letra propia y partida ajustada al vuelo.

**Sería un fracaso si:** dejan de ser juegos que se entienden en cinco segundos, tiran los fotogramas durante el vuelo, o se pierden los récords.

## Lo común a los dos
- La misma pantalla de GRIFO: 224 × 288 píxeles, a pasos enteros (−/+ o Ctrl + rueda), con su letra, portada con logotipo, pausa, fin de partida, récord y llegada dentro de la pantalla.
- Sonidos propios, chispas, restos, puntos que flotan y temblor corto. Sin brillos. Se ven igual en ZEN y POP.
- Al aterrizar se cierra la partida con un resultado de 6 segundos, como GRIFO.
- Mantener una tecla repite el movimiento.
- Los récords nuevos empiezan de cero porque cambian las reglas; los antiguos se guardan y se enseñan como «récord clásico» en la portada.

## SERPIENTE: el templo perdido
- Tablero de 13 × 14 casillas de 16 píxeles. La serpiente se desliza, no salta de casilla en casilla.
- **Salas:** se comen 8 frutas, se abre la reja de arriba y se pasa a la siguiente. Cinco salas con obstáculos distintos (columnas, rocas, estanque); después se repiten más rápido.
- **3 corazones:** un choque quita uno y acorta la cola en vez de acabar la partida.
- **Frutas:** manzana (10), pera dorada que dura pocos segundos (50), pimiento (turbo: rompe vasijas), seta (acorta la cola).
- **Racha:** comer seguido sube el multiplicador hasta ×4.
- **Teclas:** flechas o WASD; Espacio acelera mientras se mantiene.

## PILA: la mina goblin
- Bloques de gemas, oro, madera y piedra; pozo con vigas, farol, y un minero goblin que celebra o se asusta.
- **Diseño propio:** el pozo pasa de 10 × 20 a 9 × 16 y las piezas mezclan 3, 4, 5 y 6 cuadros. Hoy se parece demasiado a un juego comercial conocido y Ensō es público.
- **Ayudas:** se ven las tres siguientes, se puede guardar una (C), y la pieza da medio segundo para acomodarla antes de fijarse.
- **Dinamita:** limpia 3 × 3 y estalla en cadena con otra dinamita. Sale como cartucho suelto o dentro de una carga, y entonces estalla al completar su fila.
- **Vagoneta:** cada 10 filas se llena, sale con premio, sube el nivel y cambia la luz de la mina.
- **Filas:** destello, restos y rótulo (DOBLE, TRIPLE); hacer filas seguidas da más.
- **Teclas:** flechas o WASD, Arriba gira, Espacio suelta, C guarda.

## Cómo se construye
**Enfoques**
- Pintar encima de las casillas de hoy: barato, pero sin deslizamiento, portada ni efectos. No igualaría a GRIFO.
- Dos juegos sueltos, cada uno con su pantalla: triplica el código de pantalla, letra y efectos.
- **Propuesto:** sacar de GRIFO la pantalla, la letra y los efectos a una pieza común y que los tres la usen.

**Piezas:** `ArcadeScreen.lua` (pantalla común), `ArcadePool.lua` (listas de tamaño fijo), `ArcadeArt.lua` (generado), `SerpienteCore.lua` y `PilaCore.lua` (reglas, con pruebas), `Serpiente.lua` y `Pila.lua` (dibujo y mandos), `tools/arcade/` (arte y sonidos propios; no va en el paquete). Se quitan de `Arcade.lua` las casillas y la columna lateral.

**Límites:** todo por tiempo, con un tope de 0,05 s por fotograma; todo creado al abrir y reutilizado; unas 250 texturas a la vista como máximo por juego.

## Etapas
1. **Pantalla común y Serpiente jugable.** GRIFO tiene que verse y jugarse igual que hoy.
2. **Pila jugable.**
3. **Acabado:** sonidos, resultado al aterrizar, textos en los dos idiomas, novedades y README.

Cada etapa se prueba en el juego antes de seguir. Hay que cerrar y abrir el juego por completo, porque son imágenes nuevas.

## Ya hecho aparte
AUTO decía lo mismo encendido que apagado y se apagó sin querer, así que los juegos no se abrían al despegar. Ahora dice AUTO: SÍ o AUTO: NO y avisa en el chat al cambiar.
