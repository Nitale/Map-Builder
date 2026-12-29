# Guide d'utilisation

## 1 - Pré-requis

- [Auto hot key V2](https://www.autohotkey.com/v2/)

###  Bouton Replay

L'image utilisée par le script doit être une capture récente du bouton Replay dans le jeu (Pour avoir la fenêtre lancer une map et perdre).

Exemple :

![Bouton Replay actuel](images/replay_button.png)

***Fais une capture du bouton Replay dans le jeu pour ta résolution (comme l'exemple ci-dessus), puis remplacer le fichier `images/replay_button.png` par cette nouvelle capture.***

###  Compte principal

***Lancer le compte principal de DD2 en premier***. Le script utilise la liste des fenêtres DD2 pour identifier ce compte comme fenêtre principale.

###  Lancement du script

***D'abord voir la section 2 à moins que tu ne fasses ton propre build !***

- Lancer le fichier `builder-script.ahk`.
- Vérifier que quand tu appuies sur la touche numpad1, tu actives bien le compte main, sinon ça ne fonctionnera pas.
- Normalement commencer avec un autre personnage que le Mercenary (normalement ça fonctionne aussi si on commence mercenary). 
- Au début de la map Wild Westival, appuyer sur `F10` pour lancer le script.

Je propose dans la section suivante une séquence fixe pour Wild Westival en C9. Pour modifier cette séquence ou les timers associés, modifier le fichier `Maps/Wild Westival/wild-westival.ahk` ; les commentaires présents dans ce fichier permettent de se repérer.

### Réglages du Map Builder

Le fichier `map-builder.ini` contient les réglages principaux, ***modifie le pour tes paramètres*** :

| Réglage | Défaut | Description
| --- | --- | --- |
| `TimeBetweenKeys` | `1000` ms | Temps d'attente entre les actions pour le build |
| `LoadingMapWaitTimer` | `45000` ms | Temps d'attente avant de build après avoir appuyé sur replay |
| `UpgradeKey` | `t` | Touche d'upgrade pour le main |
| `GiveManaKey` | `m` | Touche de don mana pour les alts |
| `RespawnKey` | `l` | Touche de respawn pour les alts |
| `LavamancersOnAlts` | `false` | Si tu joues lavamancer sur les alts, pour les enfouirs près des tours, voir [Alts Accounts](#alts-accounts) |
| `MapToBuild` | `Wild Westival` | Nom de la map à sélectionner. Il doit correspondre à une entrée de `mapBuilderFunctions` (début du fichier `src/map-builder-control.ahk`)  |

## 2 - Héros à jouer et positions à mettre

### Séquence fixe

La séquence utilisée par le script est définie dans `Maps/Wild Westival/wild-westival.ahk`. Pour modifier l'ordre des actions ou leurs timers, éditer ce fichier en s'aidant des commentaires qui repèrent les différentes étapes.

Voici mes placements de héros et le build que je joue pour Wild Westival. ***Les shards de vitesse de déplacements sont importantes pour avoir le même build*** (vous pouvez adapter les mods/shards des tours avec ce qui vous arrange mais pas la position des héros, ou alors modifier le fichier `Maps/Wild Westival/wild-westival.ahk`):

### Compte Main

#### touche `F1` : Lavamancer

Lavamancer avec ***100% tenacity (important)*** et les shards ***radiant power***, ***radiant rate*** et ***radiant critical power***.

#### touche `F2` : Monk

##### Boost Aura

| Shards |
| --- |
| All for one |
| Mass Destruction |
| Destruction |

#### touche `F3` : Hunter

##### Wolf Pylon

| Shards |
| --- |
| Werewolf General |
| Range Pylon |
| Destructive pylon |

#### touche `F4` : Mercenary

Avec la shard ***Speed Boost et les poins ascension en vitesse***.

##### Nether Archer anti roller

| Mods | Shards |
| --- | --- |
| Anti-goblin | All for one |
| Anti-miniboss | Ghastly Curse |
| Def rate | Destruction |

##### EAC

| Mods | Shards |
| --- | --- |
| Jack Of All stats | Overcharge |
| Def rate | Mass Destruction |
| Piercer | Destruction |

### Alts Accounts

Je joue des lavamancers avec ***100% tenacity (important)*** et les shards ***radiant power***, ***radiant rate*** et ***radiant critical power***. ***Tranquil Haste*** et ***Speed Boost*** pour le déplacement près des tours. Si l'option `LavamancersOnAlts=true` dans `map-builder.ini`, les lavamancers alts vont se déplacer près des tours et s'enfouir, sinon ils ne vont rien faire (`LavamancersOnAlts=false`).

### Autres tips

Votre inventaire va se remplir et bloquer les emplacements pour looter des motes tokens. ***Pour farmer longtemps je recommande de mettre des emplacements à 1 token et 1 motes dans votre inventaire*** pour les réserver. Vous pouvez aller au coffre pour le faire avec ctrl + click (c'est écrit dans l'interface du jeu).

## Ajouter une nouvelle map

1. Créer un fichier `.ahk` dans `Maps/<nom de la map>/`, en utilisant `Maps/Wild Westival/wild-westival.ahk` comme exemple.
2. Dans ce fichier, écrire une fonction contenant la séquence de construction de la nouvelle map.
3. Importer le fichier dans `builder-script.ahk` avant `src/map-builder-control.ahk`.
4. Ajouter son nom et sa fonction dans `mapBuilderFunctions`, dans `src/map-builder-control.ahk`. Par exemple :

   ```ahk
   mapBuilderFunctions := Map(
       "Wild Westival", PlaceMultiEACOnCarnival,
       "Nom de la nouvelle map", NomDeLaNouvelleFonction
   )
   ```

5. Mettre le nom de la map dans `MapToBuild` dans `map-builder.ini`. Ce nom doit correspondre exactement à une clé de `mapBuilderFunctions`. `RunMapBuilderAction` résout automatiquement la fonction enregistrée.