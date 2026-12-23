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
| `forest` | Densité de la forêt autour, de 0 à 2 |
| `shapes` | Liste de formes, appliquées dans l'ordre |

Une forme amène le sol à la hauteur `y` :

- **Colline, plateau ou creux** : `pos` avec `radius`, ou `pos` avec `size` et `rot`.
- **Chemin, rampe ou rivière** : `points` (liste de `[x, y, z]`) avec `width`.

Options : `blend` (largeur de la pente ; compte au moins 1,5 fois le dénivelé pour qu'on puisse la monter), `rough` (bord irrégulier), `keep` (part des bosses conservée, 0 = lisse), `path` (aspect de neige tassée, de 0 à 1).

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

| `type` | Réglages |
|---|---|
| `box` | `pos`, `size` [l, h, p], `mat`, `rot`, `color` |
| `cylinder` | `pos`, `radius`, `height`, `mat` |
| `bridge` | `from`, `to`, `width`, `mat`, `rails` |
| `stairs` | `from` (bas), `to` (haut), `width`, `mat` |
| `platform` | `pos`, `size`, `height`, `mat`, `open` : côtés sans rambarde parmi `n` `s` `e` `o` |
| `wall` | Rempart : `from`, `to`, `top` (altitude du dessus), `thick`, `gate` (largeur du passage), `gate_top` |
| `tower` | `pos`, `radius`, `height`, `roof`, `roof_color` |
| `cabin` | `pos`, `size`, `rot`, `open` (on peut entrer), `color`, `roof_color`, `chimney`, `lights` |
| `igloo` | `pos`, `radius`, `rot` |
| `fence` | `from`, `to` |
| `pine`, `bigtree`, `crystal`, `snowman`, `gift`, `candy` | `pos`, `scale`, `rot` |
| `rock` | `pos`, `radius`, `height`, `mat` (`"ice"` pour un iceberg) |
| `floe` | Plaque de glace flottante : `pos`, `radius`, `top` |
| `lamp`, `campfire` | `pos` |
| `lights` | Guirlande : `from`, `to`, `dy` (hauteur), `sag` |
| `crate` | `pos`, `size_m`, `rot` |
| `cable` | Télésiège : `from`, `to`, `pylons`, `height` |
| `banner` | `pos`, `height`, `color` (et `color2` pour la copie en miroir) |

Matières (`mat`) : `wood`, `stone`, `brick`, `rock`, `ice`, `snow`, `roof`, `plain`, `clean`, `glow`.

## Vérifier sa map

Depuis le dépôt, une fois la map copiée dans `maps/` : `godot --headless res://tests/run.tscn`. Des bots y jouent une minute, et le test signale les points d'apparition isolés.
