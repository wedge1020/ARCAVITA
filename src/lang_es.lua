-- Arcavita: the words in Spanish (neutral, Latin-American friendly). The same names and table lengths as lang_load_en
-- in text.lua (tools/langcheck.py checks that and the size of every string against its box); read the notes there.
-- Words: núcleo (hub), pasillo (corridor), cúpula (dome), hábitat, taller (workshop), mercado, Nivel (Tier), colonos.
-- Thousands are written with a dot (12.345) and decimals with a comma (1,9 s). The source is UTF-8.

function lang_load_es()
    NUM_SEP = "."
    TXT_DEC = ","
    TXT_CR_MO = " cr/mes"
    TXT_CR_YR = " cr/año"                                     -- (in SURVIVE, where the books are settled once a year)

    -- -------------------------------------------------------- tools and buildings
    TOOL_NAME = { "DEMOLER", "PASILLO", "ZONA HÁBITAT", "ZONA TALLERES", "ZONA MERCADO",
                  "", "", "CLÍNICA", "PUESTO GUARDIA", "BASE REPARACIÓN", "JARDÍN", "TORRETA", "PILÓN ESCUDO",
                  "BATERÍA MISILES", "TORRE ANTIAÉREA", "BOBINA TESLA",
                  "CAÑÓN DE RIEL", "MINA", "BALIZA" }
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
                  "Emite pulsos que frenan todo lo que ronda el borde.",
                  "Un disparo que atraviesa todo lo que hay en línea.",
                  "Fuera de la cúpula: estalla bajo los atacantes.",
                  "Fuera de la cúpula: atrae a los atacantes de tierra." }

    TYPE_NAME = { "VACÍO", "PASILLO", "HÁBITAT", "TALLER", "MERCADO", "", "", "CLÍNICA",
                  "PUESTO GUARDIA", "BASE REPARACIÓN", "JARDÍN", "TORRETA", "PILÓN ESCUDO", "NÚCLEO", "ESCOMBROS",
                  "BATERÍA MISILES", "TORRE ANTIAÉREA", "BOBINA TESLA", "CAÑÓN DE RIEL" }
    LEVEL_NAME = { "parcela zonificada", "baja densidad", "densidad media", "alta densidad" }

    TXT_TIER = { "", " Nivel 2", " Nivel 3" }
    TXT_TIER_SHORT = { "Nivel 1", "Nivel 2", "Nivel 3" }
    TYPE_LVL_NAME = {
        false, false, false, false, false, false, false,
        { "CLÍNICA", "HOSPITAL", "CENTRO MÉDICO" },
        false, false,
        { "JARDÍN", "PLAZA", "GRAN PLAZA" },
        false, false, false, false, false, false, false, false }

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
               { "alc. 150, daño 5, frena", "alc. 170, daño 8, frena" },
               { "alcance 410, daño 60, 2,7 s", "alcance 440, daño 85, 2,2 s" } }

    DEF_NAME = { "Rayo", "Misil", "Antiaéreo", "Pulso" }

    -- -------------------------------------------------------- the build tree
    TXT_UNLOCKED = "DESBLOQUEADO: "
    UNLOCK_NAME = { "MEJORAS NIVEL 2", "MEJORAS NIVEL 3", "BATERÍA MISILES", "TORRE ANTIAÉREA", "BOBINA TESLA", "CAÑÓN DE RIEL" }

    TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                 "1.000 col. + REPARACIÓN", "250 col. + TORRETA", "3.000 col. + PILÓN ESCUDO", "2.000 col. + MISILES" }
    TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                      "1.000 colonos y una BASE REPARACIÓN", "250 colonos y una TORRETA", "3.000 colonos y un PILÓN ESCUDO", "2.000 colonos y una BATERÍA MISILES" }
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
    TXT_OUTSIDE = { "Eso está fuera de la cúpula. Amplíala desde el menú START.",
                    "Eso está fuera de la cúpula. Amplíala desde las opciones, M.",
                    "Eso está fuera de la cúpula. Amplíala desde el botón MENÚ." }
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
    TXT_NEED_ISO = { "Cambia a la vista isométrica (X + ABAJO) para girar.",
                     "Cambia a la vista isométrica (V) para girar.",
                     "Cambia a la vista isométrica (VISTA) para girar." }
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
                  "¡TERREMOTO! ¡Hay incendios por toda la colonia!", "¡TEMBLOR! ¡Bolsas de gas se liberan en la colonia!", 
                     "¡TEMBLOR! ¡Las raíces rompen el suelo!" }
    MSG_METEOR = "¡LLUVIA DE METEOROS en camino! ¡Escudo al máximo!"
    MSG_ERUPT = "¡ERUPCIÓN! ¡Llueven bombas de lava sobre la cúpula!"
    MSG_PIRATE = "¡ASALTO PIRATA! ¡Naves hostiles se acercan al anillo!"
    MSG_WORMS = "¡GUSANOS DE MAGMA excavan hacia la cúpula!"
    MSG_CAVEIN = "¡DERRUMBE! ¡Caen rocas sobre la cúpula!"
    MSG_CRAWL = "¡REPTANTES trepan por las paredes de la caverna!"
    MSG_GAS = "¡FUGA DE GAS! ¡Esporas tóxicas se filtran por la colonia!"
    MSG_BURRS = "¡LLUVIA DE ABROJOS! ¡Semillas con púas caen sobre la cúpula!"
    MSG_TRAPS = "¡ATRAPAMOSCAS! ¡Las plantas han sacado las raíces y vienen hacia aquí!"
    MSG_VINES = "¡LIANAS ESTRANGULADORAS avanzan bajo tierra hacia la cúpula!"
    MSG_BLOOM = "¡BROTE! ¡Los hongos crecen dentro de la colonia: hay que cortarlos ya!"
    TXT_VINE = "Liana estranguladora"
    MSG_FLARE_SOFT = "¡LLAMARADA SOLAR! El escudo absorbió lo peor."
    MSG_FLARE_HARD = "¡LLAMARADA SOLAR! Energía solar a la mitad por 4 meses."
    MSG_FLARE_OVER = "Fin de la llamarada. Los paneles vuelven a plena potencia."
    MSG_FIRE = { "Una tubería reventó: ¡inundación en la colonia!", "¡Se declaró un incendio industrial!",
                 "¡Se declaró un incendio industrial!", "¡Una bolsa de gas estalló en los talleres!", 
                     "¡Algo ha echado raíces en los talleres!" }
    MSG_THREAT_OVER = "Amenaza superada. Revisa los daños."

    TXT_I_OUT = "FUERA DE LA CÚPULA"
    TXT_I_OUT2 = "Amplía la cúpula y construye."
    TXT_I_NEXT = "Ampliación: "
    TXT_DMG = { "¡INUNDACIÓN!", "¡EN LLAMAS!", "¡EN LLAMAS!", "¡GAS TÓXICO!", "¡INVADIDO POR MALEZA!" }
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
    HINT_OUTSIDE = { "Fuera de la cúpula: amplíala desde el menú START",
                     "Fuera de la cúpula: amplíala desde las opciones, M",
                     "Fuera de la cúpula: amplíala desde el botón MENÚ" }
    HINT_BUSY = "Ocupado: demuélelo primero (herramienta 1)"
    HINT_SELECT = "Ctrl+clic construye   (MENÚ > CLIC RATÓN: CONSTRUYE lo hace)"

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
    TXT_SLOT_EMPTY = "- vacía -"
    TXT_POP = "pob. "

    EV_NAME = { "LEVIATÁN", "TERREMOTO", "LLUVIA DE METEOROS", "ASALTO PIRATA",
                "LLAMARADA SOLAR", "ERUPCIÓN", "GUSANOS DE MAGMA", "INCENDIO",
                "DERRUMBE", "REPTANTES", "FUGA DE GAS", 
                     "LLUVIA DE ABROJOS", "ATRAPAMOSCAS", "LIANAS", "BROTE" }

    -- -------------------------------------------------------- the five sites
    BIOME_NAME   = { "FOSA ABISAL", "ÓRBITA ALTA", "LUNA DE BRASAS", "GRAN SIMA", "SELVA VERDE" }
    BIOME_SHORT  = { "ABISAL", "ÓRBITA", "BRASAS", "SIMA", "SELVA" }
    BIOME_DOME   = { "CÚPULA BURBUJA", "ANILLO ESCUDO", "CÚPULA TÉRMICA", "CÚPULA CAVERNA", "CÚPULA INVERNADERO" }
    BIOME_DESC1  = { "Una burbuja de presión en el fondo marino, a 3 km.",
                     "Un anillo orbital sostenido por un campo de fuerza.",
                     "Una cúpula refrigerada en una luna de roca fundida.",
                     "Una bóveda de cristal en una sima de roca incandescente.", 
                     "Un jardín de cristal en un mundo verde, parecido al nuestro." }
    BIOME_DESC2  = { "Las tomas térmicas dan mucha energía. Los nódulos, poco aire.",
                     "Paneles solares débiles pero limpios. Ojo con las llamaradas.",
                     "Plantas geotérmicas calientes y sucias. El aire escasea.",
                     "Captadores de cristal limpios pero débiles. Sobran esporas.", 
                     "Viento limpio y aire de sobra. Pero aquí todo crece." }
    BIOME_THREAT = { "Amenazas: leviatanes, terremotos, brechas en el casco.",
                     "Amenazas: lluvias de meteoros, piratas, llamaradas solares.",
                     "Amenazas: erupciones, gusanos de magma, terremotos.",
                     "Amenazas: derrumbes, reptantes, fugas de gas, temblores.", 
                     "Amenazas: abrojos, atrapamoscas, lianas y brotes." }
    POWER_NAME = { "TOMA TÉRMICA", "PANEL SOLAR", "PLANTA GEOTÉRMICA", "CAPTADOR CRISTAL", "AEROGENERADOR" }
    AIR_NAME   = { "CAMPO NÓDULOS", "HIDROPONÍA", "EXTRACTOR DE O2", "PULMÓN ESPORAS", "FILTRO DE POLEN" }
    AIR_DESC   = { "Nódulos metálicos separan el agua en oxígeno oscuro.",
                   "Cultivos bajo cristal convierten la luz en aire.",
                   "Extrae oxígeno de la roca lunar: escaso y caliente.",
                   "Un hongo luminoso exhala aire en la caverna.", 
                     "Toma el aire bueno y deja fuera las esporas." }

    -- -------------------------------------------------------- title, site and game over screens
    TXT_TAGLINE = "UNA COLONIA BAJO LA CÚPULA"
    TXT_T_ITEMS = { "NUEVA COLONIA", "CONTINUAR", "TUTORIAL", "CÓMO JUGAR" }
    TXT_S_CHOOSE = "ELIGE UN LUGAR"
    -- one or two players (players.lua): the title's third row and the screen it opens (the boxes are 206 pixels wide)
    TXT_T_PL = { "1 JUGADOR", "2 JUGADORES" }                               -- BIOS font: 20 characters
    TXT_P_TITLE = "¿CUÁNTOS JUGADORES?"
    TXT_P_DESC = { "Un cursor: lo mueven el mando, el teclado y el ratón.",
                   "Dos cursores, una colonia, una pantalla." }
    TXT_P_PRESS = "pulsa A, Intro o haz clic"
    TXT_P_DEV = { "MANDO 1", "MANDO 2", "TECLADO + RATÓN" }
    TXT_P_KEYS = { { "A elegir   B volver   ARRIBA/ABAJO jugadores",
                     "Enter elegir   Retroceso volver   ARRIBA/ABAJO jugadores",
                     "Clic elegir   Clic derecho volver" },
                   { "Cada jugador: pulsa un botón de lo que vayas a usar   B repetir",
                     "Cada jugador: pulsa un botón de tu mando   Retroceso repetir",
                     "Cada jugador: pulsa un botón de tu mando   Clic der. repetir" },
                   { "A listo   B repetir",
                     "Enter listo   Retroceso repetir",
                     "Clic listo   Clic derecho repetir" } }
    TXT_PL_STOP = "No es posible alejarse más con este zoom: hay que alejar la vista antes."
    TXT_PL_MAX = "No es posible alejarse más: el otro cursor saldría de la pantalla."
    TXT_PL_FAR = "Los cursores están demasiado lejos para eso: hay que acercarlos antes."
    TXT_S_KEYS = { "A iniciar   B volver   IZQ/DER lugar   ARRIBA/ABAJO modo",
                   "Enter iniciar  Retroceso volver  IZQ/DER lugar  ARR/ABA modo",
                   "Clic: iniciar  Modo: elegir  Lados: lugar  Clic der.: volver" }
    TXT_L_TITLE = "COLONIA PERDIDA"
    TXT_L_1 = "La colonia quebró y fue abandonada."
    TXT_L_SURV_A = "Sobrevivió "
    TXT_L_SURV_B = " años, "
    TXT_L_SURV_C = " meses."
    TXT_L_PEAK = "Población máxima "
    TXT_L_PRESS = { "A: título",
                    "Enter: título",
                    "Clic: título" }

    -- -------------------------------------------------------- the modes, and DEFEND (defend.lua)
    MODE_NAME = { "CONSTRUIR", "DEFENDER", "SOBREVIVIR" }
    MODE_DIFF = { "fácil", "medio", "difícil" }
    MODE_DESC = { "Funda una colonia, constrúyela y dirígela a tu ritmo.",
                  "La colonia se dirige sola. Tú resistes, oleada tras oleada.", "Tu propia colonia, bajo las oleadas de DEFENDER." }
    TXT_S_MODE = "MODO DE JUEGO"
    DEF_THREAT = { "Amenazas: peces navaja, calamares, cangrejos y el KRAKEN.",
                   "Amenazas: drones, piratas, meteoros y el ACORAZADO.",
                   "Amenazas: avispas, gusanos, lava, gólems y el TITÁN.",
                   "Amenazas: reptadores, murciélagos, rocas y la REINA.", 
                     "Amenazas: moscas espina, setas, tocones y la MADRE RAÍZ." }
    BOSS_NAME = { "El KRAKEN", "El ACORAZADO", "El TITÁN DE MAGMA", "La REINA DE LA CRÍA", "La MADRE RAÍZ" }
    TXT_D_WELCOME = ". Pon TORRETAS junto al borde, donde señalan las flechas."
    TXT_V_WELCOME = ". Tres minutos hasta la primera oleada: levanta la colonia."
    TXT_V_BROKE = "La caja está vacía y hay gastos sin pagar. Sube impuestos o recorta gastos."
    TXT_V_NOGUNS = "¡Aún no hay cañones! La primera oleada llega en medio minuto."
    TXT_D_WAVE = "OLEADA "
    TXT_D_IN = " en "
    TXT_D_LEFT = "   quedan "
    TXT_D_COMES = ": ¡ya vienen!"
    TXT_D_BOSS = " con un comandante: "
    TXT_D_BEATEN = " superada. Recompensa "
    TXT_D_EARLY = " adelantada. Bonificación "
    TXT_D_HERE = "La oleada ya está aquí."
    TXT_D_HIT = "¡El escudo ha caído y el NÚCLEO recibe daños!"
    TXT_D_GROWN = " ampliado: el borde está más lejos y la colonia crece detrás."
    TXT_D_CALL = "LLAMAR A LA OLEADA"
    TXT_D_MENU = "DEFENSAS"
    TXT_D_SELL = "VENDER"
    TXT_D_SELL_DESC = "Retira algo tuyo por la mitad de su precio."
    TXT_D_HALF = "mitad del precio"
    TXT_D_SOLD = "Vendido por "
    TXT_D_OWN = "Eso es de la colonia: ella misma se ocupa."
    TXT_D_INSIDE = "Esto va dentro de la cúpula."
    TXT_D_OUT = "Esto va fuera de la cúpula, en el camino hacia ella."
    TXT_D_TAKEN = "Ya hay una aquí."
    TXT_D_FULL = "No puede haber más de estas: mejora las que hay."
    TXT_D_GRANT = "Subvención "
    TXT_D_PER_MONTH = " al mes"
    TXT_D_CORE = "Núcleo "
    TXT_D_I_KILLS = "   Destruidos "
    TXT_D_I_GUNS = "Armas "
    TXT_I_DOME2 = "   Radio "
    TXT_D_BEST = "Récord: oleada "
    TXT_D_L_1 = "El núcleo ha fallado y la cúpula se ha perdido."
    TXT_D_E_WAVES = "Oleadas superadas "
    TXT_D_E_KILLS = "   Destruidos "
    TXT_D_W_TITLE = "LUGAR SEGURO"
    TXT_D_W_1 = "Veinte oleadas superadas: la colonia está a salvo."
    TXT_D_W_KEYS = { "A: seguir sin fin   B: título",
                     "Enter: seguir sin fin   Retroceso: título",
                     "Clic: seguir sin fin   Clic derecho: título" }
    TXT_D_ENDLESS = "Las oleadas siguen, cada vez más fuertes. ¿Cuánto aguantarás?"
    HINT_D = { "A construir   X defensas   Y+A oleada   START opciones",
               "Enter construir   U mejorar   X defensas   N oleada   M opciones",
               "Clic construir   Mayús+clic mejorar   Clic en el cartel: oleada" }

    -- -------------------------------------------------------- the interactive tutorial (tutorial.lua)
    TXT_M_TUTOR = "TUTORIAL..."
    TXT_TU_MTITLE = "TUTORIAL"
    TXT_TU_SKIP = "SALTAR ESTA LECCIÓN"
    TXT_TU_END = "TERMINAR Y CONSERVAR LA COLONIA"
    TXT_TU_NEXT = { "A: seguir", "Enter: seguir", "Clic aquí: seguir" }
    TXT_TU_DONE = "¡HECHO!"
    TXT_TU_TOOL = "Primero elige: "
    TXT_TU_PAUSED = "EN PAUSA: sube la velocidad"
    TXT_TU_GRANT = "El fondo de la colonia te envía más créditos."
    TXT_TU_BYE = "El tutorial ha terminado: la colonia es tuya."
    TXT_TU_PICK = { "ARRIBA / ABAJO hasta la herramienta marcada y A. B cierra el menú.",
                    "Arriba / Abajo hasta la herramienta marcada y Enter (o su tecla). Retroceso cierra.",
                    "Haz clic en la herramienta marcada. Un clic derecho cierra el menú." }
    TXT_TU_ROW = { "ARRIBA / ABAJO hasta la fila marcada, IZQ / DER la cambian. B cierra el menú.",
                   "Arriba / Abajo hasta la fila marcada, Izq / Der la cambian. Retroceso cierra el menú.",
                   "Clic en la mitad derecha o izquierda de la fila marcada. Un clic derecho cierra el menú." }
    TU_TITLE = { "BIENVENIDA", "EL CURSOR", "PASILLOS", "ENERGÍA", "AIRE",
                 "VIVIENDAS", "TRABAJO", "COMERCIO", "TIEMPO", "CRECIMIENTO",
                 "INFORMACIÓN", "CAPAS", "GIRO Y ZOOM", "LAS DOS VISTAS", "SERVICIOS", "MEJORAS",
                 "DINERO", "DEFENSA", "BAJO ATAQUE", "LIMPIEZA", "¡BIEN HECHO!" }
    TU_GOAL  = { "", "En la casilla verde", "Pasillos nuevos", "Plantas de energía", "Plantas de aire",
                 "Parcelas enlazadas", "Parcelas enlazadas", "Parcelas enlazadas", "Velocidad NORMAL", "Colonos",
                 "Abiertos y cerrados", "Capas vistas", "Girada y ampliada", "Cenital y de vuelta", "Clínicas enlazadas", "Plantas mejoradas",
                 "Impuestos cambiados", "Torretas enlazadas", "Amenaza superada", "Escombros quitados", "" }
    TU_TEXT = {
        "Esta es tu colonia: un núcleo bajo una cúpula en el fondo del mar. La barra marcada arriba muestra fecha, créditos, colonos, ánimo, energía, aire y el escudo de la cúpula.",
        "Todo ocurre en la casilla bajo el cursor brillante. Las direcciones siguen los rombos: la brújula, abajo a la izquierda, indica adónde va cada una.",
        "Los pasillos llevan energía, aire y gente desde el núcleo. Un edificio solo funciona si toca un pasillo enlazado con él. Alarga la calle por las casillas verdes.",
        "Casi todo necesita energía, y una TOMA TÉRMICA da de sobra. Ponla en la casilla verde o en otra libre que toque un pasillo enlazado.",
        "La gente necesita aire: un CAMPO NÓDULOS basta para 120 personas. El menú de construcción lista cada herramienta con su precio y su mantenimiento mensual.",
        "Tú no construyes casas: marcas zonas, y la gente edifica sola si hay demanda, energía, aire y un buen lugar. Zonifica viviendas a lo largo de la calle.",
        "Los colonos necesitan empleo. Los TALLERES lo dan, pero contaminan a su alrededor: ponlos lejos de las viviendas, en el otro extremo de la calle.",
        "Los MERCADOS son tiendas y oficinas: dan más empleo y los colonos los piden. Viviendas, talleres y mercados se necesitan: el equilibrio hace crecer.",
        "El tiempo se detiene con un menú abierto. Fuera de él tú mandas: PAUSA, LENTA, NORMAL o RÁPIDA. Lo indican las flechas marcadas. Ponla en NORMAL o más.",
        "Mira cómo se llenan las parcelas. Las barras marcadas son la demanda de hábitat, talleres y mercados: arriba falta, abajo sobra. Zonifica lo que esté alto.",
        "Los paneles de info explican la casilla del cursor (¿está enlazada?, ¿cuánto vale el suelo?) y dan el informe de la colonia: empleo, energía, aire, ingresos.",
        "Las capas colorean el mapa: la red (lo enlazado al núcleo), servicios, contaminación, valor del suelo y defensa (el alcance de tus armas).",
        "Los edificios altos tapan lo que hay detrás: gira la vista. La colonia gira alrededor de su torre central y el cursor conserva su lugar en la pantalla. Aléjate para verla entera.",
        "Desde arriba ningún edificio tapa a otro y cada casilla es un cuadrado: ideal para trazar calles. El cursor conserva su lugar junto a la torre central, y al volver estás en la misma casilla.",
        "Clínicas, puestos de guardia y jardines suben el valor del suelo y el ánimo cercanos, y solo el buen suelo da edificios altos. Cuestan mantenimiento.",
        "Más colonos necesitan más aire. Casi todo edificio tiene tres niveles, con más producción o alcance: el 2 da un 50% más de aire. Llega con 500 colonos; aquí ya lo tienes.",
        "Los impuestos pagan el mantenimiento. La línea fina bajo los créditos es el balance del mes: verde a la derecha, ganas; roja a la izquierda, pierdes. Muchos impuestos ahuyentan.",
        "El mar no está vacío. Una TORRETA dispara sola a lo que entra en su alcance; necesita energía y un pasillo. Los PILONES DE ESCUDO refuerzan la cúpula.",
        "Un leviatán joven ha visto las luces. El escudo (marcado) recibe los golpes mientras aguanta. ALERTA parpadea arriba y flechas rojas señalan lo que queda fuera.",
        "Ataques, fuegos e inundaciones dejan escombros. DEMOLER los quita, o cualquier edificio, por 5 cr. Una BASE REPARACIÓN apaga fuegos y achica agua antes.",
        "Ya sabes lo necesario. La colonia es tuya: guárdala y amplía la cúpula desde el menú de opciones. CÓMO JUGAR, en el título, cuenta el resto.",
    }
    TU_DO = {
        { "START > TUTORIAL... salta una lección o termina el tutorial.",
          "M > TUTORIAL... salta una lección o termina el tutorial.",
          "MENÚ > TUTORIAL... salta una lección o termina el tutorial." },
        { "Cruceta: ve a la casilla verde. Con B pulsada avanzas de 4 en 4.",
          "Flechas o WASD: ve a la casilla verde. Con Mayús avanzas de 4 en 4.",
          "Apunta a la casilla verde: el cursor sigue al puntero." },
        { "Con la herramienta PASILLO (marcada abajo), mantén A y pulsa DERECHA para pintar, a lo largo de la calle.",
          "Con la herramienta PASILLO (marcada abajo), mantén Enter y la flecha derecha para pintar, a lo largo de la calle.",
          "Con la herramienta PASILLO (marcada abajo), mantén el botón izquierdo y arrastra, a lo largo de la calle." },
        { "L / R: herramienta anterior y siguiente. Elige la marcada y construye con A.",
          "Q / E: herramienta anterior y siguiente (o la tecla 6). Elige la marcada y construye con Enter.",
          "Haz clic en la herramienta marcada de la barra inferior y luego en la casilla." },
        { "Toca X para abrir el menú, elige CAMPO NÓDULOS y constrúyelo.",
          "X abre el menú: elige CAMPO NÓDULOS y constrúyelo.",
          "OBRAS, a la derecha, abre el menú: elige CAMPO NÓDULOS y constrúyelo." },
        { "Elige ZONA HÁBITAT (L / R o X), mantén A y muévete para pintar.",
          "Elige ZONA HÁBITAT (tecla 3), mantén Enter y muévete para pintar.",
          "Haz clic en ZONA HÁBITAT, mantén el botón izquierdo y arrastra." },
        { "Elige ZONA TALLERES (L / R o X) y pinta las casillas verdes.",
          "Elige ZONA TALLERES (tecla 4) y pinta las casillas verdes.",
          "Haz clic en ZONA TALLERES y pinta las casillas verdes." },
        { "Elige ZONA MERCADO (L / R o X) y pinta las casillas verdes.",
          "Elige ZONA MERCADO (tecla 5) y pinta las casillas verdes.",
          "Haz clic en ZONA MERCADO y pinta las casillas verdes." },
        { "START abre las opciones. En VELOCIDAD pulsa DERECHA; B cierra el menú.",
          "La tecla del punto acelera, la coma frena y P pausa. (VELOCIDAD está también en las opciones, M.)",
          "Haz clic en las flechas marcadas: cada clic sube un paso." },
        { "Puedes seguir construyendo mientras esperas.",
          "Puedes seguir construyendo mientras esperas.",
          "Puedes seguir construyendo mientras esperas." },
        { "Toca B para abrirlos, mira a tu alrededor y toca B para cerrarlos.",
          "Pulsa I para abrirlos, mira a tu alrededor y pulsa I para cerrarlos.",
          "Clic derecho para abrirlos, mira a tu alrededor y clic derecho para cerrarlos." },
        { "Toca Y para recorrerlas todas hasta volver al mapa normal.",
          "Pulsa O para recorrerlas todas hasta volver al mapa normal.",
          "Haz clic en CAPAS, a la derecha, para recorrerlas todas hasta volver al mapa normal." },
        { "Mantén X y pulsa L / R para girar. Mantén Y y pulsa ARRIBA / ABAJO para el zoom.",
          "Z / C giran la vista, R / F acercan y alejan.",
          "GIRO < > y ZOOM + - están a la derecha. Arrastra con el botón derecho para desplazar el mapa." },
        { "Mantén X y pulsa ARRIBA para la vista cenital; luego mantén X y pulsa ABAJO para volver.",
          "Pulsa V para la vista cenital y otra vez V para volver.",
          "Haz clic en VISTA, a la derecha, para la vista cenital, y otra vez para volver." },
        { "Construye una CLÍNICA cerca de las viviendas (L / R o X).",
          "Construye una CLÍNICA cerca de las viviendas (tecla 8).",
          "Construye una CLÍNICA cerca de las viviendas." },
        { "Elige CAMPO NÓDULOS, ve al tuyo (brilla en amarillo) y pulsa A.",
          "Ve a tu CAMPO NÓDULOS (brilla en amarillo) y pulsa U: vale con cualquier herramienta.",
          "Haz clic en la herramienta CAMPO NÓDULOS y luego en el tuyo (brilla en amarillo)." },
        { "START abre las opciones. En IMPUESTOS pulsa IZQUIERDA o DERECHA; luego B.",
          "M abre las opciones. En IMPUESTOS pulsa izquierda o derecha; luego Retroceso.",
          "MENÚ abre las opciones. Clic en la mitad izquierda o derecha de IMPUESTOS; clic derecho para cerrar." },
        { "Construye una TORRETA (L / R o X para elegirla).",
          "Construye una TORRETA (la tecla = la elige).",
          "Construye una TORRETA." },
        { "Sigue cuando quieras y observa tu torreta.",
          "Sigue cuando quieras y observa tu torreta.",
          "Sigue cuando quieras y observa tu torreta." },
        { "Elige DEMOLER, la primera herramienta, y pulsa A en la casilla verde.",
          "Elige DEMOLER (tecla 1) y pulsa Enter en la casilla verde.",
          "Haz clic en DEMOLER, la primera herramienta, y luego en la casilla verde." },
        { "Si una barra de arriba baja, construye más plantas. Desde ahora los desastres llegan solos. ¡Buena suerte!",
          "Si una barra de arriba baja, construye más plantas. Desde ahora los desastres llegan solos. ¡Buena suerte!",
          "Si una barra de arriba baja, construye más plantas. Desde ahora los desastres llegan solos. ¡Buena suerte!" },
    }

    -- -------------------------------------------------------- help
    HELP_TITLE = { "CÓMO JUGAR", "LEER LA PANTALLA", "EL ÁRBOL DE CONSTRUCCIÓN", "MODO DEFENDER", "MODO SOBREVIVIR", "MANDO", "TECLADO", "RATÓN", "DOS JUGADORES" }
    HELP_LH = { 14, 14, 13, 13, 13, 14, 14, 13, 14 }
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
            "La colonia se construye y se dirige sola. Tú colocas sus armas con tus propios créditos: una subvención al mes (mayor con más colonos), un botín por atacante y una recompensa por oleada. Supera veinte oleadas para asegurar el lugar y sigue hasta donde puedas.",
            "#LAS OLEADAS",
            "El cartel de arriba dice qué viene y cuándo, y las flechas del suelo, por dónde. Cada quinta oleada tiene un comandante. Adelanta una oleada para ganar una bonificación: Y+A, la tecla N o un clic en el cartel. Las oleadas desbloquean defensas y mejoras.",
            "#EL NÚCLEO",
            "El escudo recibe primero los golpes. Cuando cae, arden edificios y baja el NÚCLEO (arriba a la derecha). A cero se pierde la cúpula. Cada oleada superada lo repara un poco, y un PILÓN refuerza el escudo.",
            "#NUEVAS DEFENSAS",
            "CAÑÓN DE RIEL|Lento y caro. Su disparo atraviesa toda la línea.",
            "MINA|Fuera de la cúpula. Estalla bajo el primer atacante.",
            "BALIZA|Fuera de la cúpula. Los de tierra se paran a derribarla.",
            "VENDER|Devuelve la mitad de lo que costó algo tuyo.",
        },
        {
            "Tu propia colonia bajo las oleadas de DEFENDER, con las reglas de ambos.",
            "#LA CIUDAD: COMO EN CONSTRUIR",
            "Tiendes los pasillos, zonificas, fijas los impuestos, pagas los servicios y amplías la cúpula. Impuestos y gastos son los de CONSTRUIR, pero una vez al año, no cada mes. Incendios, brechas y escasez son cosa tuya.",
            "#LOS CAÑONES: COMO EN DEFENDER",
            "Cañones, pilares de escudo y bases de reparación no tienen gasto mensual ni necesitan pasillo, solo energía. Caben 60 cañones. Se desbloquean con los colonos. Minas y balizas van fuera de la cúpula; DEMOLER las recupera a mitad de precio.",
            "#EL RELOJ",
            "La primera oleada llega a los tres minutos; las siguientes, cada vez más seguidas. Puedes llamarla antes (Y + A, N, menú START): los segundos ahorrados se pagan.",
            "#EL FINAL",
            "La colonia se pierde si falla el núcleo, nunca por deudas. Veinte oleadas superadas aseguran el lugar. Los desastres solo llegan si los llamas (menú START).",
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
            "1-9 0 - = \\ [ ] ;|Elegir la herramienta 1 a 16; ' / ` las 17 a 19 (SOBREVIVIR).",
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
        {
            "Dos personas, una colonia y una pantalla: se elige en el título (1 JUGADOR). Después cada jugador pulsa un botón en un mando (ranuras 1 y 2 del emulador) o en el teclado o el ratón, que juntos son de un solo jugador.",
            "#DE CADA UNO",
            "Un cursor con una etiqueta numerada, 1 o 2, y una herramienta: los mismos números están en la barra.",
            "#DE LOS DOS",
            "Los créditos, la vista, las capas y los paneles de información, que muestran la casilla de quien los pidió. Quien abre un menú lo maneja, y la colonia espera mientras tanto.",
            "#LA PANTALLA",
            "Los dos cursores siguen siempre en ella. La vista los acompaña; cuando no pueden separarse más, se detienen: aleja la vista (Y + ABAJO, F, ZOOM -) para continuar. Acercar la vista no es posible si los dos no caben.",
            "El tutorial es para un jugador. Una colonia guardada sirve para uno o para dos.",
        },
    }
    HELP_FOOT_FIRST = { "A página siguiente   B volver   IZQ DER páginas",
                        "Enter página siguiente   Retroceso volver   IZQ DER páginas",
                        "Clic página siguiente   Clic derecho volver" }
    HELP_FOOT_LAST = { "A o B volver   IZQ página anterior",
                       "Enter o Retroceso volver   IZQ página anterior",
                       "Clic volver" }
end
