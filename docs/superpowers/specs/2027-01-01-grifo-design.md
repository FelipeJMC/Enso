# Vuelo del grifo: juego de naves para los vuelos (diseño de la primera versión)

Fecha: 2027-01-01 · Estilo gráfico aprobado por el usuario con la muestra animada. Diseño aprobado por el usuario el 2027-01-01.

![Muestra](2027-01-01-grifo-muestra.png)

## Para qué
Que la espera de un vuelo sea entretenida y se vea como un juego de 16 bits. Referencia del usuario: «algo como Aero Fighters»: vista desde arriba, el suelo baja y los enemigos vienen de frente. El tema es propio: un jinete de grifo contra goblins y arpías.

## Qué entra y qué no
**Entra:** un escenario completo (bosque y río), tres enemigos, mejoras, un jefe, sonidos, récord y el ajuste con la duración real del vuelo.

**No entra todavía:** desierto, nieve y volcán; otras monturas; música; tabla de récords con otros jugadores.

**Sería un fracaso si:** tira los fotogramas durante el vuelo, estorba para jugar a WoW, o hay que leer instrucciones para entenderlo.

**No se toca:** Serpiente y Pila siguen iguales.

## La ventana
- Tercera pestaña del arcade: **GRIFO** (inglés: GRIFFIN). Es la que sale de serie a quien nunca eligió juego; los demás conservan el suyo.
- Con el grifo la ventana es vertical: cabecera, pestañas y la pantalla de juego. Sin columna lateral ni pie: puntos, llegada, vida del jefe, corazones y bombas van dentro de la pantalla, como en la muestra.
- Pantalla interna de **224 × 288 píxeles**. El tamaño va por pasos enteros (×1 a ×6) para que cada píxel se vea cuadrado. De serie, el mayor que no pase del 70 % del alto: ×2 en 1080, ×3 en 1440. Los botones − / + y Ctrl + rueda cambian el paso; se guarda aparte del tamaño de los otros juegos.
- El juego se ve igual en ZEN y POP; el marco de la ventana sigue el estilo elegido. Sin brillos.

## Cómo se juega
| | |
|---|---|
| Mover | Flechas o WASD, o el ratón dentro de la pantalla (manda el último que se use) |
| Disparar | Solo, siempre |
| Bomba | Espacio o clic |
| Pausa / cerrar | P / Esc |

- **3 corazones.** Un golpe quita uno y baja el disparo un nivel; 1,5 s sin recibir daño y se borran las balas cercanas. Solo cuenta un punto de 6 × 6 en el centro del grifo.
- **Disparo de 4 niveles:** doble, triple, triple rápido, abanico de cinco.
- **Bombas:** empiezas con 2, máximo 3. Borran todas las balas y hacen 30 de daño a lo que haya en pantalla.
- **Lo que cae:** pluma (sube el disparo; al máximo, 500 puntos), escudo (aguanta un golpe), bomba y moneda (50).

## Enemigos
| Enemigo | Vida | Puntos | Qué hace |
|---|---|---|---|
| Arpía | 2 | 50 | Grupos de 4 o 5 en ese; no dispara, embiste |
| Girocóptero goblin | 5 | 100 | Baja recto y dispara una bala hacia ti |
| Globo bombardero | 18 | 300 | Lento, abanico de 3; siempre suelta algo |
| **Dirigible** (jefe) | 320 a 660, según el disparo con que llegues | 5000 | Tres fases: cañones en columna (hasta 60 %), abanico de 7 desde el ojo (hasta 25 %), anillo de 12 y cañones a la vez |

La dificultad sube con el tiempo (más enemigos a la vez y balas algo más rápidas) y otro escalón cada vez que cae el jefe. Vencerlo devuelve un corazón.

## La partida y el vuelo real
- **Ruta conocida:** el jefe entra cuando faltan 50 s, o al 60 % del vuelo si dura menos de 125 s. En vuelos de menos de 40 s no hay jefe.
- **Ruta nueva, o en tierra con `/enso arcade`:** el jefe entra a los 2:10 y vuelve 2:10 después de cada victoria. Arriba se ve el tiempo volado en vez de la llegada.
- **Al aterrizar termina la partida:** pantalla de resultado con los puntos, +2000 si cayó el jefe y +500 por corazón. Se queda 6 s y se cierra; los otros juegos siguen cerrando a los 2 s.
- **Sin corazones:** fin y Espacio para otra; si el vuelo sigue, el jefe se calcula con lo que falta.
- **En combate** se oculta y se pausa, como hoy.
- El récord se guarda con los de los otros juegos.

## Sonidos
Propios, cortos, generados por script: explosión, golpe, mejora, bomba, aviso del jefe y victoria. El disparo no suena (sería continuo). Respetan el ajuste de sonidos de Ensō.

## Comandos
`/enso arcade grifo` y `/enso minijuegos griffin`: abren directamente este juego. Cada nombre vale con cualquiera de los dos comandos.

## Cómo se construye
**Enfoques considerados**
- Celdas de color como Serpiente: 64.000 por fotograma a esta resolución, imposible.
- Ventana y módulo aparte: duplicaría la detección de vuelos, las rutas aprendidas, el teclado y los récords.
- **Propuesto:** otra pestaña del arcade, con texturas: una hoja de dibujos y un suelo que se repite moviendo sus coordenadas.

**Piezas**
- `Modules/GrifoCore.lua`: reglas sin nada del juego (movimiento, oleadas, choques, jefe, puntos). Con pruebas.
- `Modules/Grifo.lua`: dibujo, teclado, ratón y sonidos.
- `Modules/Arcade.lua`: pestaña nueva y soporte para juegos con pantalla propia.
- `tools/grifo/`: el script que dibuja todo y genera los sonidos. No va en el paquete de CurseForge. El de la muestra es la base.
- Textura de dibujos de 512 × 512 y suelo de 256 × 1024, sin suavizado. Unos 2 MB; hoy el addon tiene 29 MB de imágenes y sonidos.

**Límites para que vaya fluido**
- Paso fijo de 60 por segundo; tras un tirón del juego no intenta ponerse al día (máximo 0,05 s por fotograma).
- Todo se crea al abrir el juego por primera vez y se reutiliza: 30 disparos, 80 balas, 16 enemigos, 12 explosiones, 8 objetos. Si no quedan libres, no sale uno más.
- Las teclas se sueltan solas al escribir en el chat, al pausar y al ocultarse.
- El teclado solo se queda las teclas del juego mientras se juega.

## Añadido en la etapa 3 (el usuario pidió que se viera «aún más pro, como los juegos japoneses de naves»)
Portada con logotipo, letra pixelada propia en toda la pantalla, aviso del jefe con franjas, rótulos de ronda, barra de vida con las marcas de sus fases, daños visibles en el dirigible, explosión en cadena, chispas, restos, ondas de choque, temblor, puntos que flotan, el grifo se inclina al girar y la luz pasa de día a atardecer y noche. La hoja de dibujos pasa a 1024 × 512 (2 MB más en disco).

## Etapas
1. **Pantalla:** suelo, nubes y grifo que se mueve con teclado y ratón. *Aquí paras tú a probarlo: si WoW no lo mueve fluido o se ve borroso, se cambia antes de seguir.*
2. **Combate:** disparos, tres enemigos, objetos, corazones, bombas y puntos.
3. **Jefe y vuelo:** dirigible, duración de la ruta, resultado al aterrizar, sonidos, comandos, textos en los dos idiomas y novedades.

## Por comprobar en el juego
- Que los píxeles se vean nítidos y sin bordes sueltos en Retail y Forever.
- Que se mantenga fluido mientras WoW carga zonas durante el vuelo.
- Hay que cerrar y abrir el juego la primera vez: son imágenes nuevas.
