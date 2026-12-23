# Créer une map

Une map est un seul fichier texte `.json`. Pas besoin de Godot.

1. Copie [`exemple_map.json`](exemple_map.json) et renomme-le.
2. Pose-le dans un dossier `maps` à côté du jeu (`Faset2.exe`). Sur Mac, utilise le dossier de données : `~/Library/Application Support/Godot/app_userdata/Faset 2/maps`.
3. Relance l'écran « Jouer » : la map est dans la liste.

Le jeu calcule tout seul les chemins des bots, la forêt autour, les montagnes et la météo. En multijoueur, seul l'hôte a besoin du fichier : il est envoyé aux autres.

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
| `mirror` | `true` : chaque objet et point d'apparition est recopié par demi-tour, pratique en équipes. Le relief, lui, n'est pas recopié |
| `water` | `{"level": -1.5}` pour de l'eau, avec `"frozen": true` pour de la glace qui glisse |

## Relief : `terrain`

| Clé | Rôle |
|---|---|
| `bumps` | Hauteur des petites bosses naturelles |
| `horizon` | `"mountains"`, `"valley"` (sommet au-dessus du vide) ou `"sea"` |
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
| `pine`, `birch`, `bush`, `stump`, `crystal` | `pos`, `scale` |
| `rock` | `pos`, `radius`, `height`, `mat` (`"ice"` pour un bloc de glace) |
| `cliff` | Muraille de rochers : `from`, `to`, `height`, `thick`, `mat` |
| `logs` | `pos`, `length` |
| `floe` | Plaque de glace flottante : `pos`, `radius`, `top` |

### Petit décor et couverts

`crate` (`size_m`), `barrel` (`mat`: `"metal"`), `hay`, `sled`, `stall`, `table`, `bench`, `fountain`, `well`, `train`, `tent`, `snowmobile`, `skis`, `signpost`, `nutcracker`, `snowman`, `bigtree`, `gift`, `candy`, `lamp`, `campfire`, `banner` : `pos`, `rot`, et selon les cas `scale`, `color`, `height`. En miroir, `color2` donne la couleur de la copie.

`lights` (guirlande) et `bunting` (fanions) : `from`, `to`, `dy` (hauteur).

Matières (`mat`) : `wood`, `plaster`, `brick`, `stone`, `rock`, `metal`, `cobble`, `ice`, `snow`, `roof`, `plain`, `clean`, `glow`.

## Quelques règles de level design

Ce sont celles des cinq maps du jeu :

- **Trois couloirs** entre les équipes, de hauteurs différentes, reliés au moins à trois endroits.
- **Une position forte au centre**, avec trois accès ou plus pour qu'on ne puisse pas s'y enfermer.
- **Un couvert tous les 6 à 8 m**, et pas de ligne de tir de plus de 35 m.
- **Jamais de cul-de-sac** : chaque escalier, pont ou maison a une sortie.
- **Un grand repère visible de partout** (clocher, mât, antenne) pour s'orienter.

## Vérifier sa map

Depuis le dépôt, une fois la map copiée dans `maps/` : `godot --headless res://tests/run.tscn`. Des bots y jouent une minute, et le test signale les points d'apparition isolés, les objets qui flottent et les escaliers qui ne mènent nulle part.
