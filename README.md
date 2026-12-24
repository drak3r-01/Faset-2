# Faset 2

Bataille de boules de neige à la première personne, rapide et sans installation. Seul contre des bots, ou à plusieurs en réseau local et par Internet, en mêlée générale, par équipes ou en se disputant une zone. Dix maps, de la forteresse enneigée à la plage, au Far West et à la lune, et cinq classes.

## Commandes

Les touches suivent leur position : ZQSD sur un clavier AZERTY, WASD sur un QWERTY.

| Touche | Action |
|---|---|
| ZQSD | Se déplacer |
| Espace | Sauter |
| Maj ou Ctrl | Glisser en courant, se baisser à l'arrêt |
| Clic gauche | Lancer une boule (maintenir pour enchaîner) |
| Clic droit maintenu | Grosse boule, avec dégâts de zone |
| R | Refaire des boules |
| A ou F | Pouvoir de ta classe |
| 1 à 5 | Changer de classe en attendant de revenir |
| E | Dresser un mur de neige |
| Tab | Scores |
| Échap | Pause |

Glisser puis sauter garde l'élan, surtout en descente. En l'air, le Lutin peut sauter une seconde fois.

## Classes

| Classe | Atout permanent | Pouvoir |
|---|---|---|
| Lutin | Rapide, double saut | **Ruée** : File comme une flèche dans la direction où tu cours. |
| Yéti | Très résistant | **Séisme** : Frappe le sol : blesse et projette tous les ennemis proches. |
| Artilleur | Grosses boules deux fois plus vite | **Rafale** : Quelques secondes de tir ultra rapide, sans recharger. |
| Bâtisseur | Murs deux fois plus souvent, 10 boules | **Sentinelle** : Pose un bonhomme de neige qui tire tout seul sur les ennemis. |
| Fée des glaces | Ses boules ralentissent | **Givre** : Gèle une zone : les ennemis y ralentissent, toi et tes alliés y guérissez. |

## Jouer à plusieurs

- **Même réseau** : un joueur choisit « Créer une partie à plusieurs », les autres la voient dans « Rejoindre une partie ».
- **Par Internet** : l'hôte met « Ouvrir à Internet » sur « Oui ». Si sa box accepte, l'adresse à donner s'affiche dans le menu pause. Sinon, il faut rediriger le port **UDP 27015** vers son PC.

## Ajouter une map

Un fichier texte à déposer dans un dossier : voir [docs/MAPS.md](docs/MAPS.md).

## Développement

Godot **4.7.2**, sans aucune scène à éditer : tout est construit par les scripts.

| Dossier | Contenu |
|---|---|
| `scripts/` | Partie (`game.gd`), joueur, bots, réseau, menus |
| `scripts/world/` | Relief, objets, météo, effets |
| `shaders/` | Eau, ciel, sol, décor |
| `maps/` | Les maps |
| `art/` | Textures peintes d'origine |
| `assets/` | Textures et sons du jeu, fabriqués par `tools/make_assets.py` et `tools/make_biomes.py` |
| `models/` | Plus de 70 modèles 3D, fabriqués par `tools/models/` |
| `tests/` | Tests et captures d'écran |

```sh
godot --path .                               # jouer
godot --headless --import                    # une fois, après un clone
godot --headless res://tests/run.tscn        # tests : une partie de bots par map
tools/build.sh                               # versions Windows, Linux et macOS
python3 tools/make_assets.py                 # régénérer textures et sons
```

Police : Lilita One, licence OFL ([texte](assets/font_OFL.txt)).
