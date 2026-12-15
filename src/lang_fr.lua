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

    -- -------------------------------------------------------- tools and buildings
    TOOL_NAME = { "DÉMOLIR", "COULOIR", "ZONE HABITAT", "ZONE ATELIERS", "ZONE MARCHÉ",
                  "", "", "CLINIQUE", "POSTE DE GARDE", "BAIE RÉPARATION", "JARDIN", "TOURELLE", "PYLÔNE BOUCLIER",
                  "BATTERIE MISSILES", "TOUR ANTIAÉRIENNE", "BOBINE TESLA" }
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
                  "Pulse et ralentit tout ce qui approche du bord." }

    TYPE_NAME = { "VIDE", "COULOIR", "HABITAT", "ATELIER", "MARCHÉ", "", "", "CLINIQUE",
                  "POSTE DE GARDE", "BAIE RÉPARATION", "JARDIN", "TOURELLE", "PYLÔNE BOUCLIER", "NOYAU", "DÉCOMBRES",
                  "BATTERIE MISSILES", "TOUR ANTIAÉRIENNE", "BOBINE TESLA" }
    LEVEL_NAME = { "parcelle zonée", "faible densité", "densité moyenne", "forte densité" }

    TXT_TIER = { "", " Niveau 2", " Niveau 3" }
    TXT_TIER_SHORT = { "Niveau 1", "Niveau 2", "Niveau 3" }
    TYPE_LVL_NAME = {
        false, false, false, false, false, false, false,
        { "CLINIQUE", "HÔPITAL", "CENTRE MÉDICAL" },
        false, false,
        { "JARDIN", "PLACE", "GRANDE PLACE" },
        false, false, false, false, false, false, false }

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
               { "portée 150, dég. 5, ralentit", "portée 170, dég. 8, ralentit" } }

    DEF_NAME = { "Rayon", "Missile", "Antiaérien", "Pulsation" }

    -- -------------------------------------------------------- the build tree
    TXT_UNLOCKED = "DÉBLOQUÉ\194\160: "
    UNLOCK_NAME = { "AMÉLIORATIONS NIVEAU 2", "AMÉLIORATIONS NIVEAU 3", "BATTERIE MISSILES", "TOUR ANTIAÉRIENNE", "BOBINE TESLA" }

    TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                 "1\194\160000 col. + RÉPARATION", "250 col. + TOURELLE", "3\194\160000 col. + PYLÔNE" }
    TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                      "1\194\160000 colons et une BAIE RÉPARATION", "250 colons et une TOURELLE", "3\194\160000 colons et un PYLÔNE BOUCLIER" }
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
    TXT_OUTSIDE = "C'est hors du dôme. Agrandissez-le depuis le menu START."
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
    TXT_NEED_ISO = "Passez en vue isométrique (X + BAS) pour pivoter."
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
                  "SÉISME\194\160! Des incendies ravagent la colonie\194\160!", "SECOUSSE\194\160! Des poches de gaz s'échappent dans la colonie\194\160!" }
    MSG_METEOR = "PLUIE DE MÉTÉORES en approche\194\160! Bouclier au maximum\194\160!"
    MSG_ERUPT = "ÉRUPTION VOLCANIQUE\194\160! Des bombes de lave pleuvent sur le dôme\194\160!"
    MSG_PIRATE = "RAID PIRATE\194\160! Des vaisseaux hostiles approchent de l'anneau\194\160!"
    MSG_WORMS = "VERS DE MAGMA\194\160: ils creusent en direction du dôme\194\160!"
    MSG_CAVEIN = "ÉBOULEMENT\194\160! Des rochers tombent sur le dôme\194\160!"
    MSG_CRAWL = "RAMPANTS\194\160: ils escaladent les parois de la caverne\194\160!"
    MSG_GAS = "FUITE DE GAZ\194\160! Des spores toxiques envahissent la colonie\194\160!"
    MSG_FLARE_SOFT = "ÉRUPTION SOLAIRE\194\160! Le bouclier a encaissé le pire."
    MSG_FLARE_HARD = "ÉRUPTION SOLAIRE\194\160! Production solaire divisée par deux pendant 4 mois."
    MSG_FLARE_OVER = "Éruption solaire terminée. Panneaux à pleine puissance."
    MSG_FIRE = { "Une canalisation a éclaté\194\160: inondation dans la colonie\194\160!", "Un incendie industriel s'est déclaré\194\160!",
                 "Un incendie industriel s'est déclaré\194\160!", "Une poche de gaz a explosé dans les ateliers\194\160!" }
    MSG_THREAT_OVER = "Menace écartée. Vérifiez les dégâts."

    TXT_I_OUT = "HORS DU DÔME"
    TXT_I_OUT2 = "Agrandir le dôme pour bâtir."
    TXT_I_NEXT = "Agrandissement\194\160: "
    TXT_DMG = { "INONDATION\194\160!", "EN FEU\194\160!", "EN FEU\194\160!", "GAZ TOXIQUE\194\160!" }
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
    HINT_OUTSIDE = "Hors du dôme\194\160: agrandissez-le depuis le menu START"
    HINT_BUSY = "Occupé\194\160: démolissez-le d'abord (outil 1)"
    HINT_SELECT = "Ctrl+clic construit   (START > CLIC SOURIS\194\160: CONSTRUIT)"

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
    TXT_SLOT_EMPTY = "   - vide -"
    TXT_POP = "hab. "

    EV_NAME = { "LÉVIATHAN", "SÉISME", "PLUIE DE MÉTÉORES", "RAID PIRATE",
                "ÉRUPTION SOLAIRE", "ÉRUPTION VOLCANIQUE", "VERS DE MAGMA", "INCENDIE",
                "ÉBOULEMENT", "RAMPANTS", "FUITE DE GAZ" }

    -- -------------------------------------------------------- the four sites
    BIOME_NAME   = { "FOSSE ABYSSALE", "HAUTE ORBITE", "LUNE DE BRAISE", "GOUFFRE PROFOND" }
    BIOME_SHORT  = { "ABYSSE", "ORBITE", "BRAISE", "GOUFFRE" }
    BIOME_DOME   = { "DÔME BULLE", "ANNEAU BOUCLIER", "DÔME THERMIQUE", "DÔME CAVERNE" }
    BIOME_DESC1  = { "Une bulle sous pression au fond de la mer, à 3 km.",
                     "Un anneau orbital tenu par un champ de force.",
                     "Un dôme refroidi sur une lune de roche en fusion.",
                     "Une voûte de verre dans un gouffre de pierre ardente." }
    BIOME_DESC2  = { "Prises thermiques puissantes. Champs de nodules lents.",
                     "Panneaux solaires faibles mais propres. Gare aux éruptions.",
                     "Centrales géo chaudes et sales. L'air est rare.",
                     "Capteurs cristal propres mais faibles. Spores à foison." }
    BIOME_THREAT = { "Menaces\194\160: léviathans, séismes, brèches dans la coque.",
                     "Menaces\194\160: pluies de météores, pirates, éruptions solaires.",
                     "Menaces\194\160: éruptions, vers de magma, séismes.",
                     "Menaces\194\160: éboulements, rampants, fuites de gaz, secousses." }
    POWER_NAME = { "PRISE THERMIQUE", "PANNEAU SOLAIRE", "CENTRALE GÉO", "CAPTEUR CRISTAL" }
    AIR_NAME   = { "CHAMP NODULES", "HYDROPONIE", "EXTRACTEUR D'O2", "POUMON À SPORES" }
    AIR_DESC   = { "Des nodules séparent l'eau de mer en oxygène noir.",
                   "Des bacs sous verre changent la lumière en air.",
                   "Extrait l'oxygène de la roche\194\160: rare et chaud.",
                   "Un champignon lumineux souffle de l'air en caverne." }

    -- -------------------------------------------------------- title, site and game over screens
    TXT_TAGLINE = "UNE COLONIE SOUS VERRE"
    TXT_T_ITEMS = { "NOUVELLE COLONIE", "CONTINUER", "COMMENT JOUER" }
    TXT_S_CHOOSE = "CHOISISSEZ UN SITE"
    TXT_S_KEYS = "A démarrer   B retour   GAUCHE/DROITE choisir"
    TXT_L_TITLE = "COLONIE PERDUE"
    TXT_L_1 = "La colonie a fait faillite et a été abandonnée."
    TXT_L_SURV_A = "A survécu "
    TXT_L_SURV_B = " ans, "
    TXT_L_SURV_C = " mois."
    TXT_L_PEAK = "Population maximale "
    TXT_L_PRESS = "Appuyez sur A"

    -- -------------------------------------------------------- help
    HELP_TITLE = { "COMMENT JOUER", "LIRE L'ÉCRAN", "L'ARBRE DE CONSTRUCTION", "MANETTE", "CLAVIER", "SOURIS" }
    HELP_LH = { 13, 14, 13, 14, 13, 13 }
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
            "1-9 0 - = \\ [ ] ;|Choisir l'outil 1 à 16 (le menu de construction les liste).",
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
    }
    HELP_FOOT_FIRST = "A page suivante   B retour   GAUCHE DROITE pages"
    HELP_FOOT_LAST = "A ou B retour   GAUCHE page précédente"
end
