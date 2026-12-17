-- Arcavita: the words in French. The same names and table lengths as lang_load_en in text.lua (tools/langcheck.py
-- checks that and the size of every string against its box); read the notes there.
-- Words: noyau (hub), couloir (corridor), dôme, habitat, atelier (workshop), marché, Niveau (Tier), colons.
-- Thousands are written with a no-break space (12 345) and decimals with a comma (1,9 s); a no-break space also stands
-- before ! ? : ; as French typography wants (the source writes it as the two bytes \194\160, so that an editor cannot turn it into a plain space).
-- The source is UTF-8.

function lang_load_fr()
    NUM_SEP = "\194\160"
    TXT_DEC = ","
    TXT_CR_MO = " cr/mois"
    TXT_CR_YR = " cr/an"                                     -- (in SURVIVE, where the books are settled once a year)

    -- -------------------------------------------------------- tools and buildings
    TOOL_NAME = { "DÉMOLIR", "COULOIR", "ZONE HABITAT", "ZONE ATELIERS", "ZONE MARCHÉ",
                  "", "", "CLINIQUE", "POSTE DE GARDE", "BAIE RÉPARATION", "JARDIN", "TOURELLE", "PYLÔNE BOUCLIER",
                  "BATTERIE MISSILES", "TOUR ANTIAÉRIENNE", "BOBINE TESLA",
                  "CANON ÉLECTRIQUE", "MINE", "BALISE" }
    TOOL_DESC = { "Supprime un bâtiment ou des décombres.",
                  "Relie les bâtiments au noyau. Sinon, rien ne marche.",
                  "Logements. Demandent emplois, air, énergie, services.",
                  "Emplois industriels. Pollue ses voisins.",
                  "Commerces et bureaux. Il faut habitants et industrie.",
                  "Alimente en énergie tout bâtiment relié.",
                  "Produit de l'air respirable pour les habitants.",
                  "Santé proche\194\160: terrain et moral en hausse.",
                  "Sécurité proche\194\160: terrain et moral en hausse.",
                  "Des équipes éteignent feux et colmatent les brèches.",
                  "Verdure\194\160: les habitants adorent vivre à côté.",
                  "Tire sur les assaillants et les débris à portée.",
                  "Renforce le bouclier du dôme et sa recharge.",
                  "Missiles lourds à longue portée\194\160: léviathans, vers.",
                  "Tir rapide\194\160: météores, rochers, éclairs, rampants.",
                  "Pulse et ralentit tout ce qui approche du bord.",
                  "Un tir qui traverse tout ce qui est sur sa ligne.",
                  "Hors du dôme\194\160: explose sous les assaillants.",
                  "Hors du dôme\194\160: attire les assaillants au sol." }

    TYPE_NAME = { "VIDE", "COULOIR", "HABITAT", "ATELIER", "MARCHÉ", "", "", "CLINIQUE",
                  "POSTE DE GARDE", "BAIE RÉPARATION", "JARDIN", "TOURELLE", "PYLÔNE BOUCLIER", "NOYAU", "DÉCOMBRES",
                  "BATTERIE MISSILES", "TOUR ANTIAÉRIENNE", "BOBINE TESLA", "CANON ÉLECTRIQUE" }
    LEVEL_NAME = { "parcelle zonée", "faible densité", "densité moyenne", "forte densité" }

    TXT_TIER = { "", " Niveau 2", " Niveau 3" }
    TXT_TIER_SHORT = { "Niveau 1", "Niveau 2", "Niveau 3" }
    TYPE_LVL_NAME = {
        false, false, false, false, false, false, false,
        { "CLINIQUE", "HÔPITAL", "CENTRE MÉDICAL" },
        false, false,
        { "JARDIN", "PLACE", "GRANDE PLACE" },
        false, false, false, false, false, false, false, false }

    UPG_FX = { false, false, false, false, false,
               { "+50\194\160% de production", "+100\194\160% de production" },
               { "+50\194\160% de production", "+100\194\160% de production" },
               { "rayon 8", "rayon 10" },
               { "rayon 8", "rayon 10" },
               { "rayon 7", "rayon 9, deux équipes" },
               { "rayon 4", "rayon 5" },
               { "portée 230, tir +20\194\160%, dég. 3", "portée 260, tir +50\194\160%, dég. 4" },
               { "+20 bouclier, recharge+", "+40 bouclier, recharge+" },
               false, false,
               { "portée 380, dég. 20, 1,9 s", "portée 420, dég. 28, 1,5 s" },
               { "portée 150, tir +20\194\160%", "portée 170, tir +50\194\160%" },
               { "portée 150, dég. 5, ralentit", "portée 170, dég. 8, ralentit" },
               { "portée 410, dég. 60, 2,7 s", "portée 440, dég. 85, 2,2 s" } }

    DEF_NAME = { "Rayon", "Missile", "Antiaérien", "Pulsation" }

    -- -------------------------------------------------------- the build tree
    TXT_UNLOCKED = "DÉBLOQUÉ\194\160: "
    UNLOCK_NAME = { "AMÉLIORATIONS NIVEAU 2", "AMÉLIORATIONS NIVEAU 3", "BATTERIE MISSILES", "TOUR ANTIAÉRIENNE", "BOBINE TESLA", "CANON ÉLECTRIQUE" }

    TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                 "1\194\160000 col. + RÉPARATION", "250 col. + TOURELLE", "3\194\160000 col. + PYLÔNE", "2\194\160000 col. + MISSILES" }
    TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                      "1\194\160000 colons et une BAIE RÉPARATION", "250 colons et une TOURELLE", "3\194\160000 colons et un PYLÔNE BOUCLIER", "2\194\160000 colons et une BATTERIE MISSILES" }
    TXT_LOCKED_PRE = "Verrouillé\194\160: "
    TXT_LOCKED_IS = " exige "
    LVL_REQ = { "500 col.", "2\194\160000 col. + HÔPITAL" }
    LVL_REQ_LONG = { "500 colons", "2\194\160000 colons et un HÔPITAL (clinique Niveau 2)" }
    TXT_UPG_LOCKED = "\194\160: verrouillé. Requiert "

    TXT_UPG_TO = "Amélioration terminée\194\160: "
    TXT_UPG_MAX = "Amélioration maximale."
    TXT_UPG_NONE = "Impossible d'améliorer ceci."
    TXT_UPG_BROKEN = "Éteignez d'abord le feu."
    TXT_UPG_COST = "Crédits insuffisants\194\160: l'amélioration coûte "
    TXT_UPG_HINT = "AMÉLIORER "
    TXT_UPG_INFO = "Amélior.\194\160: "
    TXT_UPG_KEY = "  (A)"

    -- -------------------------------------------------------- messages
    TXT_BOUNTY = " détruit\194\160! Prime "
    BOUNTY_NAME = { "", "", "Vaisseau pirate", "Léviathan", "Ver de magma", "", "", "" }
    TXT_OUTSIDE = { "C'est hors du dôme. Agrandissez-le depuis le menu START.",
                    "C'est hors du dôme. Agrandissez-le depuis les options, M.",
                    "C'est hors du dôme. Agrandissez-le depuis le bouton MENU." }
    TXT_NO_CREDITS = "Crédits insuffisants."
    TXT_NO_CREDITS_FOR = "Crédits insuffisants pour "
    TXT_DOME_COST = "Agrandir le dôme coûte "
    TXT_DOME_MAX = "Le dôme a atteint sa taille maximale."
    TXT_DOME_DONE = "\194\160: agrandissement terminé. Nouveau terrain constructible."
    TXT_HUB = "Le noyau est le cœur de la colonie\194\160: impossible de le retirer."
    TXT_NO_CARD_SAVE = "Pas de carte mémoire\194\160: insérez-en une pour sauvegarder."
    TXT_NO_CARD_LOAD = "Pas de carte mémoire\194\160: insérez-en une pour charger."
    TXT_NO_CARD_TITLE = "Pas de carte mémoire\194\160: progression non sauvegardable."
    TXT_NO_CARD_MENU = "Aucune carte mémoire insérée\194\160!"
    TXT_NEED_ISO = { "Passez en vue isométrique (X + BAS) pour pivoter.",
                     "Passez en vue isométrique (V) pour pivoter.",
                     "Passez en vue isométrique (VUE) pour pivoter." }
    TXT_THREAT_FIRST = "Réglez d'abord la menace en cours."
    TXT_EXPAND = "AGRANDIR LE DÔME  "
    TXT_EXPAND_MAX = "AGRANDIR LE DÔME  (maximum)"
    TXT_LOCKED_NEEDS = "REQUIERT\194\160: "
    TXT_CONNECTED = "Relié au noyau"
    TXT_NOT_CONNECTED = "NON RELIÉ\194\160: posez un couloir"
    TXT_RANGE = "Portée "
    TXT_TILES = " cases  Dégâts "
    TXT_RELOAD = "Recharge "
    TXT_LOCKED = "VERROUILLÉ"
    TXT_UPG_MAXED = "NIVEAU MAX"
    TXT_BONUS = " Bonus "
    MILESTONE_MSG = { "L'avant-poste grandit\194\160: 500 colons\194\160!", "Colonie établie\194\160: 2\194\160000 colons\194\160!",
                      "Bourgade\194\160: 5\194\160000 colons\194\160!", "ARCOLOGIE\194\160! 10\194\160000 colons y vivent." }
    TXT_WELCOME = "Bienvenue sur "
    TXT_WELCOME_B = ". Posez des couloirs, puis zonez HABITAT."
    TXT_SAVED = "Colonie sauvegardée dans l'emplacement "
    TXT_LOADED = "Colonie chargée depuis l'emplacement "
    TXT_DAMAGED = "Cette sauvegarde est endommagée et illisible."

    TXT_AIR_SHORT = "MANQUE D'AIR\194\160! Construisez-en plus\194\160: "
    TXT_BROWNOUT = "Baisse de tension\194\160: la demande dépasse l'offre."
    TXT_IN_DEBT = "La colonie est endettée. Augmentez les taxes ou réduisez les coûts."
    TXT_WAIT_HAB = "Des colons attendent\194\160: zonez HABITAT près des couloirs."
    TXT_WAIT_WORK = "Les actifs cherchent du travail\194\160: zonez ATELIERS."
    TXT_WAIT_MKT = "Les habitants veulent des commerces\194\160: zonez MARCHÉS."

    MSG_LEVI = "LÉVIATHAN en approche\194\160! Tourelles au bord\194\160!"
    MSG_QUAKE = { "SÉISME SOUS-MARIN\194\160! Des brèches inondent le dôme\194\160!", "SÉISME\194\160! Des incendies ravagent la colonie\194\160!",
                  "SÉISME\194\160! Des incendies ravagent la colonie\194\160!", "SECOUSSE\194\160! Des poches de gaz s'échappent dans la colonie\194\160!", 
                     "SECOUSSE\194\160! Des racines percent le sol\194\160!" }
    MSG_METEOR = "PLUIE DE MÉTÉORES en approche\194\160! Bouclier au maximum\194\160!"
    MSG_ERUPT = "ÉRUPTION VOLCANIQUE\194\160! Des bombes de lave pleuvent sur le dôme\194\160!"
    MSG_PIRATE = "RAID PIRATE\194\160! Des vaisseaux hostiles approchent de l'anneau\194\160!"
    MSG_WORMS = "VERS DE MAGMA\194\160: ils creusent en direction du dôme\194\160!"
    MSG_CAVEIN = "ÉBOULEMENT\194\160! Des rochers tombent sur le dôme\194\160!"
    MSG_CRAWL = "RAMPANTS\194\160: ils escaladent les parois de la caverne\194\160!"
    MSG_GAS = "FUITE DE GAZ\194\160! Des spores toxiques envahissent la colonie\194\160!"
    MSG_BURRS = "PLUIE DE BARDANES\194\160! Des graines épineuses pleuvent sur le dôme\194\160!"
    MSG_TRAPS = "GOBE-MOUCHES\194\160! Les plantes ont sorti leurs racines et arrivent\194\160!"
    MSG_VINES = "LIANES ÉTRANGLEUSES\194\160! Elles avancent sous terre vers le dôme\194\160!"
    MSG_BLOOM = "FLORAISON\194\160! Des champignons poussent dans la colonie\194\160: coupez-les vite\194\160!"
    TXT_VINE = "Liane étrangleuse"
    MSG_FLARE_SOFT = "ÉRUPTION SOLAIRE\194\160! Le bouclier a encaissé le pire."
    MSG_FLARE_HARD = "ÉRUPTION SOLAIRE\194\160! Production solaire divisée par deux pendant 4 mois."
    MSG_FLARE_OVER = "Éruption solaire terminée. Panneaux à pleine puissance."
    MSG_FIRE = { "Une canalisation a éclaté\194\160: inondation dans la colonie\194\160!", "Un incendie industriel s'est déclaré\194\160!",
                 "Un incendie industriel s'est déclaré\194\160!", "Une poche de gaz a explosé dans les ateliers\194\160!", 
                     "Quelque chose a pris racine dans les ateliers\194\160!" }
    MSG_THREAT_OVER = "Menace écartée. Vérifiez les dégâts."

    TXT_I_OUT = "HORS DU DÔME"
    TXT_I_OUT2 = "Agrandir le dôme pour bâtir."
    TXT_I_NEXT = "Agrandissement\194\160: "
    TXT_DMG = { "INONDATION\194\160!", "EN FEU\194\160!", "EN FEU\194\160!", "GAZ TOXIQUE\194\160!", "ENVAHI\194\160!" }
    TXT_I_LAND = "Valeur "
    TXT_I_POLL = "  Pollution "
    TXT_I_HEALTH = "Santé "
    TXT_I_SAFETY = "  Sécurité "
    TXT_I_REPAIR = "Réparation "
    TXT_I_GARDEN = "  Jardin "
    TXT_I_REPORT = "RAPPORT DE LA COLONIE"
    TXT_I_RES = "Habitants "
    TXT_I_WORKERS = "  Actifs "
    TXT_I_JOBS = "Emploi atelier "
    TXT_I_SHOPS = " marché "
    TXT_I_POWER = "Énergie "
    TXT_I_AIR = "Air "
    TXT_I_SHIELD = "Bouclier "
    TXT_I_PYLONS = "  pylônes "
    TXT_I_INCOME = "Revenu "
    TXT_I_UPKEEP = "  coûts "
    TXT_I_TAX = "Taxe "
    TXT_I_DOME = "%  Rayon dôme "
    TXT_I_DEM = { "Demande H", " A", " M" }

    -- -------------------------------------------------------- the bar at the bottom
    HINT_PAD = "A construire   B infos   X menu   START options"
    HINT_KBD = "Entrée construire  U améliorer  I infos  M options  Z C pivoter"
    HINT_MOUSE = "Clic bâtit  Maj+clic améliore  Tab+bouger défile  Clic droit infos"
    HINT_UPG = { "A améliore ce bâtiment", "Entrée ou U améliore ce bâtiment", "Clic améliore ce bâtiment" }
    HINT_UPG_ANY = { "Prenez son outil, puis A, pour l'améliorer", "U améliore ce bâtiment", "Maj+clic améliore ce bâtiment" }
    HINT_OUTSIDE = { "Hors du dôme\194\160: agrandissez-le depuis le menu START",
                     "Hors du dôme\194\160: agrandissez-le depuis les options, M",
                     "Hors du dôme\194\160: agrandissez-le depuis le bouton MENU" }
    HINT_BUSY = "Occupé\194\160: démolissez-le d'abord (outil 1)"
    HINT_SELECT = "Ctrl+clic construit   (MENU > CLIC SOURIS\194\160: CONSTRUIT)"

    BTN_LABEL = { "MENU", "BÂTIR", "INFOS", "CALQUE", "VUE", "PAUSE", "ROT. <", "ROT. >", "ZOOM +", "ZOOM -" }

    TXT_ZOOM = "ZOOM "
    ZM_NAME = { "1/2x", "3/4x", "1x", "5/4x", "3/2x" }

    TXT_ALERT = "ALERTE"
    TXT_OVERLAY = "CALQUE\194\160: "
    OV_NAME = { "", "RÉSEAU", "SERVICES", "POLLUTION", "VALEUR TERRAIN", "DÉFENSE" }
    SPEED_NAME = { "PAUSE", "LENT", "NORMAL", "RAPIDE" }
    TXT_YEAR = "A"
    TXT_MONTH = "M"

    -- -------------------------------------------------------- the menus
    TXT_M_TITLE = "OPTIONS DE LA COLONIE"
    TXT_M_RESUME = "REPRENDRE"
    TXT_M_SPEED = "VITESSE    "
    TXT_M_TAX = "TAXES      "
    TXT_M_DISASTERS = "CATASTROPHES..."
    TXT_M_SAVE = "SAUVER LA COLONIE..."
    TXT_M_LOAD = "CHARGER LA COLONIE..."
    TXT_M_VIEW = "VUE        "
    VIEW_NAME = { "ISO", "PLAN" }
    TXT_MUSIC = "MUSIQUE"
    TXT_SFX = "EFFETS"
    TXT_CLICK = "CLIC SOURIS"
    CLICK_NAME = { "CONSTRUIT", "SÉLECTIONNE" }
    DEV_LABEL = { "CLAV./SOURIS  < AUTO >", "CLAV./SOURIS  < AUTO > CLAV", "CLAV./SOURIS  < AUTO > SOURIS",
                  "CLAV./SOURIS  < AUTO > CLAV+SOURIS", "CLAV./SOURIS  < OFF >" }
    TXT_M_LANG = "LANGUE     "
    TXT_M_QUIT = "QUITTER VERS LE TITRE"
    TXT_M_BUILD = "CONSTRUIRE"
    TXT_M_DISTITLE = "LANCER UNE CATASTROPHE"
    TXT_M_BACK = "RETOUR"
    TXT_M_SAVET = "SAUVEGARDE SUR CARTE MÉMOIRE"
    TXT_M_LOADT = "CHARGEMENT DEPUIS CARTE MÉMOIRE"
    TXT_SLOT = "EMPL. "
    TXT_SLOT_EMPTY = "- vide -"
    TXT_POP = "hab. "

    EV_NAME = { "LÉVIATHAN", "SÉISME", "PLUIE DE MÉTÉORES", "RAID PIRATE",
                "ÉRUPTION SOLAIRE", "ÉRUPTION VOLCANIQUE", "VERS DE MAGMA", "INCENDIE",
                "ÉBOULEMENT", "RAMPANTS", "FUITE DE GAZ", 
                     "PLUIE DE BARDANES", "GOBE-MOUCHES", "LIANES", "FLORAISON" }

    -- -------------------------------------------------------- the five sites
    BIOME_NAME   = { "FOSSE ABYSSALE", "HAUTE ORBITE", "LUNE DE BRAISE", "GOUFFRE PROFOND", "JUNGLE VERTE" }
    BIOME_SHORT  = { "ABYSSE", "ORBITE", "BRAISE", "GOUFFRE", "JUNGLE" }
    BIOME_DOME   = { "DÔME BULLE", "ANNEAU BOUCLIER", "DÔME THERMIQUE", "DÔME CAVERNE", "DÔME SERRE" }
    BIOME_DESC1  = { "Une bulle sous pression au fond de la mer, à 3 km.",
                     "Un anneau orbital tenu par un champ de force.",
                     "Un dôme refroidi sur une lune de roche en fusion.",
                     "Une voûte de verre dans un gouffre de pierre ardente.", 
                     "Un jardin de verre sur un monde vert, presque chez nous." }
    BIOME_DESC2  = { "Prises thermiques puissantes. Champs de nodules lents.",
                     "Panneaux solaires faibles mais propres. Gare aux éruptions.",
                     "Centrales géo chaudes et sales. L'air est rare.",
                     "Capteurs cristal propres mais faibles. Spores à foison.", 
                     "Vent propre, air à volonté. Mais ici, tout pousse." }
    BIOME_THREAT = { "Menaces\194\160: léviathans, séismes, brèches dans la coque.",
                     "Menaces\194\160: pluies de météores, pirates, éruptions solaires.",
                     "Menaces\194\160: éruptions, vers de magma, séismes.",
                     "Menaces\194\160: éboulements, rampants, fuites de gaz, secousses.", 
                     "Menaces\194\160: bardanes, gobe-mouches, lianes et floraisons." }
    POWER_NAME = { "PRISE THERMIQUE", "PANNEAU SOLAIRE", "CENTRALE GÉO", "CAPTEUR CRISTAL", "ÉOLIENNE" }
    AIR_NAME   = { "CHAMP NODULES", "HYDROPONIE", "EXTRACTEUR D'O2", "POUMON À SPORES", "FILTRE À POLLEN" }
    AIR_DESC   = { "Des nodules séparent l'eau de mer en oxygène noir.",
                   "Des bacs sous verre changent la lumière en air.",
                   "Extrait l'oxygène de la roche\194\160: rare et chaud.",
                   "Un champignon lumineux souffle de l'air en caverne.", 
                     "Aspire le bon air et laisse les spores dehors." }

    -- -------------------------------------------------------- title, site and game over screens
    TXT_TAGLINE = "UNE COLONIE SOUS LE DÔME"
    TXT_T_ITEMS = { "NOUVELLE COLONIE", "CONTINUER", "TUTORIEL", "COMMENT JOUER" }
    TXT_S_CHOOSE = "CHOISISSEZ UN SITE"
    -- one or two players (players.lua): the title's third row and the screen it opens (the boxes are 206 pixels wide)
    TXT_T_PL = { "1 JOUEUR", "2 JOUEURS" }                               -- BIOS font: 20 characters
    TXT_P_TITLE = "COMBIEN DE JOUEURS\194\160?"
    TXT_P_DESC = { "Un curseur\194\160: manette, clavier et souris le déplacent ensemble.",
                   "Deux curseurs, une colonie, un écran." }
    TXT_P_PRESS = "A, Entrée ou un clic"
    TXT_P_DEV = { "MANETTE 1", "MANETTE 2", "CLAVIER + SOURIS" }
    TXT_P_KEYS = { { "A choisir   B retour   HAUT/BAS joueurs",
                     "Entrée choisir   Retour arrière retour   HAUT/BAS joueurs",
                     "Clic choisir   Clic droit retour" },
                   { "Chaque joueur\194\160: appuyez sur votre appareil   B recommencer",
                     "Chaque joueur\194\160: un bouton de votre appareil   Ret. arr. refaire",
                     "Chaque joueur\194\160: un bouton de votre appareil   Clic droit refaire" },
                   { "A terminé   B recommencer",
                     "Entrée terminé   Retour arrière recommencer",
                     "Clic terminé   Clic droit recommencer" } }
    TXT_PL_STOP = "Impossible de vous éloigner plus à ce zoom\194\160: dézoomez d'abord."
    TXT_PL_MAX = "Impossible de vous éloigner plus\194\160: l'autre curseur sortirait de l'écran."
    TXT_PL_FAR = "Vous êtes trop éloignés pour cela\194\160: rapprochez-vous d'abord."
    TXT_S_KEYS = { "A démarrer   B retour   GAUCHE/DROITE site   HAUT/BAS mode",
                   "Entrée démarrer  Ret. arrière retour  G/D site  HAUT/BAS mode",
                   "Clic\194\160: démarrer  Un mode  Côtés\194\160: site  Clic droit\194\160: retour" }
    TXT_L_TITLE = "COLONIE PERDUE"
    TXT_L_1 = "La colonie a fait faillite et a été abandonnée."
    TXT_L_SURV_A = "A survécu "
    TXT_L_SURV_B = " ans, "
    TXT_L_SURV_C = " mois."
    TXT_L_PEAK = "Population maximale "
    TXT_L_PRESS = { "A\194\160: titre",
                    "Entrée\194\160: titre",
                    "Clic\194\160: titre" }

    -- -------------------------------------------------------- the modes, and DEFEND (defend.lua)
    MODE_NAME = { "BÂTIR", "DÉFENDRE", "SURVIVRE" }
    MODE_DIFF = { "facile", "moyen", "difficile" }
    MODE_DESC = { "Fondez une colonie, bâtissez-la et dirigez-la à votre rythme.",
                  "La colonie se dirige seule. Vous tenez, vague après vague.", "Votre propre colonie, sous les vagues de DÉFENDRE." }
    TXT_S_MODE = "MODE DE JEU"
    DEF_THREAT = { "Menaces\194\160: poissons-rasoirs, calmars, crabes et le KRAKEN.",
                   "Menaces\194\160: drones, pirates, météores et le CUIRASSÉ.",
                   "Menaces\194\160: guêpes, vers, lave, golems et le TITAN.",
                   "Menaces\194\160: rampants, chauves-souris, rochers et la REINE.", 
                     "Menaces\194\160: mouches-épines, amanites, souches et la MÈRE RACINE." }
    BOSS_NAME = { "Le KRAKEN", "Le CUIRASSÉ", "Le TITAN DE MAGMA", "La REINE MÈRE", "La MÈRE RACINE" }
    TXT_D_WELCOME = ". Placez des TOURELLES au bord, là où pointent les flèches."
    TXT_V_WELCOME = ". Trois minutes avant la première vague\194\160: bâtissez vite."
    TXT_V_BROKE = "Les caisses sont vides, l'entretien reste impayé. Augmentez les taxes ou coupez."
    TXT_V_NOGUNS = "Aucun canon\194\160! La première vague arrive dans une demi-minute."
    TXT_D_WAVE = "VAGUE "
    TXT_D_IN = " dans "
    TXT_D_LEFT = "   assaillants\194\160: "
    TXT_D_COMES = "\194\160: ils arrivent\194\160!"
    TXT_D_BOSS = ", menée par un commandant\194\160: "
    TXT_D_BEATEN = " repoussée\194\160! Récompense "
    TXT_D_EARLY = " avancée. Prime "
    TXT_D_HERE = "La vague est déjà là."
    TXT_D_HIT = "Le bouclier est tombé et le NOYAU subit des dégâts\194\160!"
    TXT_D_GROWN = " agrandi\194\160: le bord a reculé, la colonie bâtit derrière."
    TXT_D_CALL = "APPELER LA VAGUE"
    TXT_D_MENU = "DÉFENSES"
    TXT_D_SELL = "VENDRE"
    TXT_D_SELL_DESC = "Retire une de vos défenses pour la moitié du prix."
    TXT_D_HALF = "moitié du prix"
    TXT_D_SOLD = "Vendu pour "
    TXT_D_OWN = "Cela appartient à la colonie\194\160: elle s'en occupe."
    TXT_D_INSIDE = "Cela se place dans le dôme."
    TXT_D_OUT = "Cela se place hors du dôme, sur le chemin qui y mène."
    TXT_D_TAKEN = "Il y en a déjà une ici."
    TXT_D_FULL = "Il ne peut pas y en avoir davantage\194\160: améliorez."
    TXT_D_GRANT = "Subvention "
    TXT_D_PER_MONTH = " par mois"
    TXT_D_CORE = "Noyau "
    TXT_D_I_KILLS = "   Détruits "
    TXT_D_I_GUNS = "Canons "
    TXT_I_DOME2 = "   Rayon "
    TXT_D_BEST = "Record\194\160: vague "
    TXT_D_L_1 = "Le noyau a lâché et le dôme est perdu."
    TXT_D_E_WAVES = "Vagues repoussées "
    TXT_D_E_KILLS = "   Détruits "
    TXT_D_W_TITLE = "SITE SÉCURISÉ"
    TXT_D_W_1 = "Vingt vagues repoussées\194\160: la colonie est sauvée."
    TXT_D_W_KEYS = { "A\194\160: jouer sans fin   B\194\160: titre",
                     "Entrée\194\160: jouer sans fin   Retour arrière\194\160: titre",
                     "Clic\194\160: jouer sans fin   Clic droit\194\160: titre" }
    TXT_D_ENDLESS = "Les vagues continuent, toujours plus fortes. Tiendrez-vous\194\160?"
    HINT_D = { "A bâtir   X défenses   Y+A vague suivante   START options",
               "Entrée bâtir   U améliorer   X défenses   N vague   M options",
               "Clic bâtir   Maj+clic améliorer   Clic sur le bandeau\194\160: vague" }

    -- -------------------------------------------------------- the interactive tutorial (tutorial.lua)
    TXT_M_TUTOR = "TUTORIEL..."
    TXT_TU_MTITLE = "TUTORIEL"
    TXT_TU_SKIP = "PASSER CETTE LEÇON"
    TXT_TU_END = "TERMINER ET GARDER LA COLONIE"
    TXT_TU_NEXT = { "A\194\160: continuer", "Entrée\194\160: continuer", "Cliquez ici\194\160: continuer" }
    TXT_TU_DONE = "C'EST FAIT\194\160!"
    TXT_TU_TOOL = "Prenez d'abord\194\160: "
    TXT_TU_PAUSED = "EN PAUSE\194\160: augmentez la vitesse"
    TXT_TU_GRANT = "Le fonds de la colonie vous envoie des crédits."
    TXT_TU_BYE = "Le tutoriel est terminé\194\160: la colonie est à vous."
    TXT_TU_PICK = { "HAUT / BAS jusqu'à l'outil encadré, puis A. B ferme le menu.",
                    "Haut / Bas jusqu'à l'outil encadré, puis Entrée (ou sa touche). Retour arrière ferme.",
                    "Cliquez l'outil encadré. Un clic droit ferme le menu." }
    TXT_TU_ROW = { "HAUT / BAS jusqu'à la ligne encadrée, GAUCHE / DROITE la changent. B ferme le menu.",
                   "Haut / Bas jusqu'à la ligne encadrée, Gauche / Droite la changent. Retour arrière ferme.",
                   "Cliquez la moitié droite ou gauche de la ligne encadrée. Un clic droit ferme le menu." }
    TU_TITLE = { "BIENVENUE", "LE CURSEUR", "COULOIRS", "ÉNERGIE", "AIR",
                 "LOGEMENTS", "TRAVAIL", "COMMERCES", "LE TEMPS", "CROISSANCE",
                 "INFORMATIONS", "LES CALQUES", "TOURNER ET ZOOMER", "LES DEUX VUES", "LES SERVICES", "AMÉLIORATIONS",
                 "L'ARGENT", "LA DÉFENSE", "L'ATTAQUE", "LE NETTOYAGE", "BRAVO" }
    TU_GOAL  = { "", "Sur la case verte", "Couloirs neufs", "Centrales reliées", "Champs reliés",
                 "Lots reliés", "Lots reliés", "Lots reliés", "Vitesse NORMAL", "Colons",
                 "Ouverts et fermés", "Calques vus", "Tournée et zoomée", "Dessus et retour", "Cliniques reliées", "Champs améliorés",
                 "Taxes changées", "Tourelles reliées", "Menace écartée", "Gravats enlevés", "" }
    TU_TEXT = {
        "Voici votre colonie\194\160: un noyau sous une bulle au fond de la mer. La barre encadrée en haut montre date, crédits, colons, moral, énergie, air et bouclier du dôme.",
        "Tout se passe sur la case sous le curseur lumineux. Les directions suivent les losanges\194\160: la boussole, en bas à gauche, indique où va chacune.",
        "Les couloirs portent énergie, air et gens depuis le noyau. Un bâtiment ne marche que s'il touche un couloir relié au noyau. Prolongez la rue sur les cases vertes.",
        "Presque tout demande de l'énergie, et une PRISE THERMIQUE en donne beaucoup. Posez-la sur la case verte ou sur une case libre qui touche un couloir relié.",
        "Il faut de l'air\194\160: un CHAMP NODULES suffit à 120 personnes. Le menu de construction liste chaque outil avec son prix et son entretien mensuel.",
        "Vous ne bâtissez pas les maisons\194\160: vous tracez des zones, et les gens y bâtissent s'il y a demande, énergie, air et bon terrain. Zonez le long de la rue.",
        "Il faut des emplois aux colons. Les ATELIERS en donnent mais polluent autour d'eux\194\160: gardez-les loin des logements, à l'autre bout de la rue.",
        "Les MARCHÉS sont des boutiques et des bureaux\194\160: des emplois en plus, et les colons en veulent. Habitat, ateliers et marchés vont ensemble\194\160: équilibrez-les.",
        "Le temps s'arrête quand un menu est ouvert. Sinon, à vous de choisir\194\160: PAUSE, LENT, NORMAL ou RAPIDE (les flèches encadrées). Passez à NORMAL ou plus.",
        "Regardez les lots se remplir. Les barres encadrées montrent la demande en habitat, ateliers et marchés\194\160: en haut il en faut, en bas il y en a trop.",
        "Les panneaux d'infos décrivent la case du curseur (reliée\194\160? quelle valeur\194\160?) et font le rapport de la colonie\194\160: emplois, énergie, air, revenus, demande.",
        "Les calques colorent la carte\194\160: le réseau (ce qui est relié au noyau), services, pollution, valeur du terrain et défense (la portée de vos armes).",
        "Les hauts bâtiments cachent ce qui est derrière\194\160: tournez la vue. La colonie tourne autour de sa flèche centrale, et le curseur garde sa place à l'écran. Reculez pour tout voir.",
        "De dessus, aucun bâtiment n'en cache un autre et chaque case est un carré\194\160: idéal pour tracer des rues. Le curseur garde sa place près de la flèche, et au retour vous êtes sur la même case.",
        "Cliniques, postes de garde et jardins font monter valeur du terrain et moral\194\160; seul un bon terrain porte de hauts bâtiments. Chacun coûte un entretien.",
        "Plus de colons, plus d'air\194\160! Presque tout bâtiment a trois niveaux, avec plus de production ou de portée\194\160: le 2 donne 50% d'air en plus. Il vient à 500 colons\194\160; ici, vous l'avez déjà.",
        "Les taxes paient l'entretien. La fine ligne sous les crédits est le bilan du mois\194\160: verte à droite, un gain\194\160; rouge à gauche, une perte. Trop de taxes font fuir les gens.",
        "La mer n'est pas vide. Une TOURELLE tire seule sur ce qui passe à sa portée\194\160; il lui faut énergie et couloir. Les PYLÔNES BOUCLIER renforcent le dôme.",
        "Un jeune léviathan a vu les lumières. Le bouclier (encadré) prend les coups tant qu'il tient. ALERTE clignote en haut et des flèches rouges montrent ce qui est hors de l'écran.",
        "Attaques, feux et inondations laissent des gravats. DÉMOLIR les enlève, ou tout bâtiment, pour 5 cr. Une BAIE RÉPARATION éteint et colmate avant cela.",
        "Vous savez l'essentiel. La colonie est à vous\194\160: sauvegardez-la et agrandissez le dôme depuis le menu des options. COMMENT JOUER, sur le titre, dit le reste.",
    }
    TU_DO = {
        { "START > TUTORIEL... passe une leçon ou termine le tutoriel.",
          "M > TUTORIEL... passe une leçon ou termine le tutoriel.",
          "MENU > TUTORIEL... passe une leçon ou termine le tutoriel." },
        { "Croix\194\160: allez sur la case verte. Avec B maintenu, 4 cases à la fois.",
          "Flèches ou WASD\194\160: allez sur la case verte. Avec Maj, 4 cases à la fois.",
          "Pointez la case verte\194\160: le curseur suit le pointeur." },
        { "Avec l'outil COULOIR (encadré en bas), maintenez A et appuyez sur DROITE pour tracer, tout le long de la rue.",
          "Avec l'outil COULOIR (encadré en bas), maintenez Entrée et la flèche droite pour tracer, tout le long de la rue.",
          "Avec l'outil COULOIR (encadré en bas), maintenez le bouton gauche et glissez, tout le long de la rue." },
        { "L / R\194\160: outil précédent et suivant. Prenez l'outil encadré, puis A construit.",
          "Q / E\194\160: outil précédent et suivant (ou la touche 6). Prenez l'outil encadré, puis Entrée construit.",
          "Cliquez l'outil encadré dans la barre du bas, puis la case." },
        { "Appuyez sur X pour ouvrir le menu, prenez CHAMP NODULES et posez-le.",
          "X ouvre le menu\194\160: prenez CHAMP NODULES et posez-le.",
          "BÂTIR, à droite, ouvre le menu\194\160: prenez CHAMP NODULES et posez-le." },
        { "Prenez ZONE HABITAT (L / R ou X), maintenez A et bougez pour tracer.",
          "Prenez ZONE HABITAT (touche 3), maintenez Entrée et bougez pour tracer.",
          "Cliquez ZONE HABITAT, maintenez le bouton gauche et glissez." },
        { "Prenez ZONE ATELIERS (L / R ou X) et tracez sur les cases vertes.",
          "Prenez ZONE ATELIERS (touche 4) et tracez sur les cases vertes.",
          "Cliquez ZONE ATELIERS et tracez sur les cases vertes." },
        { "Prenez ZONE MARCHÉ (L / R ou X) et tracez sur les cases vertes.",
          "Prenez ZONE MARCHÉ (touche 5) et tracez sur les cases vertes.",
          "Cliquez ZONE MARCHÉ et tracez sur les cases vertes." },
        { "START ouvre les options. Sur VITESSE, appuyez sur DROITE, puis B.",
          "Le point accélère, la virgule ralentit et P met en pause. (VITESSE est aussi dans les options, M.)",
          "Cliquez les flèches encadrées\194\160: chaque clic accélère d'un cran." },
        { "Vous pouvez continuer à construire en attendant.",
          "Vous pouvez continuer à construire en attendant.",
          "Vous pouvez continuer à construire en attendant." },
        { "Appuyez sur B pour les ouvrir, regardez, puis encore B pour les fermer.",
          "Appuyez sur I pour les ouvrir, regardez, puis encore I pour les fermer.",
          "Clic droit pour les ouvrir, regardez, puis encore un clic droit pour les fermer." },
        { "Appuyez sur Y pour les voir tous, jusqu'à la carte normale.",
          "Appuyez sur O pour les voir tous, jusqu'à la carte normale.",
          "Cliquez CALQUE, à droite, pour les voir tous, jusqu'à la carte normale." },
        { "Maintenez X et appuyez sur L / R pour tourner. Maintenez Y et HAUT / BAS pour zoomer.",
          "Z / C tournent la vue, R / F zooment.",
          "ROT. < > et ZOOM + - sont à droite. Glissez avec le bouton droit pour faire défiler la carte." },
        { "Maintenez X et appuyez sur HAUT pour la vue de dessus, puis X et BAS pour revenir.",
          "Appuyez sur V pour la vue de dessus, et encore V pour revenir.",
          "Cliquez VUE, à droite, pour la vue de dessus, et encore une fois pour revenir." },
        { "Posez une CLINIQUE près des logements (L / R ou X).",
          "Posez une CLINIQUE près des logements (touche 8).",
          "Posez une CLINIQUE près des logements." },
        { "Prenez CHAMP NODULES, allez sur le vôtre (il brille en jaune) et appuyez sur A.",
          "Allez sur votre CHAMP NODULES (il brille en jaune) et appuyez sur U\194\160: cela marche avec tout outil.",
          "Cliquez l'outil CHAMP NODULES, puis le vôtre (il brille en jaune)." },
        { "START ouvre les options. Sur TAXES, GAUCHE ou DROITE, puis B.",
          "M ouvre les options. Sur TAXES, gauche ou droite, puis Retour arrière.",
          "MENU ouvre les options. Cliquez la moitié gauche ou droite de TAXES, puis clic droit pour fermer." },
        { "Posez une TOURELLE (L / R ou X pour la prendre).",
          "Posez une TOURELLE (la touche = la prend).",
          "Posez une TOURELLE." },
        { "Continuez quand vous êtes prêt, puis regardez votre tourelle.",
          "Continuez quand vous êtes prêt, puis regardez votre tourelle.",
          "Continuez quand vous êtes prêt, puis regardez votre tourelle." },
        { "Prenez DÉMOLIR, le premier outil, et appuyez sur A sur la case verte.",
          "Prenez DÉMOLIR (touche 1) et appuyez sur Entrée sur la case verte.",
          "Cliquez DÉMOLIR, le premier outil, puis la case verte." },
        { "Quand une barre du haut baisse, ajoutez des centrales. Désormais les catastrophes viennent seules. Bonne chance\194\160!",
          "Quand une barre du haut baisse, ajoutez des centrales. Désormais les catastrophes viennent seules. Bonne chance\194\160!",
          "Quand une barre du haut baisse, ajoutez des centrales. Désormais les catastrophes viennent seules. Bonne chance\194\160!" },
    }

    -- -------------------------------------------------------- help
    HELP_TITLE = { "COMMENT JOUER", "LIRE L'ÉCRAN", "L'ARBRE DE CONSTRUCTION", "MODE DÉFENDRE", "MODE SURVIVRE", "MANETTE", "CLAVIER", "SOURIS", "DEUX JOUEURS" }
    HELP_LH = { 13, 14, 13, 13, 13, 14, 13, 13, 14 }
    HELP_PAGE = {
        {
            "Bâtissez une colonie sous le dôme et gardez-la en vie. Tirez des COULOIRS depuis le noyau\194\160: un bâtiment ne fonctionne que s'il touche un couloir relié au noyau.",
            "Zonez HABITAT (logements), ATELIERS (emplois industriels) et MARCHÉS (commerces). Les zones croissent seules tant qu'il y a de la demande\194\160: surveillez les barres H\194\160A\194\160M en bas à droite. Les logements ont besoin d'air et d'énergie.",
            "Construisez des centrales d'ÉNERGIE et d'AIR. Cliniques, postes de garde et jardins font monter la valeur du terrain et le moral. Les baies de réparation éteignent les feux et colmatent les brèches. Tourelles et pylônes de bouclier défendent le dôme.",
            "Les taxes font vivre la colonie et chaque service coûte un entretien chaque mois. Douze mois de dette, ou une dette de plus de 8\194\160000 cr, et la colonie est perdue. Les paliers de 500, 2\194\160000, 5\194\160000 et 10\194\160000 colons rapportent un bonus. Agrandissez le dôme depuis le menu START à mesure que vous grandissez.",
            "L'éclat du dôme montre le bouclier\194\160: il vacille quand le bouclier tombe, et les bâtiments encaissent les coups. En vue ISO, les flèches suivent les losanges (la petite boussole indique où va chacune)\194\160: maintenez-en une pour suivre une rangée droite.",
        },
        {
            "#LE CURSEUR",
            "La case sous le curseur brille. FROID (la couleur du site)\194\160: l'outil peut servir ici. JAUNE\194\160: le bâtiment peut être amélioré maintenant, avec son propre outil (A, un clic) ou, au clavier, avec U ou Maj+clic quel que soit l'outil\194\160; un prix que vous ne pouvez pas encore payer reste jaune. ROUGE\194\160: rien à faire ici, hors du dôme ou sur une case occupée. En vue ISO, la lueur est sous un bâtiment, seuls ses deux bords avant s'allument et la colonne de lumière se dresse derrière.",
            "#CRÉDITS",
            "La fine ligne sous les crédits est le bilan du mois dernier, taxes moins entretien\194\160: elle va à droite en vert pour un excédent et à gauche en rouge pour un déficit. Plus elle est longue et vive, plus le bilan pèse sur le chiffre d'affaires du mois\194\160; seul le repère central signifie que vous étiez à l'équilibre.",
            "#LA BARRE DU BAS",
            "Les outils, celui en cours avec son prix et son entretien, puis les messages. Sans message, une courte astuce s'affiche pour le périphérique utilisé en dernier. Pointez un autre outil (souris) pour lire son nom et son prix.",
        },
        {
            "#AMÉLIORATIONS",
            "Utilisez l'outil d'un bâtiment sur lui (A, un clic ou Entrée) pour le faire passer du Niveau 1 au Niveau 2 puis au Niveau 3\194\160: plus de production, de portée ou de puissance contre un prix, et un entretien plus élevé. Des repères sur le bâtiment marquent les Niveaux 2 et 3. La touche U améliore ce qui est sous le curseur, tout comme Maj+clic. La case du curseur brille en jaune sur un bâtiment améliorable.",
            "#DÉBLOCAGES",
            "Niveau 2|500 colons",
            "Niveau 3|2\194\160000 colons et un HÔPITAL (clinique de Niveau 2)",
            "TOUR ANTIAÉRIENNE|250 colons et une TOURELLE. Tir rapide, courte portée\194\160: déchiquette météores, rochers, éclairs et rampants.",
            "BATTERIE MISSILES|1\194\160000 colons et une BAIE RÉPARATION. Lente, longue portée, forte explosion\194\160: abat léviathans, vers et pirates.",
            "BOBINE TESLA|3\194\160000 colons et un PYLÔNE BOUCLIER. Émet des pulsations qui ralentissent tout ce qui approche.",
            "Ce qui est verrouillé est grisé dans le menu de construction, avec ce qu'il exige\194\160; un message annonce chaque déblocage.",
        },
        {
            "La colonie se bâtit et se dirige seule. Vous placez ses armes avec vos propres crédits\194\160: une subvention par mois (plus forte avec plus de colons), une prime par assaillant et une récompense par vague. Repoussez vingt vagues pour sécuriser le site, puis continuez tant que vous tenez.",
            "#LES VAGUES",
            "Le bandeau du haut dit ce qui vient et quand, et les flèches au sol, d'où. Une vague sur cinq a un commandant. Avancez une vague pour une prime\194\160: Y+A, la touche N ou un clic sur le bandeau. Les vagues débloquent défenses et améliorations.",
            "#LE NOYAU",
            "Le bouclier prend les coups d'abord. Quand il tombe, les bâtiments brûlent et le NOYAU (en haut à droite) baisse. À zéro, le dôme est perdu. Chaque vague repoussée le répare un peu, et un PYLÔNE renforce le bouclier.",
            "#NOUVELLES DÉFENSES",
            "CANON ÉLECTRIQUE|Lent et cher. Son tir traverse toute la ligne.",
            "MINE|Hors du dôme. Explose sous le premier assaillant.",
            "BALISE|Hors du dôme. Ceux du sol s'arrêtent pour l'abattre.",
            "VENDRE|Rend la moitié du prix d'une de vos défenses.",
        },
        {
            "Votre propre colonie sous les vagues de DÉFENDRE. Ses règles, vous les connaissez\194\160: ce sont celles des deux autres modes.",
            "#LA VILLE\194\160: COMME DANS BÂTIR",
            "Vous posez les couloirs, zonez, fixez les taxes, payez les services et agrandissez le dôme. Taxes et entretien sont ceux de BÂTIR, mais une fois par an, pas chaque mois. Incendies, brèches et pénuries sont votre affaire.",
            "#LES CANONS\194\160: COMME DANS DÉFENDRE",
            "Canons, pylônes et baies de réparation n'ont ni entretien ni besoin de couloir, seulement d'énergie. 60 canons au plus, débloqués avec les colons. Mines et balises vont hors du dôme\194\160; DÉMOLIR les reprend à moitié prix.",
            "#L'HORLOGE",
            "La première vague arrive après trois minutes, les suivantes de plus en plus vite. Vous pouvez l'appeler plus tôt (Y + A, N, menu START)\194\160: les secondes gagnées sont payées.",
            "#LA FIN",
            "La colonie est perdue si son noyau lâche, jamais pour dettes. Vingt vagues repoussées sécurisent le site. Les catastrophes ne viennent que si vous les appelez (menu START).",
        },
        {
            "CROIX DIR.|Déplace le curseur d'une case\194\160; maintenir pour répéter. En vue ISO, la croix suit les losanges\194\160: DROITE va en bas à droite, BAS en bas à gauche, GAUCHE en haut à gauche, HAUT en haut à droite.",
            "A|Construit avec l'outil ou améliore un bâtiment de son type. Maintenu + déplacement\194\160: trace couloirs et zones.",
            "B|Appui bref\194\160: infos et rapport de la colonie. Maintenu en déplaçant\194\160: 4 cases à la fois. Retour dans les menus.",
            "L R|Outil précédent et suivant (les outils verrouillés sont sautés).",
            "X|Appui bref\194\160: menu de construction. Maintenu + L ou R\194\160: tourne la vue ISO\194\160; + HAUT\194\160: vue de dessus\194\160; + BAS\194\160: ISO.",
            "Y|Appui bref\194\160: calques (réseau, services, pollution, valeur du terrain, défense). Maintenu + HAUT ou BAS\194\160: zoom avant ou arrière (1/2x, 3/4x, 1x, 5/4x, 3/2x).",
            "START|Options\194\160: vitesse, taxes, dôme, catastrophes, sauvegarde, chargement, vue, volume, langue.",
        },
        {
            "Clavier (un périphérique v32kbd)\194\160: dans l'émulateur, il va dans l'emplacement Gamepad 3.",
            "",
            "FLÈCHES WASD|Déplacer le curseur (Maj\194\160: 4 cases).",
            "ENTRÉE ESPACE|Construire, ou améliorer un bâtiment du type de l'outil. Maintenir pour tracer.",
            "U|Améliorer ce qui est sous le curseur, avec n'importe quel outil.",
            "RETOUR ARRIÈRE|Retour\194\160: ferme un menu ou une liste.",
            "M|Le menu des options de la colonie.",
            "B I|Panneaux d'infos.     O\194\160: calque.     X\194\160: menu de construction.",
            "R F|Zoom avant, zoom arrière (1/2x, 3/4x, 1x, 5/4x, 3/2x).",
            "Q E|Outil précédent et suivant.",
            "1-9 0 - = \\ [ ] ;|Choisir l'outil 1 à 16\194\160; ' / ` de 17 à 19 (SURVIVRE).",
            "Z C|Tourner la vue (aussi X + Q E).     V\194\160: ISO / PLAN.",
            "P , .|Pause, plus lent, plus rapide.     CTRL+S\194\160: sauvegarde rapide.",
            "TAB|Avec une souris\194\160: défiler, ou cliquer pour zoomer (voir SOURIS).",
        },
        {
            "Souris (périphérique v32mouse)\194\160: dans l'émulateur, emplacement Gamepad 4. Ses boutons apparaissent à droite quand elle bouge.",
            "",
            "POINTEUR|Le curseur de case le suit, dans les deux vues.",
            "CLIC GAUCHE|Construit ou améliore un bâtiment du type de l'outil\194\160; glisser trace. Aussi barre d'outils et menus. START > CLIC SOURIS > SÉLECTIONNE\194\160: un clic simple choisit seulement la case.",
            "CTRL+CLIC|Construit, et Ctrl+glisser trace, dans les deux modes.",
            "MAJ+CLIC|Améliore ce qui est sous le pointeur, avec n'importe quel outil.",
            "TAB+BOUGER|Tab maintenu\194\160: bouger le pointeur fait défiler la vue.",
            "TAB+CLIC|Tab maintenu\194\160: clic gauche zoome, clic droit dézoome.",
            "CLIC DROIT|Infos\194\160; retour dans les menus. Glisser avec lui, ou pousser le pointeur contre un bord de l'écran, fait défiler la carte.",
            "CLIC MOLETTE|Choisit l'outil du bâtiment sous le pointeur.",
            "BOUTONS|MENU, BÂTIR, INFOS, CALQUE, VUE, PAUSE, ROT. < > (vue ISO), ZOOM + -.",
        },
        {
            "À deux, on bâtit une colonie sur un seul écran\194\160: 1 JOUEUR, sur l'écran titre, le change. Chaque joueur appuie ensuite sur une manette (emplacements 1 et 2 de l'émulateur), ou sur le clavier ou la souris, qui vont ensemble à un seul joueur.",
            "#À CHACUN",
            "Un curseur avec une étiquette numérotée, 1 ou 2, et un outil\194\160: les mêmes numéros sont sur la barre d'outils.",
            "#EN COMMUN",
            "Les crédits, la vue, les calques et les panneaux d'infos, qui montrent la case du dernier à les demander. Celui qui ouvre un menu s'en sert seul, et la colonie attend pendant ce temps.",
            "#L'ÉCRAN",
            "Les deux curseurs y restent toujours. La vue les suit\194\160; quand ils sont trop éloignés, ils s'arrêtent\194\160: dézoomez (Y + BAS, F, ZOOM -) pour continuer. Zoomer est refusé si les deux n'y tiennent pas.",
            "Le tutoriel est pour un joueur. Une colonie sauvegardée se joue seul ou à deux.",
        },
    }
    HELP_FOOT_FIRST = { "A page suivante   B retour   GAUCHE DROITE pages",
                        "Entrée page suivante   Retour arrière retour   GAUCHE DROITE pages",
                        "Clic page suivante   Clic droit retour" }
    HELP_FOOT_LAST = { "A ou B retour   GAUCHE page précédente",
                       "Entrée ou Retour arrière retour   GAUCHE page précédente",
                       "Clic retour" }
end
