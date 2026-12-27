# Seguimiento de misiones de Ensō — diseño

Fecha: 2026-12-27 · Estado: por aprobar · Maqueta: https://claude.ai/artifact/5FPNurk8xsXpLPBLMExT1v (el agrupado por zona y la opción «Destacar» se acordaron después y no están dibujados)

## Qué se quiere y por qué

Un seguimiento de misiones que se vea **propio de cada estilo, no como el de todos**. El retoque de la 1.4.1 no gustó: seguía siendo la lista de Blizzard con adornos. El nuevo lo dibuja Ensō entero, en una columna bajo el minimapa, y deja claro de un vistazo en qué misión estás avanzando.

## Objetivos

- ZEN «Cuentas» y POP «Sobria» salen terminados, sin tocar nada.
- Una misión destacada que **cambia sola** a la última que avanzó, y que se puede fijar.
- Con muchas misiones se sigue leyendo: alto máximo y rueda del ratón.
- Tamaño, letra y contenido ajustables; y poder volver al de Blizzard o dejar el de otro addon.
- Mismo código en Retail 12.x y WoW Forever.

## Lo que no entra

- Mazmorras, objetivos de bonificación, misiones de mundo, logros, recetas y demás: siguen en el seguimiento de Blizzard, con la piel actual, debajo del nuestro.
- Marcas que otro addon añada al seguimiento de Blizzard.
- Abandonar misiones desde la lista: se hace en el registro.
- TÁCTICO y ESTELAR (congelados): siguen con el de Blizzard y su piel actual. Si alguien elige Ensō ahí, usa el diseño ZEN.
- Copiar código de otros addons de misiones. Solo funciones públicas del juego.

## Lo que sería un fracaso aunque funcione

- Que estorbe: mucho color, o que tape el mundo o los clics donde no hay texto.
- Que la destacada salte sin motivo mientras lees.
- Errores de «acción bloqueada» en combate.
- Que se pierda algo que hoy se ve: una misión, un aviso de misión nueva, un objeto de misión.

## Caminos considerados

| | Qué es | A favor | En contra |
|---|---|---|---|
| A | Seguir vistiendo el de Blizzard | Menos trabajo | Su estructura no permite ni los círculos ni la destacada; es lo que no gustó |
| **B (elegido)** | Lista propia solo para misiones; el resto sigue en Blizzard | El diseño aprobado, sin rehacer lo que ya va bien | Hay que apartar dos secciones de Blizzard con cuidado |
| C | Reemplazar todo el seguimiento | Una sola lista | Mazmorras y eventos cambian en cada parche: mucho que mantener |

Para **apartar las misiones de Blizzard** hay tres formas, vistas en el código del juego:

| | Efecto | Decisión |
|---|---|---|
| Quitar las secciones con su propio gestor | Escribe en tablas de Blizzard: riesgo de acciones bloqueadas en combate | No |
| Esconder todo el seguimiento | Se pierden mazmorras y eventos | No |
| **Dejar que las calcule y llevarlas fuera de la pantalla** | Solo se cambia la posición y la transparencia de dos secciones; el resto sube a su sitio | **Sí** |

## Qué se muestra y en qué orden

1. **Cabecera**: nombre, cuántas sigues y cuántas puedes entregar. Clic: pliega o despliega.
2. **Avisos** del juego (misión descubierta o completada a distancia), si hay. Clic: la abre.
3. **Destacada**, grande.
4. **De tu zona**: nombre, objetivo y cuenta («Kodo Bone 3/10»).
5. **De otras zonas**: más tenues, solo nombre y cuenta.
6. **Listas para entregar**: las de tu zona primero.

Cabecera, avisos y destacada quedan fijos. El resto se recorre con la rueda si no cabe, con una barra de 4 y el texto «9 más».

Dentro de cada grupo se respeta el orden del juego, para que las filas no bailen.

### La destacada

- Es la **última que avanzó**: la que sube una cuenta, termina un objetivo o sube de porcentaje. Al entrar al juego se recuerda la de antes.
- **Clic** en una misión la fija; otro clic la suelta. Fijada, no cambia hasta que la entregas o la dejas de seguir.
- Al completarla se ve completa **8 segundos** y pasa a «Listas para entregar». La siguiente es la que avanzó antes; si no hay, la primera de tu zona sin terminar.
- Si solo quedan listas para entregar, no hay destacada.
- Con varias de la misma zona a la vez, todas conservan su cuenta al lado: la destacada es solo la más reciente.

### De qué zona es una misión

Es de tu zona si el juego la sitúa en el mapa donde estás, o si su encabezado en el registro es el nombre de la zona. Se mira tu mapa, no el que tengas abierto.

### Varios objetivos, porcentaje, tiempo y fallo

- La destacada muestra hasta **4** objetivos sin terminar y al final los terminados que quepan. El círculo es el avance de todos juntos y el número, cuántos llevas («1 de 3»).
- En una fila se ve el primer objetivo sin terminar.
- Porcentaje: el número va dentro del círculo. Tiempo: cuenta atrás en texto, solo si el juego lo da.
- Fallida: «Fallida» en rojo suave, al final de su grupo.

### Dónde se entrega

En «Listas para entregar» sale el lugar en texto tenue **cuando el juego lo dice**. No siempre lo dice; si no, queda en blanco. Nunca se inventa.

## Cómo se ven

Medidas en unidades de interfaz: las de la maqueta divididas por 1,5. Son tamaños finales: no se les vuelve a aplicar el aumento de letra de ZEN. Sí les afecta el tamaño de letra general que elija el usuario.

**Tras la primera prueba en el juego:** toda la letra va un 13 % más grande que en estas tablas y las filas crecen con ella (ZEN 28; POP 31, y 40 con objetivo). En POP el círculo del nivel pasa de 20 a 24, con el número a 11 y centrado. Los valores vigentes están en `SIZE`, en `Modules/QuestDraw.lua`.

### ZEN · Cuentas

Sin fondo ni cajas, letra Barlow Condensed blanca con contorno negro, alineado a la derecha.

| Cosa | Valor |
|---|---|
| Columna de círculos | 70 de ancho, pegada al borde; todos centrados en el mismo eje |
| Cabecera | 14, «OBJECTIVES 11 ✓5»; el ✓ y su número en cian |
| Destacada | nivel 14 cian · nombre 22 · objetivo 15 `#D3D8E0` |
| Círculo grande | 70, trazo ensō; fondo blanco al 38 %, avance cian; dentro número 21 y «de 2» 11 |
| Fila | alto 25, nombre y cuenta 15; círculo pequeño 19 |
| Otras zonas | lo mismo al 60 % |
| Listas | título 13 cian; disco cian de 16 con ✓; lugar 13 `#D3D8E0` |
| Colores | cian `#80D1FF`, fallida `#FF8478` |

### POP · Sobria

Un solo panel índigo, letra Nunito, un color de acento.

| Cosa | Valor |
|---|---|
| Panel | ancho 270, `rgba(27,28,39,.80)`, esquinas 12, margen interior 9 |
| Etiqueta | «Objectives» 11 sobre `#5B45C4`, montada en el borde; cuenta en una burbuja `#3A3D52` |
| Destacada | medallón 47 con icono y aro violeta; nombre 13,5; nivel 11 |
| Barra | alto 5, violeta `#8F76FF` sobre `#3A3D52`; objetivo 11 `#B4B0CC` a la izquierda, cuenta 11,5 a la derecha |
| Fila | alto 27 (35 las de tu zona, con el objetivo en una segunda línea); nivel en un círculo de 20 con borde fino; nombre 11,5; barra corta 35 × 4; cuenta 11 |
| Color del nivel | difícil `#F08A7E`, normal `#F0C063`, fácil `#6FD693`, sin experiencia `#B4B0CC` |
| Otras zonas | lo mismo al 60 % |
| Listas | título y ✓ verdes `#6FD693`; lugar 10 `#B4B0CC` |

El verde solo significa «lista para entregar». El icono del medallón es el objeto de misión si lo hay; si no, uno según el objetivo (matar, recoger, hablar, otro).

### Movimiento

Al cambiar la destacada, un fundido de 0,2 s; el círculo o la barra avanza en 0,3 s. Sin brillos, pulsos ni rebotes.

**Pedido tras la etapa 2:** un reflejo suave recorre sin parar el trazo del círculo de la destacada (una vuelta cada 6 s, o 3,5 s con velocidad NORMAL). Se apaga con «Círculo animado» o con las animaciones generales.

## Ratón

| Gesto | Qué hace |
|---|---|
| Pasar por una fila | muestra todos sus objetivos en la ayuda; en grupo, también el avance de los demás |
| Clic izquierdo | fijar / soltar |
| Clic derecho | menú: ver detalles, seguir en el mapa, compartir, dejar de seguir |
| Mayús + clic | dejar de seguir, o enlazar en el chat si estás escribiendo |
| Rueda | recorre la lista, solo si no cabe entera |

La maqueta abría la fila en su sitio al pasar el ratón. Lo cambio por la ayuda del juego: abrirla mueve las filas de abajo justo cuando vas a pulsarlas. Donde no hay texto el ratón pasa de largo, para no estorbar al girar la cámara.

## Objeto de misión

Una columna de **hasta 3 botones** a la izquierda de la destacada: primero su objeto, luego los de otras misiones de tu zona. El juego no deja cambiar, mover ni mostrar estos botones en combate. Por eso están en un sitio fijo y se incluyen los de toda la zona: si la destacada cambia peleando, su objeto ya está ahí. Uno nuevo recibido en combate aparece al salir.

## En combate

| Opción | Qué se ve |
|---|---|
| Todo | lo mismo que fuera |
| **La que sigues** (de serie) | la destacada y las demás de tu zona |
| Nada | nada, salvo los objetos de misión |

## Opciones · HUB › Objectives

Se guardan por estilo, y solo lo que el usuario cambió.

| Grupo | Opción | De serie | Valores |
|---|---|---|---|
| Quién muestra las misiones | | Ensō | Ensō / Blizzard, sin tocar |
| Tamaño y letra | Escala | 1.00 | 0.60–1.60 |
| | Ancho | ZEN 370, POP 300 | 200–420 |
| | Alto máximo | 540 | 200–900 |
| | Letra | la del estilo | las de Ensō |
| | Letra de títulos / de objetivos | 1.00 | 0.70–1.60 |
| | Espacio entre filas | 0 | 0–12 |
| Qué se ve | Destacar | la última que avanzó | la última que avanzó / solo la que yo fije / ninguna |
| | Nivel, dónde se entrega, contador de arriba | sí | sí / no |
| | Listas para entregar | abajo | abajo / arriba / ocultar |
| | En combate | la que sigues | todo / la que sigues / nada |
| | Alineado a la | ZEN derecha, POP izquierda | derecha / izquierda |
| | Fondo | ZEN 0 %, POP 80 % | 0–100 % |

Botones: **Mover**, **Ver lista larga** (18 misiones de muestra, para probar tamaños) y **Restablecer**. Vista previa en vivo.

«Solo la que yo fije» sin ninguna fijada, y «ninguna», muestran todas las filas del mismo tamaño.

## Convivir con otros

- **Blizzard, sin tocar**: ni lista propia ni piel. Hay un tercer valor, *Blizzard con la piel de Ensō* (lo de la 1.4.1), que es el de TÁCTICO y ESTELAR. Cambiar entre uno y otro pide recargar la interfaz.
- **Otro addon de misiones activo** (Kaliel's Tracker, EllesmereUI Quest Tracker, Questie, Sorha Quest Log): Ensō se aparta solo y la página dice cuál es. Los que no estén en la lista se resuelven eligiendo «Blizzard, sin tocar».
- **En una llave de Mythic+**, si Ensō esconde los objetivos de Blizzard, esconde también los suyos. En arena no se muestran.

## Cómo funciona por dentro

- **Datos** separados del **dibujo**: una parte junta las misiones y decide orden, zona y destacada (se prueba sin el juego); otra pinta lo que recibe. La vista previa y la lista larga usan el mismo dibujo con datos de muestra.
- El avance se detecta **comparando** cuentas entre dos lecturas, no fiándose de un único aviso del juego.
- Los avisos del juego llegan a ráfagas: se juntan en una sola actualización cada 0,1 s.
- El marco no contiene los botones de objeto. Si los contuviera, el juego lo protegería y no podría cambiar de tamaño en combate.
- La agregación automática de misiones nuevas la hace el seguimiento de Blizzard, que sigue cargado: no se pierde.

## Encendido

- **Mientras se construye**: apagado de serie, se elige en HUB › Objectives.
- **Al publicarlo**: Ensō de serie en ZEN y POP, también para quien ya lo usa, porque sustituye a una pieza que ya era nuestra. Va anunciado en el registro de cambios, con cómo volver al de Blizzard.

## Etapas

Cada una termina con una prueba tuya en el juego.

1. **Lista en ZEN y POP**: datos, zona, destacada, orden, desplazamiento, y las misiones de Blizzard apartadas.
2. **Uso**: ratón, menú, avisos, objetos de misión, tiempo, combate y Mythic+.
3. **Opciones** y publicación.

## Por confirmar en el juego

Lo he leído en el código del juego, no lo he visto funcionando:

- Que Forever diga bien qué misiones están en tu zona. Si no, manda el encabezado del registro.
- Con qué frecuencia sale el lugar de entrega.
- Que el botón de objeto funcione con todos los objetos de misión en los dos juegos.
- Que el tamaño general sea el de la maqueta. Si no, se corrige en la primera prueba.
- Que las demás secciones de Blizzard queden bien colocadas debajo de la nuestra.
