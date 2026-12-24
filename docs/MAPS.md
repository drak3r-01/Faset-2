# Créer une map

Une map est un seul fichier texte `.json`. Pas besoin de Godot.

1. Copie [`exemple_map.json`](exemple_map.json) et renomme-le.
2. Pose-le dans un dossier `maps` à côté du jeu (`Faset2.exe`). Sur Mac, utilise le dossier de données : `~/Library/Application Support/Godot/app_userdata/Faset 2/maps`.
3. Relance l'écran « Jouer » : la map est dans la liste.

Le jeu calcule tout seul les chemins des bots, la forêt autour, les montagnes et la météo. En multijoueur, seul l'hôte a besoin du fichier : il est envoyé aux autres.

Pour lui donner une image dans le menu, pose à côté un fichier `.png` du même nom (480 x 270 suffit).

Si une map n'apparaît pas, lance le jeu depuis un terminal : l'erreur s'affiche avec la ligne en cause.

## Se repérer

- Les distances sont en mètres et le centre de la map est `[0, 0]`.
- `x` va vers la droite (est), `z` vers le bas du plan (sud), `y` vers le haut.
- `[x, z]` pose l'objet **sur le sol**. `[x, y, z]` impose la hauteur.
- `rot` est un angle en degrés. `color` est une couleur du type `"ff8a70"`.
- Un joueur mesure 1,80 m, saute environ 1,50 m et court à 8,6 m/s.

## Réglages généraux

| Clé | Rôle |
|---|---|
| `name` | Nom affiché (obligatoire) |
| `size` | Largeur et longueur de la zone de jeu, de 40 à 220. Au-delà, le décor continue mais le blizzard gèle le joueur |
| `about` | Une phrase affichée sous la map dans le menu |
| `biome` | Climat : `snow` (par défaut), `island`, `west`, `japan`, `fair` ou `moon`. Il décide du sol, des arbres, du ciel, des sons et des particules. Sur la lune, on saute plus haut |
| `mirror` | `true` : chaque objet et point d'apparition est recopié par demi-tour, pratique en équipes. Le relief, lui, n'est pas recopié |
| `water` | `{"level": -1.5}` pour de l'eau, avec `"frozen": true` pour de la glace qui glisse |

## Relief : `terrain`

| Clé | Rôle |
|---|---|
| `bumps` | Hauteur des petites bosses naturelles |
| `horizon` | `"mountains"`, `"valley"` (sommet au-dessus du vide), `"sea"`, `"mesa"` (canyon), `"hills"` (collines) ou `"craters"` (lune) |
| `horizon_height` | Hauteur des montagnes au loin |
| `forest`, `plants` | Densité de la forêt autour et des plantes dans la map, de 0 à 2 |
| `hamlets` | Nombre de chalets isolés dans le décor autour |
| `shapes` | Liste de formes, appliquées dans l'ordre |

Une forme amène le sol à la hauteur `y` :

- **Colline, plateau ou creux** : `pos` avec `radius`, ou `pos` avec `size` et `rot`.
- **Chemin, rampe ou rivière** : `points` (liste de `[x, y, z]`) avec `width`.

Options : `blend` (largeur de la pente ; compte au moins 1,5 fois le dénivelé pour qu'on puisse la monter), `rough` (bord irrégulier), `keep` (part des bosses conservée, 0 = lisse), `path` (neige tassée, de 0 à 1), `paved` (pavés enneigés, de 0 à 1).

## Ciel et météo : `sky`

| Clé | Rôle |
|---|---|
| `hours` | Heure au début et à la fin de la partie. Le soleil se lève à 7 h et se couche à 17 h |
| `storm` | Tempête minimale et maximale, de 0 à 1. Elle varie pendant la partie |
| `fog` | Brouillard (1 = normal) |
| `aurora` | Aurore boréale la nuit, de 0 à 1 |
| `azimuth`, `sun_height` | Direction et hauteur maximale du soleil |
| `tint` | Teinte du ciel |

## Points d'apparition : `spawns`

`{"pos": [x, z], "team": 0}` : équipe 0 (rouge) ou 1 (bleue). Sans `team`, le point sert à tout le monde.

## Bonus et zones

- `bonus` : `{"kind": "gift", "pos": [x, z]}` pour un cadeau surprise, `"cocoa"` pour un chocolat chaud qui soigne. Deux cadeaux et six chocolats suffisent.
- `zones` : `{"pos": [x, z]}`, les endroits que les équipes se disputent en mode « Zone », à tour de rôle. Trois zones loin les unes des autres donnent les parties les plus vivantes. `[x, y, z]` place la zone à l'étage.

Sans ces listes, le jeu place lui-même des bonus et des zones.

## Objets : `objects`

### Bâtiments et passages

| `type` | Réglages |
|---|---|
| `house` | Maison où l'on entre : `size` [largeur, hauteur d'un étage, profondeur], `floors` (1 ou 2, escalier intérieur compris), `doors` et `doors_up` (côtés des portes, par exemple `"sn"`), `balcony`, `mat`, `roof` (`"flat"`), `color`, `roof_color`, `chimney`, `lights` |
| `cabin` | Chalet détaillé de 6 x 6 m, traversable : `pos`, `rot`. Avec `size`, une version simple aux dimensions voulues, qui accepte aussi `open`, `color`, `roof_color` |
| `church` | Église traversante et son clocher |
| `tunnel` | `from`, `to`, `width`, `height`, `top` (altitude du dessus, praticable). À poser dans une tranchée faite avec une forme `points` |
| `bridge` | `from`, `to`, `width`, `mat`, `rails` |
| `stairs` | `from` (bas), `to` (haut), `width`, `mat`, `rails` |
| `platform` | `pos`, `size`, `height`, `mat`, `rails`, `open` : côtés sans rambarde |
| `wall` | Rempart : `from`, `to`, `top` (altitude du dessus), `thick`, `gate` (largeur du passage), `gate_top`, `crenels` |
| `tower` | `pos`, `radius`, `height`, `roof`, `roof_color` |
| `arch` | `pos`, `width`, `height`, `mat` |
| `ship` | Navire de 22 m : pont accessible par le milieu (deux côtés) et par la poupe, passage sous le pont |
| `cable` | Télésiège avec ses deux gares : `from`, `to`, `pylons` |
| `container` | `length`, `open` (traversable), `color` |
| `radar`, `antenna`, `crane`, `igloo` | `pos`, `radius` ou `height`, `rot` |
| `ruin`, `fence` | `from`, `to`, `height` |
| `box`, `cylinder` | Formes simples : `size` ou `radius` et `height`, `mat` |

Les côtés s'écrivent `n`, `s`, `e`, `o`, dans le repère de l'objet avant rotation (`s` est la façade).

### Nature

| `type` | Réglages |
|---|---|
| `tree` | `pos`, `scale`, `kind` : `pine0`, `pine1`, `spruce`, `laden`, `young`, `snag`, `larch`, `birch0` à `birch2`, `fir0`, `fir1`, `palm0` à `palm2`, `banana`, `broadleaf`, `autumn`, `poplar`, `cherry0`, `cherry1`, `maple`, `bamboo`, `cactus0`, `cactus1`, `deadwood`. Sans `kind`, un arbre du climat au hasard |
| `plant` | Plante sans obstacle : `kind` parmi `flowers`, `fern`, `tropic`, `agave`, `bush`, `shrub`, `azalea`, `hibiscus`... |
| `pine`, `birch`, `bush`, `stump`, `crystal` | `pos`, `scale` |
| `rock` | `pos`, `radius`, `height`, `mat` (`"ice"` pour un bloc de glace) |
| `cliff` | Muraille de rochers : `from`, `to`, `height`, `thick`, `mat` |
| `logs` | `pos`, `length` |
| `floe` | Plaque de glace flottante : `pos`, `radius`, `top` |

### Petit décor et couverts

`crate` (`size_m`), `barrel` (`mat`: `"metal"`), `hay`, `sled`, `stall`, `table`, `bench`, `fountain`, `well`, `train`, `tent`, `snowmobile`, `skis`, `signpost`, `nutcracker`, `snowman`, `bigtree`, `gift`, `candy`, `lamp`, `campfire`, `banner` : `pos`, `rot`, et selon les cas `scale`, `color`, `height`. En miroir, `color2` donne la couleur de la copie.

`lights` (guirlande) et `bunting` (fanions) : `from`, `to`, `dy` (hauteur).

### Modèles 3D

Chacun se pose avec `pos` et `rot`, dans n'importe quel climat. La façade regarde le sud (`+z`). Les sols, escaliers et passages sont praticables.

| Univers | `type` | Description |
|---|---|---|
| Noël et neige | `townhouse_red`, `townhouse_green`, `townhouse_blue` | Maison à colombages de 7 x 6,4 m, traversable, étage et balcon |
| Noël et neige | `stall_red`, `stall_green` | Étal de marché de Noël |
| Noël et neige | `lodge` | Grand chalet-hôtel, 13 x 9 m : hall traversable, double escalier, étage à galerie, terrasse sur toute la façade |
| Noël et neige | `sleigh` | Traîneau du Père Noël et ses quatre rennes, 9 m le long de X : gros couvert central |
| Noël et neige | `gingerbread` | Maison de pain d'épices géante, 6 x 5 m, traversable |
| Noël et neige | `castle_keep` | Donjon, 11 x 11 m et 14 m de haut : quatre portes, salle basse, escalier vers une terrasse crénelée |
| Noël et neige | `catapult` | Catapulte à boules de neige, 4 m |
| Noël et neige | `icebreaker` | Brise-glace rouge, 26 m le long de X, pont à 2,8 m : deux passerelles, timonerie, passage couvert en cale |
| Noël et neige | `snow_fort` | Fortin de neige en arc, 6 m : couvert à créneaux et tas de boules |
| Noël et neige | `giant_gift` | Cadeau géant, 2,2 m : couvert plein |
| Île | `tiki_bar` | Bar de plage rond, ouvert de partout : comptoir solide et toit de paille. Diamètre 7 m |
| Île | `tiki_hut` | Paillote carrée sur pilotis, 6 x 6, traversable, terrasse à 1,2 m et deux escaliers |
| Île | `lifeguard` | Tour de sauveteur : cabane sur pilotis à 2,4 m, grande rampe |
| Île | `galleon` | Galion échoué, 22 m le long de X, brisé au milieu : on traverse par la brèche, on monte par le pont incliné |
| Île | `tiki_statue` | Grand tiki de pierre, 4,5 m, yeux de feu |
| Île | `totem` | Petit totem de bois peint, 2,6 m |
| Île | `parasol` | Parasol et deux transats : petit couvert |
| Île | `surfboards` | Râtelier de planches de surf : couvert debout de 3 m |
| Île | `canoe` | Pirogue à balancier, 6 m le long de X |
| Île | `sandcastle` | Château de sable géant, 7 m : quatre tours, remparts et cour traversable |
| Île | `shark` | Aileron et dos de requin, pour l'eau autour de l'île |
| Far West | `shop_general`, `shop_bank`, `shop_sheriff` | Boutiques de 6,4 x 6 m avec galerie, façade au sud |
| Far West | `saloon` | 10 x 8 m, deux étages : salle traversable, escalier intérieur, balcon sur rue |
| Far West | `water_tower` | Château d'eau : cuve sur pieds et plateforme accessible par une rampe en colimaçon carrée |
| Far West | `windmill` | Éolienne de pompage : pylône et moyeu |
| Far West | `wagon` | Chariot bâché, le long de X : couvert solide, on peut monter dedans |
| Far West | `mine_entrance` | Entrée de mine : portique de bois dans un éperon rocheux, tunnel traversable de 9 m |
| Far West | `locomotive` | Locomotive à vapeur, le long de X, 8 m |
| Far West | `rail_car` | Wagon plat bâché de caisses, le long de X : couvert mi-haut traversable en sautant |
| Far West | `rail_track` | 8 m de voie ferrée le long de X, à mettre bout à bout sur un sol plat |
| Japon | `pagoda` | Pagode à cinq toits, 17 m ; rez-de-chaussée traversable des quatre côtés, étage accessible |
| Japon | `teahouse` | Maison de thé ouverte, 9 x 6,5, véranda tout autour : couloir de combat couvert |
| Japon | `torii` | Grand torii vermillon, 6 m d'ouverture |
| Japon | `red_bridge` | Pont arqué vermillon, 14 m le long de Z, 3 m de large |
| Japon | `stone_lantern` | Lanterne de pierre, 2 m |
| Japon | `garden_wall` | Muret d'enceinte coiffé de tuiles, 6 m le long de X, 2,3 m de haut |
| Japon | `bell_pavilion` | Pavillon de la grande cloche : quatre piliers, plateforme haute, deux escaliers |
| Japon | `koi_stream` | Fontaine de bambou et vasque : petit décor |
| Fête foraine | `booth_shoot`, `booth_candy`, `booth_tickets` | Stands de 4,4 x 3 m, comptoir au sud |
| Fête foraine | `ferris_wheel` | Grande roue : pieds, quai et moyeu à 11 m |
| Fête foraine | `carousel` | Manège : socle et mât |
| Fête foraine | `big_top` | Chapiteau, 17 m de diamètre : quatre entrées, piste centrale en creux de bottes, gradins qui servent de couvert |
| Fête foraine | `fair_gate` | Arche d'entrée illuminée, ouverture de 7 m |
| Fête foraine | `teacup` | Tasse géante sur sa soucoupe : couvert rond où l'on peut se cacher |
| Fête foraine | `coaster` | Montagnes russes, 34 m le long de X : grande bosse, creux et petite bosse. Tout passe au-dessus des têtes, sauf les poteaux |
| Fête foraine | `strongman` | Épreuve de force : le mât et sa cloche, 6 m |
| Fête foraine | `bumper_car` | Auto tamponneuse, le long de X |
| Lune | `moon_dome` | Grand dôme de commandement, 14 m : quatre entrées, mezzanine en anneau, table holographique au centre |
| Lune | `moon_tube` | Couloir pressurisé, 8 m le long de Z, 3 m de large, vitré d'un côté, brèche de l'autre |
| Lune | `moon_hab` | Module d'habitation cylindrique, 9 x 5 m, portes aux deux bouts, échelle de toit en rampe : on se bat dedans et dessus |
| Lune | `rocket` | Fusée sur son pas de tir, 21 m ; passage sous les tuyères, plateforme à 2,2 m |
| Lune | `rover` | Astromobile à six roues, 5 m le long de X, cabine en bulle |
| Lune | `solar_panel` | Panneau solaire orientable, 5 x 3 m : couvert haut |
| Lune | `greenhouse` | Serre bulle, 6 m : deux entrées, bacs de plantes en couvert |
| Lune | `ufo` | Soucoupe volante écrasée, 9 m, plantée de travers : on grimpe dessus |
| Lune | `moon_crate` | Caisse technique, 1,6 m : couvert mi-haut |
| Lune | `lander` | Module d'atterrissage doré, 5 m de haut : on passe entre ses pieds |

Matières (`mat`) : `wood`, `plaster`, `brick`, `stone`, `rock`, `metal`, `cobble`, `ice`, `snow`, `roof`, `plain`, `clean`, `glow`.

## Quelques règles de level design

Ce sont celles des dix maps du jeu :

- **Trois couloirs** entre les équipes, de hauteurs différentes, reliés au moins à trois endroits.
- **Une position forte au centre**, avec trois accès ou plus pour qu'on ne puisse pas s'y enfermer.
- **Un couvert tous les 6 à 8 m**, et pas de ligne de tir de plus de 35 m.
- **Jamais de cul-de-sac** : chaque escalier, pont ou maison a une sortie.
- **Un grand repère visible de partout** (clocher, mât, antenne) pour s'orienter.

## Vérifier sa map

Depuis le dépôt, une fois la map copiée dans `maps/` : `godot --headless res://tests/run.tscn`. Des bots y jouent une minute, et le test signale les points d'apparition isolés, les objets qui flottent et les escaliers qui ne mènent nulle part.
