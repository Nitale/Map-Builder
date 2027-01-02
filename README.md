# Guide d'utilisation

## Table des matières

### Requis

À suivre pour que le script fonctionne.

- [Pré-requis](#1---pré-requis)
  - [Bouton Replay](#bouton-replay)
  - [Compte principal](#compte-principal)
  - [Lancement du script](#lancement-du-script)
  - [Réglages requis](#réglages-requis)
- [Héros à jouer et positions à mettre](#2---héros-à-jouer-et-positions-à-mettre)
  - [Séquence fixe](#séquence-fixe)
  - [Compte Main](#compte-main)
- [Touches requises](#touches-requises)

### Optionnel

À lire selon tes besoins.

- [Réglages optionnels](#réglages-optionnels)
- [Touches optionnelles](#touches-optionnelles)
- [Alts Accounts](#alts-accounts) : jouer des lavamancers sur les alts
- [Faire rejoindre ou inviter les alts](#faire-rejoindre-ou-inviter-les-alts)
  - [Avec le lien Steam](#avec-le-lien-steam--ctrl--j)
  - [Avec le menu du jeu](#avec-le-menu-du-jeu--ctrl--k)
- [Détection du town](#détection-du-town) : éviter de build en ville
- [Les clics tombent à côté des boutons](#les-clics-tombent-à-côté-des-boutons)
- [Autres tips](#autres-tips)
- [Ajouter une nouvelle map](#ajouter-une-nouvelle-map)

## 1 - Pré-requis

- [Auto hot key V2](https://www.autohotkey.com/v2/)
- Je recommande de jouer en Fullscreen Window mode (window mode pour le main ne fonctionnera pas)

###  Bouton Replay

L'image utilisée par le script doit être une capture récente du bouton Replay dans le jeu (Pour avoir la fenêtre lancer une map et perdre).

Exemple :

![Bouton Replay actuel](images/replay_button.png)

***Fais une capture du bouton Replay dans le jeu pour ta résolution (comme l'exemple ci-dessus), puis remplacer le fichier `images/replay_button.png` par cette nouvelle capture.***

Si le script a déjà été utilisé, supprimer aussi `Cache/Replay.ini` pour oublier l'ancienne position.

###  Compte principal

***Lancer le compte principal de DD2 en premier***. Le script utilise la liste des fenêtres DD2 pour identifier ce compte comme fenêtre principale.

###  Lancement du script

***D'abord voir la section 2 à moins que tu ne fasses ton propre build !***

- Lancer le fichier `map-builder.ahk`.
- Vérifier que quand tu appuies sur la touche numpad1, tu actives bien le compte main, sinon ça ne fonctionnera pas.
- Normalement commencer avec un autre personnage que le Mercenary (normalement ça fonctionne aussi si on commence mercenary). 
- Au début de la map Wild Westival, appuyer sur `F10` pour lancer le script.

Je propose dans la section suivante une séquence fixe pour Wild Westival en C9. Pour modifier cette séquence ou les timers associés, modifier le fichier `Maps/wild-westival.ahk` ; les commentaires présents dans ce fichier permettent de se repérer.

### Réglages du Map Builder

Le fichier `map-builder.ini` contient les réglages principaux, ***modifie le pour tes paramètres*** :

#### Réglages requis

À vérifier avant le premier lancement : les touches doivent correspondre à celles de ton jeu, et les temps d'attente à la vitesse de ton PC.

| Réglage | Défaut | Description |
| --- | --- | --- |
| `MapToBuild` | `Wild Westival` | Nom de la map à sélectionner. Il doit correspondre à une entrée de `mapBuilderFunctions` (début du fichier `src/map-builder-control.ahk`)  |
| `UpgradeKey` | `t` | Touche d'upgrade pour le main |
| `GiveManaKey` | `m` | Touche de don mana pour les alts |
| `RespawnKey` | `l` | Touche de respawn pour les alts |
| `TimeBetweenKeys` | `1000` ms | Temps d'attente entre les actions pour le build |
| `LoadingMapWaitTimer` | `45000` ms | Temps d'attente avant de build après avoir appuyé sur replay |

#### Réglages optionnels

Le script fonctionne sans y toucher. À modifier seulement si tu utilises la fonction concernée.

| Réglage | Défaut | Description |
| --- | --- | --- |
| `LavamancersOnAlts` | `false` | Si tu joues lavamancer sur les alts, pour les enfouirs près des tours, voir [Alts Accounts](#alts-accounts) |
| `CheckIfTownBeforeBuild` | `false` | Si `true`, vérifie que tu n'es pas en ville avant de build, voir [Détection du town](#détection-du-town) |
| `ErrorMode` | `Reload` | Que faire quand aucun build n'a été fait depuis 30 minutes ou quand la ville est détectée : `Reload` recharge le script, `Shutdown` éteint le PC, `Recreate` ferme et relance DD2 sur tous les comptes, recrée le lobby de la map choisie dans `MapToBuild`, fait venir les alts et relance le build. La raison et l'heure sont notées dans `Cache/event.log` |
| `SteamInvitelink` | <span style="color:red">à remplir</span> | Lien Steam pour rejoindre le lobby du compte main, utilisé par `Ctrl + J`. Voir [Faire rejoindre ou inviter les alts](#faire-rejoindre-ou-inviter-les-alts) |
| `DirectX` | `DX9` | Version de DirectX utilisée pour relancer DD2 : `DX9` ou `DX11` |
| `SteamPath` | vide | Dossier de Steam. Si vide, le script le trouve tout seul |
| `AltSandboxes` | vide | Noms des sandbox des alts à lancer, séparés par des virgules (ex : `Steam_1, Steam_2, Steam_3`). Si vide, seuls les alts déjà ouverts depuis le lancement du script sont relancés |
| `SandboxiePath` | vide | Chemin vers le `Start.exe` de Sandboxie. Si vide, le script utilise `Sandboxie-Plus\Start.exe` dans `Program Files` |

## 2 - Héros à jouer et positions à mettre

### Séquence fixe

La séquence utilisée par le script est définie dans `Maps/wild-westival.ahk`. Pour modifier l'ordre des actions ou leurs timers, éditer ce fichier en s'aidant des commentaires qui repèrent les différentes étapes.

Voici mes placements de héros et le build que je joue pour Wild Westival. ***Les shards de vitesse de déplacements sont importantes pour avoir le même build*** (vous pouvez adapter les mods/shards des tours avec ce qui vous arrange mais pas la position des héros, ou alors modifier le fichier `Maps/wild-westival.ahk`):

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

### Touches du script

#### Touches requises

Pour vérifier que tout est bien détecté, puis lancer et recharger le script.

| Touche | Action |
| --- | --- |
| `Numpad1` à `Numpad4` | Active la fenêtre DD2 correspondante (`Numpad1` = compte main) |
| `F6` | Teste la détection du bouton Replay et clique dessus |
| `F10` | Active / désactive le Map Builder : lance tout de suite le build de la map choisie dans `MapToBuild`, puis clique sur Replay et recommence à chaque fin de partie |
| `F12` | Recharge le script, à faire après avoir modifié `map-builder.ini` ou ouvert / fermé une fenêtre DD2 |

#### Touches optionnelles

À utiliser selon tes besoins.

| Touche | Action |
| --- | --- |
| `F7` | Teste la détection de la ville, sans cliquer. Voir [Détection du town](#détection-du-town) |
| `F8` | Teste la détection du bouton To Tavern et clique dessus |
| `F9` | Active / désactive le mode Go Tavern : appuie sur `g` toutes les 5 secondes sur le compte main et clique sur le bouton To Tavern dès qu'il est détecté (vérifié toutes les 15 secondes) |
| `Ctrl + F10` | Permer de tester le mode `ErrorMode` `Recreate`. Ferme et relance DD2 sur tous les comptes, crée le lobby de la map choisie dans `MapToBuild`, fait venir les alts et lance le Map Builder |
| `Ctrl + J` | Fait rejoindre le compte main aux alts avec le lien `SteamInvitelink` de `map-builder.ini` (alts lancés avec Sandboxie). Le compte main doit être En ligne sur Steam, sinon le script te prévient. Voir [Faire rejoindre ou inviter les alts](#faire-rejoindre-ou-inviter-les-alts) |
| `Ctrl + K` | Invite tous les alts dans le groupe du compte main, puis accepte les invitations |

`F8` et `F9` utilisent l'image `images/to_tavern.png` : comme pour le bouton Replay, remplace-la par une capture faite à ta résolution et supprime `Cache/To_Tavern.ini`.

### Faire rejoindre ou inviter les alts

Deux façons de regrouper les comptes. Les fenêtres DD2 de tous les comptes doivent être ouvertes.

#### Avec le lien Steam : `Ctrl + J`

Cette méthode ne fonctionne que pour les alts lancés avec [Sandboxie-Plus](https://sandboxie-plus.com/).

1. Mettre le compte main ***En ligne*** dans la liste d'amis Steam (pas Invisible ni Hors ligne). Sinon, le script affiche un avertissement et demande s'il faut continuer.
2. Lancer DD2 sur le compte main, puis ouvrir la page de son profil Steam dans un navigateur.
3. Faire un clic droit sur le bouton `Rejoindre la partie` et copier l'adresse du lien. Elle commence par `steam://joinlobby/`.
4. Coller ce lien dans `SteamInvitelink` dans `map-builder.ini`, puis appuyer sur `F12`.
5. Appuyer sur `Ctrl + J` : le lien est ouvert dans la sandbox de chaque alt.

Le lien correspond à un lobby précis : s'il ne fonctionne plus, en copier un nouveau. ***Ne partage pas ton lien*** : il contient ton identifiant Steam et permet de rejoindre ton lobby.

#### Avec le menu du jeu : `Ctrl + K`

1. Fermer tous les menus ouverts sur le compte main.
2. Appuyer sur `Ctrl + K` et ne pas toucher à la souris ni au clavier pendant les invitations.

Le script ouvre le menu du jeu, invite les alts un par un, puis appuie sur `y` sur toutes les fenêtres pour accepter.

### Détection du town

***Pour éviter que le script tente de build si tu es town***. Après un Replay, le script peut vérifier que tu n'es pas revenu en ville avant de lancer le build. Si la ville est détectée, il ne build pas : il recharge le script, éteint le PC ou recrée le lobby, selon le réglage `ErrorMode`.

Pour l'activer :

1. Aller en ville avec le compte main et faire une capture d'une petite partie de la carte de la ville affichée à l'écran. Choisir une zone qui ne change jamais (murs, contours), en évitant les points jaunes qui peuvent bouger ou disparaître. Ne pas zoomer ni redimensionner l'image.
2. Remplacer `images/town_map.png` par cette capture.
3. Supprimer `Cache/Town.ini` s'il existe, pour oublier l'ancienne position.
4. Rester en ville et appuyer sur `F7` pour tester :
   - `Town detected at ... and registered` : la ville est reconnue et sa position est enregistrée dans `Cache/Town.ini`.
   - `Town: First detection attempt` : la ville est reconnue à la position déjà enregistrée.
   - `Town not found` : la ville n'est pas reconnue, refaire la capture puis recommencer à l'étape 2.
5. Lancer une map et appuyer encore sur `F7` : le message doit être `Town not found`. Sinon, choisir une zone plus caractéristique de la ville.
6. Mettre `CheckIfTownBeforeBuild=true` dans `map-builder.ini`, puis appuyer sur `F12`.

Si tu changes d'écran ou de résolution, refais ces étapes.

### Les clics tombent à côté des boutons

Cela peut arriver après un changement d'écran, surtout si la mise à l'échelle de Windows n'est pas à 100 %.

1. Fermer le jeu, puis faire un clic droit sur `DunDefGame.exe` (dans `steamapps\common\Dungeon Defenders 2\DunDef2\Binaries\Win64`) > `Propriétés` > `Compatibilité` > `Modifier les paramètres PPP élevés`.
2. Cocher `Remplacer le comportement de mise à l'échelle PPP élevée` et choisir `Application`.
3. Dans le jeu, choisir la même résolution que celle de l'écran.
4. Refaire les captures du dossier `images` et supprimer les fichiers `.ini` du dossier `Cache`.
5. Tester avec `F6`, `F7` et `F8`.

### Autres tips

Votre inventaire va se remplir et bloquer les emplacements pour looter des motes tokens. ***Pour farmer longtemps je recommande de mettre des emplacements à 1 token et 1 motes dans votre inventaire*** pour les réserver. Vous pouvez aller au coffre pour le faire avec ctrl + click (c'est écrit dans l'interface du jeu).

## Ajouter une nouvelle map

1. Créer un fichier `.ahk` dans `Maps/`, en utilisant `Maps/wild-westival.ahk` comme exemple.
2. Dans ce fichier, écrire une fonction contenant la séquence de construction de la nouvelle map.
3. Importer le fichier dans `map-builder.ahk` avant `src/map-builder-control.ahk`.
4. Ajouter son nom et ses fonctions dans `mapBuilderFunctions`, dans `src/map-builder-control.ahk`. Par exemple :

   ```ahk
   mapBuilderFunctions := Map(
       "Wild Westival", {Build: PlaceMultiEACOnCarnival, CreateLobby: CreateMapWildWestival},
       "Nom de la nouvelle map", {Build: FonctionDeBuild, CreateLobby: FonctionDeCreationDuLobby}
   )
   ```

   `Build` est la séquence de construction. `CreateLobby` est optionnel : c'est la fonction qui crée le lobby de la map.

5. Mettre le nom de la map dans `MapToBuild` dans `map-builder.ini`. Ce nom doit correspondre exactement à une clé de `mapBuilderFunctions`. `RunMapBuilderAction` résout automatiquement la fonction enregistrée.
