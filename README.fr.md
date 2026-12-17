# ARCAVITA (français)

> Traduction partielle : cette page résume la partie joueur. La documentation technique complète (code, outils, format de la
> carte, performances) n'existe qu'en anglais : [README.md](README.md). Les textes français du jeu n'ont pas été relus par un
> francophone natif.

Un jeu de gestion de colonie pour la console Vircon32, écrit en Lua avec **v32lua**. Bâtissez une ville sous un dôme dans l'un
de cinq lieux hostiles, gardez-la en vie (air et énergie) et défendez le dôme. La colonie est en **vue isométrique** ; la vue
de dessus est à un élément de menu.

| Lieu | Dôme | Énergie / air | Menaces |
|---|---|---|---|
| **Fosse abyssale** | bulle sur le fond marin | prises thermiques / champs de nodules | léviathans, séismes, brèches |
| **Orbite haute** | anneau de bouclier | panneaux solaires / hydroponie | météores, pirates, éruptions solaires |
| **Lune Braise** | dôme thermique | centrales géothermiques / craqueurs d'O2 | éruptions, vers de magma, séismes |
| **Gouffre profond** | dôme dans la caverne | prises de cristal / poumons de spores | éboulements, essaims, gaz toxiques, secousses |
| **Jungle verte** | dôme serre | éoliennes / filtres à pollen | pluies de bardanes, gobe-mouches qui marchent, lianes, floraisons |

## Comment jouer

**TUTORIEL**, sur l'écran titre, est le meilleur début : vingt courtes leçons dans une vraie colonie, avec les touches du périphérique
utilisé (manette, clavier ou souris) et des cases vertes qui montrent où ; une flèche jaune désigne ce qu'il faut faire maintenant (l'outil ou la case). START > **TUTORIEL...** passe une leçon ou y met fin ; la
colonie est à vous ensuite.

La manette suffit ; clavier et souris sont possibles. La progression est sauvegardée sur la carte mémoire (12 emplacements).

* **Croix directionnelle** : déplace le curseur d'une case. **A** : construit avec l'outil ou améliore un bâtiment de son type.
  **B** : infos (appui bref) et rapport de la colonie. **L / R** : outil précédent / suivant. **X** : menu de construction ;
  **X** maintenu + **L / R** tourne la vue, **HAUT / BAS** bascule entre vue de dessus et ISO. **Y** : calques ; **Y** maintenu +
  **HAUT / BAS** zoome. **START** : options (vitesse, taxes, agrandir le dôme, catastrophes, sauvegarde, chargement, vue, volume,
  clic souris, clavier/souris, **langue**, quitter).
* Clavier : flèches ou WASD, Entrée/Espace construit, **U** améliore, **M** ouvre les options, **Retour arrière** revient, **Ctrl+S** sauvegarde.
* Souris : la barre de boutons à droite (MENU, BÂTIR, INFOS, CALQUE, VUE, PAUSE, ROT., ZOOM), clic gauche pour construire.
* **SURVIVRE** (bêta) : votre colonie, comme dans BÂTIR, sous les vagues de DÉFENDRE. La ville suit les règles de BÂTIR, les canons celles de DÉFENDRE
  (ni entretien ni couloir). Trois minutes avant la première vague ; les comptes se règlent une fois par an, et seul le noyau peut faire perdre la colonie.
* **Deux joueurs** : la troisième ligne du titre. Chacun appuie sur ce qu'il va utiliser (manette 1, manette 2, ou clavier et souris ensemble) et a son curseur
  numéroté et son outil ; la vue est commune et le zoom manuel. Les deux curseurs restent à l'écran : pour s'éloigner plus, dézoomez.
* Les **couloirs** portent tout depuis le **noyau** ; un **bâtiment** ne fonctionne que s'il touche un couloir relié au noyau.
  Les **zones** (habitat, ateliers, marchés) croissent seules s'il y a de la demande, de l'énergie, de l'air et de la valeur au sol.
* La monnaie est le **crédit** (`12 345 cr`). Douze mois de dette, ou une dette de plus de 8 000 cr, et la colonie est perdue.

## Langue

Sur l'écran titre, **GAUCHE / DROITE** (ou un clic sur le nom) passent de ENGLISH à ESPAÑOL et à FRANÇAIS. Dans une colonie, c'est la
ligne **LANGUE** du menu START. Le choix est gardé sur la carte mémoire avec les autres réglages ; sans carte, il vaut pour la
session. Fonctionnement des textes, lettres accentuées (UTF-8) et ajout d'une langue : section *Languages* de [README.md](README.md).
