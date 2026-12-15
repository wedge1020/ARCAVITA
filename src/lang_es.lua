-- Arcavita: the words in Spanish (neutral, Latin-American friendly). The same names and table lengths as lang_load_en
-- in text.lua (tools/langcheck.py checks that and the size of every string against its box); read the notes there.
-- Words: núcleo (hub), pasillo (corridor), cúpula (dome), hábitat, taller (workshop), mercado, Nivel (Tier), colonos.
-- Thousands are written with a dot (12.345) and decimals with a comma (1,9 s). The source is UTF-8.

function lang_load_es()
    NUM_SEP = "."
    TXT_DEC = ","
    TXT_CR_MO = " cr/mes"

    -- -------------------------------------------------------- tools and buildings
    TOOL_NAME = { "DEMOLER", "PASILLO", "ZONA HÁBITAT", "ZONA TALLERES", "ZONA MERCADO",
                  "", "", "CLÍNICA", "PUESTO GUARDIA", "BASE REPARACIÓN", "JARDÍN", "TORRETA", "PILÓN ESCUDO",
                  "BATERÍA MISILES", "TORRE ANTIAÉREA", "BOBINA TESLA" }
    TOOL_DESC = { "Quita un edificio o los escombros.",
                  "Enlaza edificios al núcleo; sin enlace no funcionan.",
                  "Hogares: crecen con empleo, aire, energía, servicios.",
                  "Empleo industrial. Contamina a sus vecinos.",
                  "Tiendas y oficinas. Necesitan residentes e industria.",
                  "Da energía a todo edificio conectado.",
                  "Produce aire respirable para los residentes.",
                  "Salud cercana: sube el valor del suelo y el ánimo.",
                  "Seguridad cercana: sube valor del suelo y ánimo.",
                  "Equipos que apagan fuegos y sellan brechas cercanas.",
                  "Zona verde: a los residentes les encanta vivir cerca.",
                  "Dispara a atacantes y escombros al alcance.",
                  "Refuerza el escudo de la cúpula y su recarga.",
                  "Misiles pesados, largo alcance: leviatanes y naves.",
                  "Fuego rápido: meteoros, rocas, rayos y reptantes.",
                  "Emite pulsos que frenan todo lo que ronda el borde." }

    TYPE_NAME = { "VACÍO", "PASILLO", "HÁBITAT", "TALLER", "MERCADO", "", "", "CLÍNICA",
                  "PUESTO GUARDIA", "BASE REPARACIÓN", "JARDÍN", "TORRETA", "PILÓN ESCUDO", "NÚCLEO", "ESCOMBROS",
                  "BATERÍA MISILES", "TORRE ANTIAÉREA", "BOBINA TESLA" }
    LEVEL_NAME = { "parcela zonificada", "baja densidad", "densidad media", "alta densidad" }

    TXT_TIER = { "", " Nivel 2", " Nivel 3" }
    TXT_TIER_SHORT = { "Nivel 1", "Nivel 2", "Nivel 3" }
    TYPE_LVL_NAME = {
        false, false, false, false, false, false, false,
        { "CLÍNICA", "HOSPITAL", "CENTRO MÉDICO" },
        false, false,
        { "JARDÍN", "PLAZA", "GRAN PLAZA" },
        false, false, false, false, false, false, false }

    UPG_FX = { false, false, false, false, false,
               { "+50% de producción", "+100% de producción" },
               { "+50% de producción", "+100% de producción" },
               { "radio 8", "radio 10" },
               { "radio 8", "radio 10" },
               { "radio 7", "radio 9, dos equipos" },
               { "radio 4", "radio 5" },
               { "alc. 230, ritmo +20%, daño 3", "alc. 260, ritmo +50%, daño 4" },
               { "+20 escudo, recarga rápida", "+40 escudo, recarga rápida" },
               false, false,
               { "alc. 380, daño 20, 1,9 s", "alc. 420, daño 28, 1,5 s" },
               { "alc. 150, ritmo +20%", "alc. 170, ritmo +50%" },
               { "alc. 150, daño 5, frena", "alc. 170, daño 8, frena" } }

    DEF_NAME = { "Rayo", "Misil", "Antiaéreo", "Pulso" }

    -- -------------------------------------------------------- the build tree
    TXT_UNLOCKED = "DESBLOQUEADO: "
    UNLOCK_NAME = { "MEJORAS NIVEL 2", "MEJORAS NIVEL 3", "BATERÍA MISILES", "TORRE ANTIAÉREA", "BOBINA TESLA" }

    TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                 "1.000 col. + REPARACIÓN", "250 col. + TORRETA", "3.000 col. + PILÓN ESCUDO" }
    TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                      "1.000 colonos y una BASE REPARACIÓN", "250 colonos y una TORRETA", "3.000 colonos y un PILÓN ESCUDO" }
    TXT_LOCKED_PRE = "Bloqueado: "
    TXT_LOCKED_IS = " requiere "
    LVL_REQ = { "500 col.", "2.000 col. + HOSPITAL" }
    LVL_REQ_LONG = { "500 colonos", "2.000 colonos y un HOSPITAL (clínica Nivel 2)" }
    TXT_UPG_LOCKED = ": mejoras bloqueadas, requiere "

    TXT_UPG_TO = "Mejorado a "
    TXT_UPG_MAX = "Mejora al máximo."
    TXT_UPG_NONE = "Eso no se puede mejorar."
    TXT_UPG_BROKEN = "Apaga primero el fuego."
    TXT_UPG_COST = "Créditos insuficientes: la mejora cuesta "
    TXT_UPG_HINT = "MEJORAR "
    TXT_UPG_INFO = "Mejora: "
    TXT_UPG_KEY = "  (A)"

    -- -------------------------------------------------------- messages
    TXT_BOUNTY = " fuera de combate. Recompensa "
    BOUNTY_NAME = { "", "", "Nave pirata", "Leviatán", "Gusano de magma", "", "", "" }
    TXT_OUTSIDE = "Eso está fuera de la cúpula. Amplíala desde el menú START."
    TXT_NO_CREDITS = "Créditos insuficientes."
    TXT_NO_CREDITS_FOR = "Créditos insuficientes para "
    TXT_DOME_COST = "Ampliar la cúpula cuesta "
    TXT_DOME_MAX = "La cúpula ya está al máximo."
    TXT_DOME_DONE = ": ampliación completa. Hay terreno nuevo para construir."
    TXT_HUB = "El núcleo es el corazón de la colonia: no se puede quitar."
    TXT_NO_CARD_SAVE = "Sin tarjeta de memoria: inserta una para guardar."
    TXT_NO_CARD_LOAD = "Sin tarjeta de memoria: inserta una para cargar."
    TXT_NO_CARD_TITLE = "Sin tarjeta de memoria: no se puede guardar el progreso."
    TXT_NO_CARD_MENU = "¡No hay tarjeta de memoria!"
    TXT_NEED_ISO = "Cambia a la vista isométrica (X + ABAJO) para girar."
    TXT_THREAT_FIRST = "Primero resuelve la amenaza actual."
    TXT_EXPAND = "AMPLIAR CÚPULA  "
    TXT_EXPAND_MAX = "AMPLIAR CÚPULA  (máximo)"
    TXT_LOCKED_NEEDS = "REQUIERE: "
    TXT_CONNECTED = "Conectado al núcleo"
    TXT_NOT_CONNECTED = "SIN CONEXIÓN: añade pasillos"
    TXT_RANGE = "Alcance "
    TXT_TILES = " cas.  Daño "
    TXT_RELOAD = "Recarga "
    TXT_LOCKED = "BLOQUEADO"
    TXT_UPG_MAXED = "NIVEL MÁXIMO"
    TXT_BONUS = " Bono "
    MILESTONE_MSG = { "¡El puesto avanzado crece: 500 colonos!", "¡Asentamiento: 2.000 colonos!",
                      "¡Poblado: 5.000 colonos!", "¡ARCOLOGÍA! 10.000 colonos la llaman hogar." }
    TXT_WELCOME = "Bienvenido a "
    TXT_WELCOME_B = ". Tiende pasillos y luego zonifica HÁBITAT."
    TXT_SAVED = "Colonia guardada en la ranura "
    TXT_LOADED = "Colonia cargada desde la ranura "
    TXT_DAMAGED = "Esa partida está dañada y no se puede cargar."

    TXT_AIR_SHORT = "¡FALTA AIRE! Construye más: "
    TXT_BROWNOUT = "Apagón: la demanda de energía supera la oferta."
    TXT_IN_DEBT = "La colonia está en deuda. Sube impuestos o recorta gastos."
    TXT_WAIT_HAB = "Hay colonos esperando: zonifica HÁBITAT junto a los pasillos."
    TXT_WAIT_WORK = "Los obreros necesitan empleo: zonifica TALLERES."
    TXT_WAIT_MKT = "Los residentes quieren tiendas: zonifica MERCADOS."

    MSG_LEVI = "¡LEVIATÁN acercándose a la cúpula! ¡Torretas al borde!"
    MSG_QUAKE = { "¡MAREMOTO! ¡Brechas en el casco inundan la cúpula!", "¡TERREMOTO! ¡Hay incendios por toda la colonia!",
                  "¡TERREMOTO! ¡Hay incendios por toda la colonia!", "¡TEMBLOR! ¡Bolsas de gas se liberan en la colonia!" }
    MSG_METEOR = "¡LLUVIA DE METEOROS en camino! ¡Escudo al máximo!"
    MSG_ERUPT = "¡ERUPCIÓN! ¡Llueven bombas de lava sobre la cúpula!"
    MSG_PIRATE = "¡ASALTO PIRATA! ¡Naves hostiles se acercan al anillo!"
    MSG_WORMS = "¡GUSANOS DE MAGMA excavan hacia la cúpula!"
    MSG_CAVEIN = "¡DERRUMBE! ¡Caen rocas sobre la cúpula!"
    MSG_CRAWL = "¡REPTANTES trepan por las paredes de la caverna!"
    MSG_GAS = "¡FUGA DE GAS! ¡Esporas tóxicas se filtran por la colonia!"
    MSG_FLARE_SOFT = "¡LLAMARADA SOLAR! El escudo absorbió lo peor."
    MSG_FLARE_HARD = "¡LLAMARADA SOLAR! Energía solar a la mitad por 4 meses."
    MSG_FLARE_OVER = "Fin de la llamarada. Los paneles vuelven a plena potencia."
    MSG_FIRE = { "Una tubería reventó: ¡inundación en la colonia!", "¡Se declaró un incendio industrial!",
                 "¡Se declaró un incendio industrial!", "¡Una bolsa de gas estalló en los talleres!" }
    MSG_THREAT_OVER = "Amenaza superada. Revisa los daños."

    TXT_I_OUT = "FUERA DE LA CÚPULA"
    TXT_I_OUT2 = "Amplía la cúpula y construye."
    TXT_I_NEXT = "Ampliación: "
    TXT_DMG = { "¡INUNDACIÓN!", "¡EN LLAMAS!", "¡EN LLAMAS!", "¡GAS TÓXICO!" }
    TXT_I_LAND = "Valor suelo "
    TXT_I_POLL = "  Contam. "
    TXT_I_HEALTH = "Salud "
    TXT_I_SAFETY = "  Seguridad "
    TXT_I_REPAIR = "Reparación "
    TXT_I_GARDEN = "  Jardín "
    TXT_I_REPORT = "INFORME DE LA COLONIA"
    TXT_I_RES = "Residentes "
    TXT_I_WORKERS = "  Obreros "
    TXT_I_JOBS = "Empleo: taller "
    TXT_I_SHOPS = " tienda "
    TXT_I_POWER = "Energía "
    TXT_I_AIR = "Aire "
    TXT_I_SHIELD = "Escudo "
    TXT_I_PYLONS = "  pilones "
    TXT_I_INCOME = "Ingreso "
    TXT_I_UPKEEP = "  gasto "
    TXT_I_TAX = "Impuesto "
    TXT_I_DOME = "%  Radio cúpula "
    TXT_I_DEM = { "Demanda H", " T", " M" }

    -- -------------------------------------------------------- the bar at the bottom
    HINT_PAD = "A construir   B info   X menú obra   START opciones"
    HINT_KBD = "Enter construir  U mejorar  I info  M opciones  Z C girar"
    HINT_MOUSE = "Clic construye  Mayús+clic mejora  Tab+mover desplaza  Clic der. info"
    HINT_UPG = { "A mejora este edificio", "Enter o U mejoran este edificio", "Clic mejora este edificio" }
    HINT_UPG_ANY = { "Elige su herramienta y pulsa A para mejorarlo", "U mejora este edificio", "Mayús+clic mejora este edificio" }
    HINT_OUTSIDE = "Fuera de la cúpula: amplíala desde el menú START"
    HINT_BUSY = "Ocupado: demuélelo primero (herramienta 1)"
    HINT_SELECT = "Ctrl+clic construye   (START > CLIC RATÓN: CONSTRUYE lo hace)"

    BTN_LABEL = { "MENÚ", "OBRAS", "INFO", "CAPAS", "VISTA", "PAUSA", "GIRO <", "GIRO >", "ZOOM +", "ZOOM -" }

    TXT_ZOOM = "ZOOM "
    ZM_NAME = { "1/2x", "3/4x", "1x", "5/4x", "3/2x" }

    TXT_ALERT = "ALERTA"
    TXT_OVERLAY = "CAPA: "
    OV_NAME = { "", "RED", "SERVICIOS", "CONTAMINACIÓN", "VALOR SUELO", "DEFENSA" }
    SPEED_NAME = { "PAUSA", "LENTA", "NORMAL", "RÁPIDA" }
    TXT_YEAR = "A"
    TXT_MONTH = "M"

    -- -------------------------------------------------------- the menus
    TXT_M_TITLE = "OPCIONES DE LA COLONIA"
    TXT_M_RESUME = "CONTINUAR"
    TXT_M_SPEED = "VELOCIDAD  "
    TXT_M_TAX = "IMPUESTOS  "
    TXT_M_DISASTERS = "DESASTRES..."
    TXT_M_SAVE = "GUARDAR COLONIA..."
    TXT_M_LOAD = "CARGAR COLONIA..."
    TXT_M_VIEW = "VISTA      "
    VIEW_NAME = { "ISO", "PLANTA" }
    TXT_MUSIC = "MÚSICA"
    TXT_SFX = "EFECTOS"
    TXT_CLICK = "CLIC RATÓN"
    CLICK_NAME = { "CONSTRUYE", "SELECCIONA" }
    DEV_LABEL = { "TEC./RATÓN  < AUTO >", "TEC./RATÓN  < AUTO > TEC", "TEC./RATÓN  < AUTO > RATÓN",
                  "TEC./RATÓN  < AUTO > TEC+RATÓN", "TEC./RATÓN  < OFF >" }
    TXT_M_LANG = "IDIOMA     "
    TXT_M_QUIT = "SALIR AL TÍTULO"
    TXT_M_BUILD = "CONSTRUIR"
    TXT_M_DISTITLE = "INVOCAR UN DESASTRE"
    TXT_M_BACK = "VOLVER"
    TXT_M_SAVET = "GUARDAR EN TARJETA DE MEMORIA"
    TXT_M_LOADT = "CARGAR DE TARJETA DE MEMORIA"
    TXT_SLOT = "RANURA "
    TXT_SLOT_EMPTY = "   - vacía -"
    TXT_POP = "pob. "

    EV_NAME = { "LEVIATÁN", "TERREMOTO", "LLUVIA DE METEOROS", "ASALTO PIRATA",
                "LLAMARADA SOLAR", "ERUPCIÓN", "GUSANOS DE MAGMA", "INCENDIO",
                "DERRUMBE", "REPTANTES", "FUGA DE GAS" }

    -- -------------------------------------------------------- the four sites
    BIOME_NAME   = { "FOSA ABISAL", "ÓRBITA ALTA", "LUNA DE BRASAS", "GRAN SIMA" }
    BIOME_SHORT  = { "ABISAL", "ÓRBITA", "BRASAS", "SIMA" }
    BIOME_DOME   = { "CÚPULA BURBUJA", "ANILLO ESCUDO", "CÚPULA TÉRMICA", "CÚPULA CAVERNA" }
    BIOME_DESC1  = { "Una burbuja de presión en el fondo marino, a 3 km.",
                     "Un anillo orbital sostenido por un campo de fuerza.",
                     "Una cúpula refrigerada en una luna de roca fundida.",
                     "Una bóveda de cristal en una sima de roca incandescente." }
    BIOME_DESC2  = { "Las tomas térmicas dan mucha energía. Los nódulos, poco aire.",
                     "Paneles solares débiles pero limpios. Ojo con las llamaradas.",
                     "Plantas geotérmicas calientes y sucias. El aire escasea.",
                     "Captadores de cristal limpios pero débiles. Sobran esporas." }
    BIOME_THREAT = { "Amenazas: leviatanes, terremotos, brechas en el casco.",
                     "Amenazas: lluvias de meteoros, piratas, llamaradas solares.",
                     "Amenazas: erupciones, gusanos de magma, terremotos.",
                     "Amenazas: derrumbes, reptantes, fugas de gas, temblores." }
    POWER_NAME = { "TOMA TÉRMICA", "PANEL SOLAR", "PLANTA GEOTÉRMICA", "CAPTADOR CRISTAL" }
    AIR_NAME   = { "CAMPO NÓDULOS", "HIDROPONÍA", "EXTRACTOR DE O2", "PULMÓN ESPORAS" }
    AIR_DESC   = { "Nódulos metálicos separan el agua en oxígeno oscuro.",
                   "Cultivos bajo cristal convierten la luz en aire.",
                   "Extrae oxígeno de la roca lunar: escaso y caliente.",
                   "Un hongo luminoso exhala aire en la caverna." }

    -- -------------------------------------------------------- title, site and game over screens
    TXT_TAGLINE = "UNA COLONIA BAJO EL CRISTAL"
    TXT_T_ITEMS = { "NUEVA COLONIA", "CONTINUAR", "CÓMO JUGAR" }
    TXT_S_CHOOSE = "ELIGE UN LUGAR"
    TXT_S_KEYS = "A iniciar   B volver   IZQ/DER elegir"
    TXT_L_TITLE = "COLONIA PERDIDA"
    TXT_L_1 = "La colonia quebró y fue abandonada."
    TXT_L_SURV_A = "Sobrevivió "
    TXT_L_SURV_B = " años, "
    TXT_L_SURV_C = " meses."
    TXT_L_PEAK = "Población máxima "
    TXT_L_PRESS = "Pulsa A"

    -- -------------------------------------------------------- help
    HELP_TITLE = { "CÓMO JUGAR", "LEER LA PANTALLA", "EL ÁRBOL DE CONSTRUCCIÓN", "MANDO", "TECLADO", "RATÓN" }
    HELP_LH = { 14, 14, 13, 14, 14, 13 }
    HELP_PAGE = {
        {
            "Construye una colonia dentro de la cúpula y mantenla con vida. Tiende PASILLOS desde el núcleo: un edificio solo funciona si toca un pasillo enlazado con el núcleo.",
            "Zonifica HÁBITAT (viviendas), TALLERES (empleo industrial) y MERCADOS (tiendas). Las zonas crecen solas mientras haya demanda: mira las barras H\194\160T\194\160M abajo a la derecha. Las viviendas necesitan aire y energía.",
            "Construye plantas de ENERGÍA y de AIRE. Clínicas, puestos de guardia y jardines suben el valor del suelo y el ánimo. Las bases de reparación apagan fuegos y sellan brechas. Torretas y pilones de escudo defienden la cúpula.",
            "Los impuestos pagan la colonia y cada servicio cuesta mantenimiento cada mes. Con doce meses de deuda, o una deuda de más de 8.000 cr, la colonia se pierde. Los hitos de 500, 2.000, 5.000 y 10.000 colonos dan una bonificación. Amplía la cúpula desde el menú START a medida que crezcas.",
            "El brillo de la cúpula muestra el escudo: se apaga cuando cae y los edificios reciben los golpes. En la vista ISO las flechas siguen los rombos (la brújula indica adónde va cada una): mantén una para recorrer una fila recta.",
        },
        {
            "#EL CURSOR",
            "La casilla bajo el cursor brilla. FRÍO (el color del lugar): aquí se puede usar la herramienta. AMARILLO: el edificio se puede mejorar ya, con su propia herramienta (A, un clic) o, con teclado, con U o Mayús+clic sea cual sea la herramienta; un precio que aún no puedes pagar sigue en amarillo. ROJO: aquí no se puede hacer nada, fuera de la cúpula o en una casilla ocupada. En la vista ISO el brillo queda bajo un edificio, solo se iluminan sus dos bordes delanteros y la columna de luz se alza detrás.",
            "#CRÉDITOS",
            "La línea fina bajo los créditos es el balance del mes pasado, impuestos menos mantenimiento: va a la derecha en verde si hay superávit y a la izquierda en rojo si hay déficit. Cuanto más larga y brillante, mayor es el balance frente al movimiento del mes; solo la marca central indica que quedaste en tablas.",
            "#LA BARRA INFERIOR",
            "Las herramientas, la que usas con su precio y mantenimiento, y luego los mensajes. Sin mensajes hay una pista breve para el dispositivo que usaste por última vez. Apunta a otra herramienta (ratón) para ver su nombre y precio.",
        },
        {
            "#MEJORAS",
            "Usa la herramienta propia de un edificio sobre él (A, un clic o Enter) para subirlo del Nivel 1 al Nivel 2 y al Nivel 3: más producción, alcance o potencia a cambio de un precio y de un mayor mantenimiento. Unas marcas en el edificio indican Nivel 2 y Nivel 3. La tecla U mejora lo que haya bajo el cursor, y también Mayús+clic. La casilla del cursor brilla en amarillo sobre un edificio mejorable.",
            "#DESBLOQUEOS",
            "Nivel 2|500 colonos",
            "Nivel 3|2.000 colonos y un HOSPITAL (clínica de Nivel 2)",
            "TORRE ANTIAÉREA|250 colonos y una TORRETA. Fuego rápido y poco alcance: destroza meteoros, rocas, rayos y reptantes.",
            "BATERÍA MISILES|1.000 colonos y una BASE REPARACIÓN. Lenta, de largo alcance y gran explosión: abate leviatanes, gusanos y piratas.",
            "BOBINA TESLA|3.000 colonos y un PILÓN ESCUDO. Emite pulsos que frenan todo lo cercano.",
            "Lo bloqueado se ve atenuado en el menú de construcción, con lo que pide; un mensaje anuncia cada desbloqueo.",
        },
        {
            "CRUCETA|Mueve el cursor una casilla; mantén para repetir. En la vista ISO la cruceta gira sobre los rombos: DERECHA va abajo-derecha, ABAJO abajo-izquierda, IZQUIERDA arriba-izquierda, ARRIBA arriba-derecha.",
            "A|Construye con la herramienta o mejora un edificio de su tipo. Mantén A y muévete para pintar pasillos y zonas.",
            "B|Toque: info e informe de la colonia. Mantén B al moverte: 4 casillas a la vez. También vuelve atrás en menús.",
            "L R|Herramienta anterior y siguiente (se saltan las bloqueadas).",
            "X|Toque: el menú de construcción. Mantén X y pulsa L o R para girar la vista ISO, ARRIBA para la vista cenital, ABAJO para ISO.",
            "Y|Toque: capas (red, servicios, contaminación, valor del suelo, defensa). Mantén Y y pulsa ARRIBA para acercar, ABAJO para alejar: 1/2x, 3/4x, 1x, 5/4x, 3/2x.",
            "START|Opciones: velocidad, impuestos, ampliar cúpula, desastres, guardar, cargar, vista, volumen, idioma.",
        },
        {
            "Teclado (un dispositivo v32kbd): en el emulador va en la ranura de Gamepad 3.",
            "",
            "FLECHAS WASD|Mover el cursor (Mayús: 4 casillas).",
            "ENTER ESPACIO|Construir, o mejorar un edificio de su tipo. Mantén para pintar.",
            "U|Mejorar lo que haya bajo el cursor, con cualquier herramienta.",
            "RETROCESO|Volver: cierra un menú o una lista.",
            "M|El menú de opciones de la colonia.",
            "B I|Paneles de info.     O: capa.     X: menú de construcción.",
            "R F|Acercar, alejar (1/2x, 3/4x, 1x, 5/4x, 3/2x).",
            "Q E|Herramienta anterior y siguiente.",
            "1-9 0 - = \\ [ ] ;|Elegir la herramienta 1 a 16 (las lista el menú de construcción).",
            "Z C|Girar la vista (también X + Q E).     V: ISO / PLANTA.",
            "P , .|Pausa, más lento, más rápido.     CTRL+S: guardado rápido.",
            "TAB|Con ratón: desplazar, o clic para zoom (ver RATÓN).",
        },
        {
            "Ratón (dispositivo v32mouse): en el emulador va en la ranura de Gamepad 4. Sus botones aparecen a la derecha al moverlo.",
            "",
            "PUNTERO|El cursor de casilla lo sigue, en ambas vistas.",
            "CLIC IZQ.|Construye, o mejora un edificio de su tipo; arrastra para pintar. También la barra de herramientas y los menús. START > CLIC RATÓN > SELECCIONA: un clic simple solo elige la casilla.",
            "CTRL+CLIC|Construye, y Ctrl+arrastrar pinta, en ambos modos.",
            "MAYÚS+CLIC|Mejora lo que hay bajo el puntero, con cualquier herramienta.",
            "TAB+MOVER|Con Tab pulsado, mover el puntero desplaza la vista.",
            "TAB+CLIC|Con Tab: clic izquierdo acerca, derecho aleja.",
            "CLIC DER.|Info; atrás en los menús. Arrastra con él, o empuja el puntero contra el borde de la pantalla, para desplazar el mapa.",
            "CLIC CENTRAL|Elige la herramienta del edificio bajo el puntero.",
            "BOTONES|MENÚ, OBRAS, INFO, CAPAS, VISTA, PAUSA, GIRO < > (vista ISO) y ZOOM + -.",
        },
    }
    HELP_FOOT_FIRST = "A página siguiente   B volver   IZQ DER páginas"
    HELP_FOOT_LAST = "A o B volver   IZQ página anterior"
end
