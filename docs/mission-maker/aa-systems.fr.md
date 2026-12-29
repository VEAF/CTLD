# Systèmes AA { #aa-systems }

Un système AA (HAWK, Patriot, S-300…) se construit à partir de plusieurs caisses, une par élément (lanceur,
radars…). Quand un pilote déballe la dernière caisse, CTLD construit tout le site **devant l'appareil, tourné selon
son cap** : ce cap devient l'**axe de défense principal** du site. Un transport IA qui livre un système fait de même
avec son propre cap, sauf si sa zone de dépose donne un **axe de défense** (`aaAxis`, en degrés magnétiques, voir
[Zones IA](zones.md)) : le site est alors tourné selon cet axe, quel que soit le sens d'atterrissage de l'IA. Le
message de déploiement donne l'axe en degrés magnétiques, ceux du compas ; quand DCS ne donne pas la déclinaison
magnétique, il indique « (nord de la carte) ».

Chaque système est décrit par un **modèle** (template) dans la configuration (`aaSystemTemplates`). CTLD livre six
modèles : HAWK, NASAMS, Patriot (BLUE), BUK, KUB, S-300 (RED). Cinq sont disposés comme les donne **Proposer un
placement** (radars près du centre, lanceurs autour d'eux) ; le S-300 garde l'anneau de CTLD 2. Vous
pouvez les modifier, ajouter les vôtres ou en désactiver, avec l'éditeur de modèles AA de [ctld-tools](ctld-tools.md).

## Contenu d'un modèle { #what-a-template-holds }

| Champ | Signification |
|---|---|
| `side` | `2` = BLUE, `1` = RED. |
| `active` | `false` retire le système de la mission : aucune caisse proposée, pas de déballage, pas de livraison par IA. |
| `overCrating` | Ce qu'ajoutent les jeux de caisses en plus, voir [Jeux de caisses en plus](#extra-crate-sets). Par défaut `reinforce`. |
| `minSpacing` | Écartement minimal (m) gardé entre une unité en plus et toutes les autres. Par défaut `10`. |
| `depthStep` | Distance (m) derrière sa propre unité à laquelle « Échelonner en profondeur » place une unité en plus. Par défaut `30`. |
| `clearance` | Distance de sécurité (m) gardée entre l'appareil et l'unité la plus proche. Par défaut `50`. |
| `elements` | Les composants du site, ci-dessous. |

Chaque élément :

| Champ | Signification |
|---|---|
| `unit` | Type DCS du véhicule. |
| `desc` | Nom de sa caisse dans les menus et les messages. |
| `crateWeight` | Poids de sa caisse, qui permet à CTLD de distinguer les caisses. Doit correspondre à une caisse de `spawnableCrates`. |
| `noCrate` | `true` : pas de caisse à transporter ; l'élément **apparaît avec le site** dès que les autres caisses sont là (`NoCrate` de CTLD 2). Il peut s'agir de décor ou d'une unité active. |
| `launcher` / `radar` | Le **rôle** de l'élément. Les lanceurs sont réarmés par une caisse de lanceur apportée près du site et se multiplient en premier avec des caisses en plus ; les radars guident « Proposer un placement ». |
| `traverse` | L'**angle de couverture** de l'élément (`traverse` dans le fichier), en degrés : le secteur dans lequel un lanceur peut tirer ou qu'un radar surveille, centré sur son orientation. `360` = tout autour. |
| `overCrating` | Remplace l'option du modèle pour cet élément. |
| `units` | Une entrée par véhicule : `angle` et `distance` depuis le centre du site (angle `0` = dans l'axe de défense principal, `90` = à sa droite) et `heading`, l'orientation par rapport à l'axe. |

Le centre du site est à `max(100, unité la plus éloignée + clearance)` mètres devant l'appareil, pour qu'un grand
site ne tombe jamais dessus.

## Jeux de caisses en plus { #extra-crate-sets }

Quand `AASystemCrateStacking` est activé, un pilote qui apporte deux ou trois jeux complets de caisses d'un système
construit un site plus grand. L'option du modèle (ou de l'élément) dit où vont les unités en plus :

- **Renforcer le secteur** (`reinforce`, par défaut) — des unités entre celles du dessin, même orientation : un front
  plus dense. C'est le comportement de CTLD 2.
- **Couvrir le secteur opposé** (`opposite`) — l'élément à nouveau, retourné : deux jeux dos à dos, trois jeux à
  120°.
- **Échelonner en profondeur** (`depth`) — chaque unité en plus à `depthStep` mètres derrière la sienne : deux lignes.

Les unités du dessin ne bougent jamais. Les unités en plus s'éloignent du centre jusqu'à garder `minSpacing` avec
toutes les autres.

## L'éditeur de modèles AA { #the-aa-template-editor }

Dans ctld-tools, famille **Système AA**, section **Modèles de systèmes AA**.

- **Liste à gauche** — voir [Vos modèles et ceux de CTLD](#my-library).
- **Vue de dessus** — l'hélicoptère en bas, l'axe de défense principal vers le haut, l'anneau, le cercle de sécurité
  et chaque unité avec son cône de couverture. Déplacer une unité avec la souris (sur l'anneau ou ailleurs) ; tourner
  la molette au-dessus d'elle pour la faire pivoter.
- **Composants du modèle** — le cadre à droite. **Ajouter un élément** choisit un type DCS (défense aérienne en
  premier, avec son nom du Mission Editor) ; son rôle et son angle de couverture sont remplis d'après les données DCS
  et restent modifiables. Dans chaque élément : **Caisses par jeu**, la liste « Rôle », l'angle de
  couverture, l'option des jeux de caisses en plus, **+** et **−** pour le nombre d'unités, et la corbeille rouge pour
  le retirer (après confirmation).
- **Caisses du modèle** — l'éditeur les gère :
    - **Caisses par jeu** — le nombre de caisses qui constituent l'élément ; 0 signifie sans caisse (`noCrate`) :
      l'élément apparaît avec le site. Un modèle dont tous les éléments sont à 0 est une erreur.
    - **Section des caisses** — la section du menu F10 *Request Equipment* où vont les caisses du modèle, existante
      ou nouvelle.
    - **Proposer « Toutes les caisses »** — une entrée de menu qui fait apparaître toutes les caisses nécessaires pour
      monter le système une fois. Si vous avez modifié cette entrée à la main, **Appliquer** demande avant de la
      remplacer.
    - Dans l'éditeur des **caisses**, ces caisses sont en lecture seule, avec un lien vers le modèle.
    - Un modèle que vous avez créé porte une corbeille rouge sur sa ligne : elle retire de la mission le modèle et ses
      caisses (voir plus bas pour vos propres fichiers). Un modèle CTLD se désactive seulement.
- **Boutons** —
    - **Appliquer** enregistre vos modifications dans la configuration et crée les caisses des nouveaux éléments (un
      nouveau modèle reçoit sa propre série de poids, par exemple 1005.01, 1005.02…) ; les caisses qu'aucun modèle
      n'utilise plus sont supprimées. **Annuler les modifications** revient à la configuration. Un modèle modifié et
      non appliqué affiche *(non appliqué)*.
    - **Proposer un placement** — chaque radar à angle de couverture limité défend une direction (un radar l'axe, deux
      l'axe et l'arrière), ses lanceurs répartis autour de lui, tournés comme lui ; les autres unités vont au centre
      (une seule), de part et d'autre (deux) ou sur un petit cercle autour (trois ou plus).
    - **Placer sur l'anneau** — la disposition de CTLD 2 : un arc égal par élément, chaque unité tournée vers
      l'extérieur.
    - **Revenir au modèle par défaut** — le modèle livré.
    - **Nouveau modèle vide**, **Dupliquer** (une variante avec ses propres caisses, aux poids pris parmi les libres
      de la série).
    - **Aide** — une courte notice de l'éditeur.

Le rôle et l'angle de couverture viennent du [datamine DCS de Quaggles](https://github.com/Quaggles/dcs-lua-datamine)
livré avec ctld-tools : une unité portant l'attribut « SAM LL » est un lanceur, une unité portant « SAM SR » ou
« SAM TR » un radar.

## Vos modèles et ceux de CTLD { #my-library }

La liste de gauche a deux groupes, **Mes modèles** d'abord, puis **Modèles CTLD**, et deux colonnes :

- **Mission** — la case met le système dans cette mission. Charger une mission liste tous les systèmes AA de sa
  configuration, cochés comme la mission les a enregistrés.
- **★** — un favori. Une nouvelle configuration (**Partir des défauts CTLD**) coche vos favoris ; si vous n'en avez
  aucun, elle coche les modèles CTLD et laisse les vôtres de côté.

Quand un de vos modèles porte le nom d'un modèle CTLD, les deux sont listés et cocher l'un décoche l'autre. Pour avoir
les deux, dupliquez le vôtre sous un autre nom. Une ligne peut être marquée :

- *cette mission seule* — le modèle est dans la mission et pas dans votre dossier ; son étoile, ou **Sauvegarder mes
  modèles**, l'enregistre ;
- *modifié* — la mission détient une version modifiée de votre modèle ;
- *version de la mission* — elle détient une version modifiée d'un modèle CTLD.

Une version modifiée reste dans le groupe où vous l'avez cochée tant que l'éditeur est ouvert ; à la réouverture d'une
mission, un nom que vous utilisez aussi est montré comme le vôtre. Elle est conservée tant que vous n'en cochez pas une
autre, ce que ctld-tools vous demande de confirmer.

Le filtre **Favoris** / **Tous**, au-dessus de la liste, masque ce qui n'est ni favori ni coché.

Vos modèles sont rangés dans un dossier hors de toute mission (par défaut `Documents\CTLD\AA templates`), lu à chaque
ouverture. Il ne contient que vos modèles.

**Votre modèle prime toujours** : une nouvelle configuration l'utilise dès qu'il porte le nom d'un modèle CTLD, favori
ou non — les favoris décident seulement de ce qui est coché. Pour revenir au modèle CTLD, supprimez le vôtre : la
corbeille rouge de **Mes modèles** retire son fichier après confirmation.

- **Charger mes modèles** désigne un autre dossier.
- **Sauvegarder mes modèles** enregistre les modèles de cette mission qui sont les vôtres, et demande avant de modifier
  un fichier. Charger une mission n'écrit rien.

Un dossier rempli par une version précédente de ctld-tools garde ses fichiers : une copie identique à un modèle CTLD
n'est pas listée (son étoile passe au modèle CTLD), une copie différente est listée comme la vôtre.

Chaque modèle est un fichier YAML, `<nom>.yaml`, que l'on peut modifier ou copier à la main ou par script :

```yaml
name: HAWK AA System
formatVersion: 2.9.0
defaultSet: true
side: 2
active: true
overCrating: reinforce
minSpacing: 10
depthStep: 30
clearance: 50
elements:
- unit: Hawk ln
  desc: HAWK Launcher
  crateWeight: 1004.01
  launcher: true
  traverse: 360
  units:
  - angle: 0
    distance: 50
    heading: 0
```

`name`, `formatVersion` (la version du catalogue pour laquelle il a été écrit) et `defaultSet` forment l'en-tête ; le
reste est exactement une entrée de `aaSystemTemplates`.

## Réglages { #settings }

| Paramètre | Défaut | Description |
|---|---|---|
| `AASystemLimitBLUE` | `20` | Nombre max de systèmes AA complets simultanés pour BLUE. |
| `AASystemLimitRED` | `20` | Nombre max de systèmes AA complets simultanés pour RED. |
| `AASystemCrateStacking` | `false` | Des jeux complets de caisses en plus construisent un site plus grand (voir plus haut). |
| `aaAssemblyDistance` | `500` | Distance max (m) entre les caisses et le point de référence pour assembler un système. |
| `aaRearmDistance` | `300` | Distance max (m) entre une caisse de lanceur et un système existant pour le réarmer ou le réparer. |

Deux modèles ne doivent jamais partager un poids de caisse : ctld-tools refuse d'enregistrer une telle
configuration en nommant les deux caisses, et CTLD inscrit un avertissement au démarrage.
