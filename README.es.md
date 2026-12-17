# ARCAVITA (español)

> Traducción parcial: esta página resume la parte para jugadores. La documentación técnica completa (código, herramientas,
> formato de la tarjeta, rendimiento) está solo en inglés: [README.md](README.md). Un jugador hispanohablante ha probado el
> juego sin encontrar errores; los textos de la Selva Verde son posteriores.

Un constructor de colonias para la consola Vircon32, escrito en Lua con **v32lua**. Levanta una ciudad bajo una cúpula en uno
de cinco lugares hostiles, mantenla con aire y energía, y defiende la cúpula. La colonia se ve en **isométrico**; la vista
cenital está a un elemento del menú.

| Lugar | Cúpula | Energía / aire | Amenazas |
|---|---|---|---|
| **Fosa Abisal** | burbuja en el fondo del mar | tomas térmicas / campos de nódulos | leviatanes, maremotos, brechas |
| **Órbita Alta** | anillo de escudo | paneles solares / hidroponía | meteoros, piratas, llamaradas solares |
| **Luna Ascua** | cúpula térmica | plantas geotérmicas / craqueadores de O2 | erupciones, gusanos de magma, terremotos |
| **Abismo Profundo** | cúpula en la caverna | tomas de cristal / pulmones de esporas | derrumbes, enjambres, gas tóxico, temblores |
| **Selva Verde** | cúpula invernadero | aerogeneradores / filtros de polen | lluvias de abrojos, atrapamoscas que andan, lianas, brotes de hongos |

## Cómo se juega

**TUTORIAL**, en el título, es el mejor comienzo: veinte lecciones cortas en una colonia de verdad, con las teclas del dispositivo
que uses (mando, teclado o ratón) y casillas verdes que marcan dónde; una flecha amarilla señala lo que toca ahora (la herramienta o la casilla). START > **TUTORIAL...** salta una lección o lo termina; la
colonia es tuya al acabar.

Basta el mando; también se pueden usar teclado y ratón. El progreso se guarda en la tarjeta de memoria (12 ranuras).

* **Cruceta**: mueve el cursor una casilla. **A**: construye con la herramienta, o mejora un edificio de su tipo.
  **B**: información (toque) e informe de la colonia. **L / R**: herramienta anterior / siguiente. **X**: menú de construcción;
  con **X** pulsada, **L / R** gira la vista y **ARRIBA / ABAJO** cambia entre cenital e ISO. **Y**: capas; con **Y** pulsada,
  **ARRIBA / ABAJO** acerca o aleja. **START**: opciones (velocidad, impuestos, ampliar la cúpula, desastres, guardar, cargar,
  vista, volumen, clic del ratón, teclado/ratón, **idioma**, salir).
* Teclado: flechas o WASD, Intro/Espacio construye, **U** mejora, **M** abre las opciones, **Retroceso** vuelve, **Ctrl+S** guarda.
* Ratón: la barra de botones a la derecha (MENÚ, OBRAS, INFO, CAPAS, VISTA, PAUSA, GIRO, ZOOM), clic izquierdo para construir.
* **SOBREVIVIR** (beta): tu propia colonia, como en CONSTRUIR, bajo las oleadas de DEFENDER. La ciudad sigue las reglas de CONSTRUIR y los cañones
  las de DEFENDER (sin gasto mensual ni pasillo). Tres minutos hasta la primera oleada; las cuentas se saldan una vez al año y solo se pierde si falla el núcleo.
* **Dos jugadores**: la tercera fila del título. Cada uno pulsa un botón en lo que vaya a usar (mando 1, mando 2, o teclado y ratón juntos) y tiene su cursor
  numerado y su herramienta; la vista es común y el zoom, manual. Los dos cursores no salen de la pantalla: para separarse más, aleja la vista.
* Los **pasillos** llevan todo desde el **núcleo**; los **edificios** solo funcionan si tocan un pasillo enlazado con él.
  Las **zonas** (hábitat, talleres, mercados) crecen solas si hay demanda, energía, aire y valor del suelo.
* El dinero son **créditos** (`12.345 cr`). Con doce meses de deuda, o una deuda de más de 8.000 cr, la colonia se pierde.

## Idioma

En el título, **IZQUIERDA / DERECHA** (o un clic en el nombre) cambian entre ENGLISH, ESPAÑOL y FRANÇAIS. En una colonia está la
fila **IDIOMA** del menú START. Se guarda en la tarjeta de memoria junto con los demás ajustes; sin tarjeta, vale para la sesión.
Cómo funcionan los textos, las letras con acento (UTF-8) y cómo añadir un idioma: sección *Languages* de [README.md](README.md).
