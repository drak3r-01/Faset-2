# Faset 2

Bataille de boules de neige à la première personne, rapide et sans installation. Seul contre des bots, ou à plusieurs en réseau local et par Internet, en mêlée générale ou par équipes.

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
| E | Dresser un mur de neige |
| Tab | Scores |
| Échap | Pause |

Glisser puis sauter garde l'élan, surtout en descente.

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
| `assets/` | Textures et sons du jeu, fabriqués par `tools/make_assets.py` |
| `models/` | Modèles 3D (chalet, télésiège, rochers), fabriqués par `tools/models/` |
| `tests/` | Tests et captures d'écran |

```sh
godot --path .                               # jouer
godot --headless --import                    # une fois, après un clone
godot --headless res://tests/run.tscn        # tests : une partie de bots par map
tools/build.sh                               # versions Windows, Linux et macOS
python3 tools/make_assets.py                 # régénérer textures et sons
```

Police : Lilita One, licence OFL ([texte](assets/font_OFL.txt)).
