# Configuration des zones { #zone-setup }

Les zones CTLD sont déclarées directement dans l'**éditeur de mission de DCS** en nommant vos
trigger zones selon une convention structurée. Pour la plupart des zones, aucun script n'est
nécessaire : CTLD lit le nom de chaque trigger zone au démarrage de la mission, analyse celles
qui correspondent à un préfixe connu, et les enregistre automatiquement. Les zones de transport
IA constituent la seule exception — elles sont déclarées dans votre configuration CTLD (voir
[Zones de transport IA](#ai-transport-zones-aiz) ci-dessous).

Pour savoir comment les pilotes *utilisent* concrètement ces zones depuis le cockpit, consultez
le [Guide du pilote](../pilot/index.md).

## Convention de nommage { #naming-convention }

Le nom d'une zone encode son type et tous ses paramètres, séparés par `_` :

```
TYPE_name_param1_param2_..._paramN
```

> **Règle :** `_` est le séparateur de champ. Il est **interdit à l'intérieur de toute valeur de
> champ** (nom de zone, nom de flag, etc.). Utilisez `farmmain`, et non `farp_main`.
>
> **Exception :** le champ libre `name` d'une `EXZ_` tolère `_` — voir
> [Zones d'extraction](#extraction-zones-exz) ci-dessous.

## Vue d'ensemble des types de zones { #zone-types-at-a-glance }

Quatre préfixes sont auto-découverts à partir des noms de trigger zones de DCS :

| Préfixe | Type de zone | Schéma |
| --- | --- | --- |
| `TRZ` | Zone de troupes — objectif de pickup et/ou d'extract joueur | `TRZ_<name>_<A\|R\|B\|N>_<stock>_<flag>_<target>` — **les 5 champs sont requis** |
| `EXZ` | Zone d'extraction — dépose silencieuse sur objectif, sans pickup | `EXZ_<name>_<flag>_<smoke>` — **les 3 champs sont requis** |
| `WPZ` | Zone de waypoint — les troupes déployées à l'intérieur marchent vers le centre de la zone | `WPZ_<name>_[R\|B\|N]` |
| `LGZ` | Zone logistique — services de crate et de véhicules | `LGZ_<name>_[R\|B\|N]` |

Un cinquième type — les **zones de transport IA (AIZ)** — n'est pas découvert par le nom. Il est
déclaré entièrement en configuration ; voir [Zones de transport IA](#ai-transport-zones-aiz).

> Une `TRZ_` avec `stock = 0` et un flag d'objectif (voir [Zones de troupes](#troop-zones-trz))
> aboutit au même résultat qu'une `EXZ_` — les deux se contentent de poser un flag d'objectif sans
> capacité de pickup, et le moteur les traite de façon identique une fois créées. `EXZ_` existe
> pour le cas où vous voulez un point d'extraction qui n'a jamais été une zone de pickup, sans
> écrire un nom de `TRZ_` qui n'a de sens que lu à l'envers.

**Paramètre de coalition :**

| Valeur | Coalition |
| --- | --- |
| `A` | Toutes les coalitions (TRZ uniquement) |
| `R` | RED uniquement |
| `B` | BLUE uniquement |
| `N` | Neutre |
| *(omis)* | Toutes les coalitions (WPZ / LGZ uniquement — une TRZ requiert un `A` explicite) |

> **Unicité :** deux zones du même préfixe ne peuvent pas partager le même `name`. Un nom de zone
> déjà enregistré n'est jamais écrasé par un suivant.

!!! warning "Un seul espace de noms pour tous les types de zones"
    Les troop zones partagent un **unique** espace de noms — `TRZ_`, `EXZ_`, `WPZ_`, les zones IA
    et la table héritée `troopZones` s'y enregistrent toutes, et la première enregistrée
    l'emporte. Chaque zone à convention de nommage s'enregistre sous son **nom complet et non
    analysé de l'éditeur de mission** — `TRZ_dropzone1_B_0_nil_0` occupe exactement ce nom, pas
    un sous-champ extrait de celui-ci. Deux zones ne peuvent entrer en collision ici que si vous
    leur donnez réellement le même nom.

    L'ordre d'enregistrement est `TRZ_` → `EXZ_` → zones IA → `WPZ_` → tables héritées.

---

## Zones de troupes (TRZ) { #troop-zones-trz }

Une zone de troupes fournit un **pickup joueur** et/ou un **objectif d'extract**.

**Schéma :** `TRZ_<name>_<A|R|B|N>_<stock>_<flag>_<target>`

**Les 5 champs sont requis.** Le parser rejette tout nom de TRZ comportant un champ manquant ou
invalide — un avertissement est écrit dans `CTLD.log` et la zone est ignorée.

| Champ | Position | Valeurs | Signification |
| --- | --- | --- | --- |
| `name` | 2 | quelconque (sans underscore, ni mot réservé) | Identifiant de zone utilisé dans les logs et les menus F10 |
| `coalition` | 3 | `A` `R` `B` `N` | Qui peut interagir : **A**=toutes, **R**=RED, **B**=BLUE, **N**=NEUTRAL |
| `stock` | 4 | entier 0–999 | `0`=pas de pickup · `1–998`=limité · `999`=illimité |
| `flag` | 5 | nom de flag DCS ou `nil` | Flag incrémenté du nombre de soldats à l'extract ; `nil` = pas d'objectif |
| `target` | 6 | entier ≥0 | `0`=pas de seuil · `N≥1`=objectif de nombre de soldats pour un trigger de victoire DCS |

> **Mots réservés** — interdits comme `name` ou `flag` : `nil`, `A`, `R`, `B`, `N`.

### Valeurs de stock { #stock-values }

| `stock` | Capacité de pickup | Ce que voit le pilote |
| --- | --- | --- |
| `0` | **Aucune** — pas de pickup | Pas d'entrée « Load from » dans le menu F10 |
| `1–998` | Limité — décrémente à chaque chargement | « Load from `<zone name>` (N remaining) » |
| `999` | **Illimité** — jamais épuisé | « Load from `<zone name>` » (le nom complet de la zone dans l'éditeur de mission) |

> Utilisez `999` pour un pickup illimité — **pas** `0`. `0` signifie *aucune capacité de pickup*.

### Valeurs de flag et de target { #flag-and-target-values }

| `flag` | `target` | Comportement |
| --- | --- | --- |
| `nil` | quelconque | La zone n'a pas d'objectif. Les troupes déployées ici apparaissent comme un ground group DCS. |
| un nom de flag | `0` | Objectif actif, sans seuil. CTLD incrémente le flag du nombre de soldats à chaque déploiement de troupes à l'intérieur. |
| un nom de flag | `N≥1` | Objectif avec seuil. CTLD incrémente le flag ; **c'est vous** qui écrivez le trigger de victoire DCS `flag >= N`. CTLD initialise le flag à `0` au démarrage de la mission et ne termine jamais la mission de lui-même. |

### Exemples { #examples }

| Nom de zone | Coalition | Stock | Flag | Target | Comportement |
| --- | --- | --- | --- | --- | --- |
| `TRZ_base_B_50_nil_0` | BLUE | 50 (limité) | — | — | **Pickup** — 50 soldats, réapprovisionnement au RTB |
| `TRZ_depot_A_999_nil_0` | Toutes | illimité | — | — | **Pickup** — illimité, toutes coalitions |
| `TRZ_exfil_B_0_rescue_0` | BLUE | pas de pickup | `rescue` | aucun | **Extract uniquement** — déployer des troupes ici incrémente le flag `rescue` |
| `TRZ_lz_R_0_secure_100` | RED | pas de pickup | `secure` | 100 | **Extract avec condition de victoire** — objectif RED à 100 soldats |
| `TRZ_fob_N_20_defend_50` | Neutre | 20 (limité) | `defend` | 50 | **Mixte** — pickup (20) + objectif d'extract |
| `TRZ_marker_B_0_nil_0` | BLUE | pas de pickup | — | — | **Inerte** — marqueur nommé, sans fonction |

Annoté :

```
TRZ  _  fob  _  N   _  20     _  defend  _  50
 │      │       │      │          │          │
 │      │       │      │          │          └─ target : 50 soldats complètent l'objectif
 │      │       │      │          └──────────── flag   : "defend" (nom de flag DCS)
 │      │       │      └─────────────────────── stock  : 20 troupes max (pickup limité)
 │      │       └────────────────────────────── coalition: NEUTRAL
 │      └────────────────────────────────────── name   : "fob"
 └───────────────────────────────────────────── préfixe TRZ
```

> **Zone extract uniquement** (`stock = 0`) : aucune entrée « Load from » n'apparaît dans le menu
> F10. La zone sert uniquement de trigger d'objectif quand des troupes y sont déployées.
>
> **Zone mixte** (`stock > 0` et `flag ≠ nil`) : gère à la fois l'embarquement et le décompte
> d'objectif. Quand un pilote se pose à l'intérieur avec des troupes à bord, **l'objectif est
> prioritaire** — le flag est incrémenté et **aucun** groupe DCS n'est spawné. Le
> réapprovisionnement du stock au RTB n'a lieu que dans les zones de pickup uniquement.
>
> **Fumigène :** la couleur du fumigène des zones de troupes est définie globalement par
> coalition via le paramètre `troopZoneSmokeColor` (voir [Configuration](configuration.md)), et
> non par nom de zone.

Voir [Transport de troupes](../pilot/troop-transport.md) pour le workflow côté pilote
(embarquement, déploiement, extraction).

### Points d'embarquement sur les navires { #pickup-points-on-ships }

Un point d'embarquement peut se trouver sur un **navire** plutôt que sur une trigger zone. La zone
suit le bâtiment : les troupes embarquent donc encore après que le porte-avions a fait route. Deux
paramètres, dans [Configuration](configuration.md) :

| Paramètre | Ce qu'il nomme | À utiliser quand |
| --- | --- | --- |
| `troopZones` | un **nom d'unité**, quand aucune trigger zone ne porte ce nom | vous voulez *ce* navire, avec vos propres réglages de stock et de fumigène |
| `troopZoneShipTypes` | des noms de **type** DCS | vous voulez que *chaque* porte-avions soit un point d'embarquement, sans les nommer |

```yaml
  # Chaque porte-avions de classe Nimitz et Stennis et chaque Tarawa de la mission
  # devient un point d'embarquement illimité — aucun nom d'unité nulle part.
  troopZoneShipTypes:
  - CVN_71
  - Stennis
  - LHA_Tarawa
```

Une zone portée par un navire utilise toujours un rayon de **200 m**, quel que soit le paramètre
qui l'a créée. Les zones découvertes ont un stock **illimité** et pas de fumigène ; s'il vous faut
une limite, une couleur de fumigène ou une coalition à vous, nommez ce navire dans `troopZones` —
une zone explicitement configurée du même nom l'emporte toujours. Un type listé auquel aucun navire
ne correspond n'est pas une erreur : c'est un catalogue de types, réutilisable d'une mission à
l'autre.

!!! tip "Utilisez le nom de type, pas le nom affiché dans l'éditeur"
    Les deux paramètres comparent l'**identifiant de type** DCS, qui n'est pas toujours ce
    qu'affiche l'éditeur de mission. `ctld-tools validate` rejette un nom qui ne correspond à aucun
    type DCS connu : une faute de frappe est donc détectée avant même que la mission tourne.

### Créer une zone d'embarquement à l'exécution { #creating-a-pickup-zone-at-runtime }

Une trigger zone `TRZ_` ne peut être placée que sur quelque chose qui existe déjà quand l'éditeur
de mission enregistre la mission. Utilisez `CTLDZoneManager:createTroopZoneAtObject` depuis un
déclencheur **DO SCRIPT** pour ajouter une zone d'embarquement de troupes à tout moment *après*
le début de la mission — sur un FOB une fois sa construction terminée, un FARP tout juste
apparu, un navire, ou tout autre objet nommé. Le nom `TRZ_…` suit exactement la même convention
que ci-dessus : coalition, stock, flag et target fonctionnent à l'identique.

```lua
CTLDZoneManager.getInstance():createTroopZoneAtObject("FARP Alpha", "TRZ_farpAlpha_B_999_nil_0")
```

`objectName` peut être une trigger zone de l'éditeur de mission, une unité, un statique, un
groupe, ou un airbase/FARP — le premier qui correspond. La zone suit l'objet s'il peut se
déplacer (une Moving Zone, une unité, un navire) ; un airbase/FARP reste fixe. Tout ce qui n'est
pas une trigger zone reçoit un rayon de 200 m. Supprimez-la comme n'importe quelle autre zone de
troupes :

```lua
CTLDZoneManager.getInstance():removeExtractZone("farpAlpha")
```

**Aucun script nécessaire pour un statique, une unité, ou un groupe** : nommez-le directement
`TRZ_<nom>_<coalition>_<stock>_<flag>_<target>` dans l'éditeur de mission — un bunker, un convoi,
un navire. CTLD le détecte automatiquement, au démarrage de la mission ou dès qu'il apparaît plus
tard (un convoi activé tardivement, un objet spawné). Ne recourez au script ci-dessus que quand
l'objet n'a vraiment pas encore de nom à donner (ex. il n'existe pas avant le démarrage de la
mission et rien ne permet de le renommer une fois apparu).

---

## Zones de waypoint (WPZ) { #waypoint-zones-wpz }

Quand des troupes sont déposées en un point qui tombe **à l'intérieur** d'une WPZ active de leur camp
(ou de tous les camps), elles marchent automatiquement vers le **centre** de cette zone au lieu de
chercher l'ennemi le plus proche. C'est vrai quelle que soit la façon dont elles arrivent au sol ; ce
qui change, c'est le point que CTLD vérifie :

| Comment les troupes arrivent au sol | Le point vérifié |
| --- | --- |
| Posées ou en fast-rope par un pilote, déposées par un transport IA | La position du transport au moment de la dépose |
| **Parachutées** (virtuel ou animé) | Le point d'atterrissage du **premier soldat** du groupe, qui est la position du groupe une fois au sol |
| Créées par un script | Le point donné au script (le centre de la trigger zone pour `spawnGroupAtTrigger`) |

Un stick parachuté s'étale le long de la passe : quand son premier soldat atterrit hors de la zone, le
groupe ne va pas vers la zone, même si d'autres soldats atterrissent dedans.

### Ce que fait un groupe déposé par défaut { #what-a-dropped-group-does-by-default }

L'[ordre de mission](configuration.md#the-mission-order-of-a-troop-template) par défaut d'un modèle de
troupes, `zoneThenEnemyThenWander`, prend le premier de ces cas qui s'applique :

1. **La zone de waypoint** où se trouve le point : le groupe marche vers son centre.
2. Sinon, **le groupe terrestre ennemi le plus proche** dans `maximumSearchDistance` (`4000` m par
   défaut ; une création par script peut donner sa propre distance ; `0` n'en cherche aucun) : le
   groupe marche vers lui. Aucune ligne de vue n'est nécessaire.
3. Sinon, **une marche au hasard** : le groupe marche vers un point au hasard près de l'endroit où il a
   été déposé, à au plus `maximumMoveDistance` (`2000` m par défaut) dans l'axe nord–sud et dans l'axe
   est–ouest.
4. Si `maximumMoveDistance` vaut aussi `0`, le groupe **reste où il a été déposé**.

Le groupe reçoit sa route environ 2 s après son apparition. Un modèle peut changer cet enchaînement :
avec `zoneOnly`, son groupe marche vers la WPZ de son camp la plus proche même s'il arrive hors de
toute zone, et reste sur place s'il n'y a aucune WPZ ; avec `enemyOnly`, il ignore les WPZ, va vers
l'ennemi le plus proche, et reste sur place s'il n'y en a aucun à portée (pas de marche au hasard).
Les deux distances sont des [réglages](configuration.md).

**Schéma :** `WPZ_<name>_[R|B|N]`

| Exemple de nom | Signification |
| --- | --- |
| `WPZ_hill47_B` | Zone de waypoint BLUE « hill47 » |
| `WPZ_bridge` | Zone de waypoint toutes coalitions |

Le rayon de la zone est repris de l'éditeur de trigger zone de DCS.

> Les zones WPZ **n'apparaissent pas** dans le menu F10 — elles agissent silencieusement au moment
> du déploiement.

---

## Zones logistiques (LGZ) { #logistic-zones-lgz }

Une zone logistique définit une base où les pilotes peuvent spawner et packer des crates et des
véhicules depuis le menu F10. Un pilote doit se trouver à l'intérieur d'une zone logistique pour
utiliser ces services.

**Schéma :** `LGZ_<name>_[R|B|N]`

| Exemple de nom | Signification |
| --- | --- |
| `LGZ_depot1_B` | Zone logistique « depot1 », BLUE uniquement |
| `LGZ_farmmain_R` | Zone logistique « farmmain », RED uniquement |
| `LGZ_shared` | Zone logistique ouverte à toutes les coalitions |

> **Rayon :** une zone `LGZ_` est un **cercle** centré sur la trigger zone, avec un rayon repris
> du paramètre `dynamicZoneRadius` (défaut **200 m**). Le rayon propre de la trigger zone dans
> l'éditeur n'est **pas** utilisé pour les LGZ. Réglez `dynamicZoneRadius` dans
> [Configuration](configuration.md) pour le modifier globalement.

Voir [Catalogue des crates](crates-catalogue.md) pour ce qui peut être spawné, et
[Crates](../pilot/crates.md) pour le workflow du pilote.

### Zones logistiques portées par une unité ou un statique { #logistic-zones-carried-by-a-unit-or-a-static }

Une zone logistique peut aussi être attachée à un **objet** de la mission plutôt qu'à une trigger
zone. La zone suit l'objet — un porte-avions conserve donc son point logistique en route — et
disparaît quand l'objet est détruit. Deux paramètres le permettent, dans
[Configuration](configuration.md) :

| Paramètre | Ce qu'il nomme | À utiliser quand |
| --- | --- | --- |
| `logisticUnits` | des **noms** d'unité / de statique placés dans le ME | vous voulez que *cet* objet précis soit un point logistique |
| `logisticUnitTypes` | des noms de **type** DCS | vous voulez que *chaque* porte-avions, ou *chaque* dépôt de munitions, en soit un, sans les nommer |

```yaml
  # Chaque porte-avions de classe Stennis et chaque dépôt de munitions FARP
  # de la mission devient un point logistique — aucun nom d'unité nulle part.
  logisticUnitTypes:
  - Stennis
  - CVN_71
  - FARP Ammo Dump Coating
```

Un type listé ici auquel aucun objet de la mission ne correspond n'est **pas** une erreur : c'est
un catalogue de types, réutilisable d'une mission à l'autre, pas la liste des unités que contient
une mission donnée. Un nom dans `logisticUnits` fonctionne à l'inverse — il désigne un objet
précis, donc son absence est signalée par un avertissement.

Les deux utilisent le rayon `maximumDistanceLogistic` (défaut 200 m). Quand une zone existe déjà
sous le nom de cet objet — via une trigger zone `LGZ_` ou via `logisticUnits` — elle est conservée
telle quelle : la découverte par type n'écrase jamais.

!!! tip "Utilisez le nom de type, pas le nom affiché dans l'éditeur"
    `logisticUnitTypes` compare l'**identifiant de type** DCS, qui n'est pas toujours ce
    qu'affiche l'éditeur de mission. Le dépôt de munitions FARP est le piège classique :
    l'éditeur l'appelle *FARP Ammo Storage*, mais son identifiant de type est
    `FARP Ammo Dump Coating`. `ctld-tools validate` rejette un nom qui ne correspond à aucun type
    DCS connu : une faute de frappe est donc détectée avant même que la mission tourne.

### Zones logistiques créées à l'exécution { #logistic-zones-created-at-runtime }

La seule façon d'ajouter une nouvelle zone logistique pendant une mission en cours est de
**déployer une FOB**. Quand la construction de la FOB est terminée, CTLD enregistre
automatiquement une zone logistique circulaire centrée sur le site de la FOB (rayon =
`fobLogisticZoneRadius`, défaut 150 m, sous le nom de la FOB). Aucune trigger zone `LGZ_` ni entrée
de config n'est requise. Voir [Scenes & FOB](scenes-fob.md) pour le cycle de vie complet de la
FOB, y compris comment une FOB détruite retire sa zone logistique.

### Désactivation et réactivation d'une zone logistique { #deactivating-and-reactivating-a-logistic-zone }

Utilisez l'API `CTLDZoneManager` depuis un trigger **DO SCRIPT** pour simuler une capture de zone
ou une perte temporaire. Cela fonctionne à la fois pour les trigger zones `LGZ_` et pour les zones
basées sur `logisticUnits` :

```lua
-- Deactivate — zone is ignored by all pilots until reactivated
CTLDZoneManager.getInstance():deactivateLogisticZone("depot1")

-- Reactivate — zone becomes available again
CTLDZoneManager.getInstance():activateLogisticZone("depot1")
```

La zone reste enregistrée et peut être basculée autant de fois que souhaité.

---

## Zones de transport IA (AIZ) { #ai-transport-zones-aiz }

Les zones AIZ contrôlent le comportement automatique des **transports IA** (unités listées dans
`transportPilotNames`). Les joueurs humains ne sont jamais affectés par elles.

> **Les zones AIZ n'ont pas de convention de nommage dans CTLD lui-même.** N'importe quelle trigger
> zone de DCS peut être une zone AIZ — vous la référencez par son nom dans le tableau de config
> `aiZones`. Le pickup comme le drop-off se déclenchent à l'atterrissage (`S_EVENT_LAND`) : l'unité
> IA doit physiquement se poser à l'intérieur du rayon de la zone. `ctld-tools` reconnaît, lui, une
> convention de nommage *optionnelle* qui lui est propre, uniquement pour vous éviter de ressaisir
> l'information — voir [raccourci de nommage `ctld-tools`](#ctld-tools-naming-shortcut)
> ci-dessous.

### Rôles

| Rôle | Déclencheur | Comportement |
| --- | --- | --- |
| **Pickup** | Le transport IA se pose à l'intérieur de la zone | Charge des troupes et/ou un véhicule entier |
| **Drop-off** | Le transport IA se pose à l'intérieur de la zone | Déploie des troupes et/ou décharge un véhicule entier |

Une zone peut être pickup uniquement, drop-off uniquement, ou les deux.

### Déclaration en config { #config-declaration }

`aiZones` est une liste d'entrées dans votre configuration. `ctld-tools` lui donne un éditeur dédié
dans la famille **Zones** ; dans un instantané écrit à la main, elle vit sous `mm_facing` :

```yaml
mm_facing:
  aiZones:
  # Troops-only pickup: two templates with per-template stock
  - dcsZoneName: my_base
    coalition: BLUE
    isPickup: true
    cargoType: T
    troopStock:
      Standard Group: 5
      Anti Tank: 2

  # Troops-only pickup: every compatible template, unlimited
  - dcsZoneName: depot_alpha
    coalition: BLUE
    isPickup: true
    cargoType: T
    troopStock:
      All: -1

  # Vehicle-only pickup (vehicles must be physically in the zone)
  - dcsZoneName: armor_depot
    coalition: BLUE
    isPickup: true
    cargoType: V
    vehicleStock:
      Hummer: 3
      M1045 HMMWV TOW: -1

  # Troops + vehicle pickup
  - dcsZoneName: hub_tv
    coalition: BLUE
    isPickup: true
    cargoType: TV
    troopStock:
      All: -1
    vehicleStock:
      Hummer: 5

  # Ground-only drop-off
  - dcsZoneName: lz_front
    coalition: BLUE
    isDropoff: true
    aiDropMode: G

  # Ground + parachute drop-off (default)
  - dcsZoneName: lz_rear
    coalition: BLUE
    isDropoff: true
```

!!! warning "Ici, `coalition` est un mot, pas un nombre"
    Tous les autres champs de coalition de la configuration CTLD sont le `side` numérique (`1` = RED,
    `2` = BLUE). Dans une entrée `aiZones`, c'est la chaîne `RED`, `BLUE` ou `NEUTRAL`. Y écrire un
    nombre signifie « n'importe quelle coalition », silencieusement.

### Raccourci de nommage `ctld-tools` { #ctld-tools-naming-shortcut }

CTLD lui-même ne regarde jamais le nom DCS d'une zone AIZ pour en tirer un sens — l'affirmation
ci-dessus reste vraie. Mais si vous nommez déjà vos zones sur le modèle `AIZ_depot_B_P_V`,
`ctld-tools` sait le relire : scanner votre mission (bouton « Choisir la mission à scanner… » de
l'éditeur **Zones**) reconnaît le motif

```
AIZ_<nom>_<coalition:R|B|N>_<P|D>_<cargoType-ou-aiDropMode>[_<aaAxis>]
```

— `R`/`B`/`N` pour la coalition, `P`/`D` pour pickup/drop-off, puis `T`/`V`/`TV` (pickup) ou
`G`/`P`/`GP` (drop-off) — et pré-remplit une nouvelle entrée `aiZones` avec ces quatre champs déjà
renseignés, pour ne pas ressaisir ce que le nom de la zone dit déjà. Sur une zone de dépose, un
cinquième champ qui est un nombre entier de 0 à 360 pré-remplit `aaAxis`, l'axe de défense d'un système AA livré, en
degrés magnétiques : `AIZ_front_B_D_G_270`. Tout le reste après le quatrième champ est ignoré, donc un nom déjà
utilisé comme `AIZ_depot_B_P_V_10` reste parsé correctement. L'axe est stocké dans la configuration comme les autres
champs : une zone au nom libre obtient le même résultat avec `aaAxis` renseigné dans `ctld-tools`.

**Gardez le motif complet si vous voulez le pré-remplissage.** Un nom auquel il manque un champ, ou
qui ne correspond pas du tout au motif, n'est pas une erreur — la zone fonctionne exactement de la
même façon dans DCS — mais `ctld-tools` ne peut pas la reconnaître : vous obtenez alors une entrée
vierge via le bouton manuel **+ AI zone**, avec ses propres valeurs par défaut génériques (`BLUE`,
pickup, cargo troupes), qui peuvent ne pas correspondre à votre intention réelle et doivent alors
être corrigées à la main, champ par champ.

Dans tous les cas, `troopStock`, `vehicleStock` et tout autre champ complexe ne font jamais partie
du nom et restent toujours à votre charge dans `ctld-tools` — voir la note sous
[Paramètres](#parameters) ci-dessous pour ce qu'une entrée pickup troupes fraîchement créée
contient dès le départ.

### Paramètres { #parameters }

| Paramètre | Type | Requis | Description |
| --- | --- | --- | --- |
| `dcsZoneName` | string | ✅ | Nom exact de la trigger zone DCS |
| `coalition` | `"RED"` / `"BLUE"` / `"NEUTRAL"` | ✅ | Quels transports IA utilisent cette zone |
| `isPickup` | `true` | l'un des deux | Marque la zone comme zone de pickup |
| `isDropoff` | `true` | l'un des deux | Marque la zone comme zone de drop-off |
| `cargoType` | `"T"` / `"V"` / `"TV"` | pickup uniquement | Troupes, véhicule entier, ou les deux. Défaut `"T"` |
| `troopStock` | table `{ [name] = N }` | pickup + troupes | Stock par template. `N = -1` illimité, `N > 0` limité. Clé spéciale `All` = tous les templates compatibles. **Doit être présent pour activer le pickup de troupes.** |
| `vehicleStock` | table `{ [type] = N }` | pickup + véhicules | Stock par type, mêmes règles `-1` / `N` / `All`. **Doit être présent pour activer le pickup de véhicules.** |
| `aiDropMode` | `"G"` / `"P"` / `"GP"` | drop-off | `G` sol, `P` parachute, `GP` l'un ou l'autre. Défaut `"GP"` |
| `aaAxis` | nombre 0-360 | drop-off | Axe de défense principal d'un système AA livré ici par l'IA, en degrés magnétiques. Vide = le cap du transport à l'atterrissage |
| `troopTemplates` | `{ "Name1", ... }` | optionnel | Liste blanche des templates de troupes éligibles à cette zone |
| `vehicleTypes` | `{ "TypeName", ... }` | optionnel | Liste blanche des noms de type de véhicule DCS éligibles au chargement |

> `troopStock` et `vehicleStock` sont des **tables**, pas de simples entiers. Le stock par template
> / par type a remplacé l'ancienne forme à entier unique.

!!! info "`ctld-tools` donne un stock de départ sûr à une nouvelle entrée cargo troupes"
    Chaque fois que `ctld-tools` crée une nouvelle entrée pickup dont le cargo inclut des troupes —
    via le scan du raccourci de nommage ci-dessus, ou via le bouton manuel **+ AI zone** — il fixe
    `troopStock` à `{All: -1}` (illimité) automatiquement, au lieu de le laisser absent. Un
    `troopStock` absent n'est pas un réglage intermédiaire : il désactive silencieusement le pickup
    de troupes à cette zone, sans aucun repli. Ce défaut est un point de départ sûr, pas une
    affirmation de votre intention réelle — resserrez-le aux templates et quantités que vous
    voulez réellement. `vehicleStock` n'a pas de défaut équivalent : le laisser vide est un choix
    légitime (la zone se rabat sur le véhicule que vous y placez physiquement), donc `ctld-tools`
    ne le renseigne jamais à votre place. Dans les deux cas, une entrée à qui il manque encore
    `troopStock` ou `vehicleStock` affiche un repère directement sur la zone dans l'éditeur — ⚠ là
    où le pickup de troupes échouerait réellement, ⓘ là où la zone véhicule est simplement en mode
    placement physique — pour toujours savoir lequel des deux vous regardez.

### Configuration du transport IA { #ai-transport-setup }

1. Créez des trigger zones dans le ME (nom quelconque, rayon adapté à l'atterrissage).
2. Déclarez-les dans `aiZones` (ci-dessus).
3. Ajoutez le **nom d'unité DCS exact** de chaque unité IA à `transportPilotNames`, qui est une
   **simple liste** de noms :

   ```yaml
   mm_facing:
     transportPilotNames:
     - heliai_supply
     - heliai_medevac
   ```

4. Routez l'unité IA pour qu'elle se pose à l'intérieur des zones (waypoints avec une tâche
   « Landing »).

> Un véhicule entier n'est chargé que si son poids n'excède pas le `maxVehicleWeight` du transport
> et qu'au moins un aéronef a `canTransportWholeVehicle = true`. Voir
> [Configuration](configuration.md) pour les poids et les capacités.

### Rapport de validation { #validation-report }

Au démarrage de la mission, CTLD valide chaque entrée `aiZones` et, s'il y a quoi que ce soit à
signaler, affiche à l'écran (30 s) et dans `CTLD.log` une liste groupée d'erreurs et
d'avertissements, dans la langue de la mission. Si tout est valide, une seule ligne `INFO` est
loggée et rien n'apparaît.

Une entrée est **ignorée** (erreur) quand elle n'a pas de `dcsZoneName`, un `dcsZoneName` en
double, une zone absente de l'éditeur de mission, une `coalition` manquante ou invalide (doit être
`RED` / `BLUE` / `NEUTRAL`), ni `isPickup` ni `isDropoff`, ou un cargo véhicule (`V` / `TV`) alors
qu'aucun aéronef ne peut transporter un véhicule entier. Les **avertissements** courants (la zone
est tout de même créée) : un `cargoType` invalide retombe sur `"T"`, un `aiDropMode` invalide
retombe sur `"GP"`, une zone de pickup à laquelle manque le `troopStock` / `vehicleStock`
correspondant a ce pickup désactivé, des noms de `troopTemplates` / `vehicleTypes` inconnus, et une
zone de pickup chevauchant une zone de drop-off de la même coalition (risque de boucle instantanée
pickup+drop-off).

---

## Zones d'extraction (EXZ) { #extraction-zones-exz }

Une zone d'extraction est une **dépose silencieuse sur objectif** : débarquer des troupes à
l'intérieur incrémente un flag DCS du nombre de soldats au lieu de spawner un groupe DCS vivant au
sol. Contrairement aux [zones de transport IA](#ai-transport-zones-aiz), elle fonctionne pour les
transports **IA comme joueur** — voir le [guide pilote](../pilot/troop-transport.fr.md) pour ce
qu'un pilote voit réellement.

Une [`TRZ_` avec `stock = 0` et un flag d'objectif](#troop-zones-trz) aboutit exactement au même
résultat — choisissez selon votre mission : `EXZ_` pour un point qui n'a jamais été une zone de
pickup, `TRZ_` quand vous voulez pickup et extraction sous le même nom.

### Convention de nommage

**Schéma :** `EXZ_<name>_<flag>_<smoke>`

**Les 3 champs sont requis.** Contrairement à tous les autres types de zone, `name` peut
lui-même contenir des `_` — le parser lit `flag` et `smoke` depuis la **fin** du nom, pas depuis
le début, donc la règle de séparateur en haut de cette page ne le contraint pas.

| Champ | Valeurs | Signification |
| --- | --- | --- |
| `name` | quelconque (peut contenir `_`) | Étiquette cosmétique ; jamais réanalysée |
| `flag` | nom/numéro de flag DCS, ou `nil` | Flag incrémenté par le nombre de soldats à l'extraction ; `nil` = pas d'objectif |
| `smoke` | `0`-`4`, ou `nil` | Couleur de fumigène marquant la zone à la création ; `nil` = aucune |

```
EXZ_frontline_flag42_2   → flag d'objectif "flag42", fumigène rouge
EXZ_lz1_nil_nil          → pas de flag, pas de fumigène (simple repère de position)
```

### API scriptée

```lua
ctld.createExtractZone(zoneName, flagNumber, smoke)
ctld.removeExtractZone(zoneName, flagNumber)
```

Crée ou retire une zone d'extraction sur n'importe quelle zone de trigger DCS existante à
l'exécution — utile quand la zone n'est pas connue à la conception de la mission (ex. liée à un
objet spawné en cours de mission). `flagNumber` et `smoke` se comportent exactement comme dans la
convention de nommage ci-dessus (passez `nil` pour l'un ou l'autre pour signifier « aucun »). Une
zone créée par convention de nommage et une zone scriptée sont indiscernables une fois créées —
les deux passent par le même chemin de création.

### Étapes de mise en place

1. Créez une zone de trigger dans l'éditeur de mission (nom et rayon libres).
2. Soit nommez-la directement `EXZ_<name>_<flag>_<smoke>`, **soit** appelez
   `ctld.createExtractZone(...)` dessus depuis un script de mission.
3. Rien d'autre à configurer — aucune entrée `transportPilotNames` nécessaire.

> Un nom `EXZ_` malformé (champ `flag`/`smoke` manquant, ou valeur `smoke` hors `0`-`4` et
> différente de `nil`) est signalé au démarrage de la mission et la zone n'est **pas** créée —
> vérifiez `CTLD.log` si une zone nommée `EXZ_` ne semble pas fonctionner.

---

## Configuration de zone héritée (legacy) { #legacy-zone-configuration }

Les missions construites à la manière classique de CTLD v1 — noms de zones listés dans des tables
de config plutôt qu'analysés depuis les noms de trigger — restent supportées. Le caractère `_`
**est** autorisé dans les noms ici, car il s'agit de simples noms de trigger (ou d'unité) DCS, et
non de schémas analysés.

Ce sont des réglages de configuration ordinaires, et leurs entrées sont des **tableaux
positionnels** : le sens d'une valeur vient de sa place dans la liste. `ctld-tools` les édite comme
des champs nommés dans la famille **Zones**, ce qui est la façon la plus sûre d'y toucher ; écrits à
la main, ils ressemblent à ceci :

```yaml
mm_facing:
  # Zones de pickup de troupes — la v1 appelait cela pickupZones.
  # [ nom de zone DCS, couleur de fumée, limite, actif, side, drapeau de stock (facultatif) ]
  #   couleur de fumée : none | green | red | white | orange | blue
  #   limite           : nombre de groupes embarquables, quelle que soit leur taille (-1 = illimité, 0 = vide jusqu'au retour d'un groupe)
  #   actif            : yes | no
  #   side             : 0 = les deux, 1 = RED, 2 = BLUE
  #   drapeau de stock : drapeau de mission qui porte le nombre de groupes restants, dès le début de la mission (décompté à partir de 10000 pour
  #                  une zone illimitée) ; sans lui, le drapeau est <nom de la zone>_count
  troopZones:
  - - pickzone1
    - blue
    - -1
    - yes
    - 0
  - - USS Tarawa      # un nom d'unité de navire est aussi accepté — la zone suit le navire
    - blue
    - 10
    - yes
    - 2

  # Zones de waypoint (les troupes déployées marchent vers le centre)
  # [ nom de zone DCS, couleur de fumée, actif, side ]
  wpZones:
  - - wpzone1
    - green
    - yes
    - 2

  # Unités logistiques : noms d'unité ou de statique placés dans le ME.
  # Si l'objet nommé est détruit, sa zone logistique est retirée automatiquement.
  logisticUnits:
  - logistic1
  - logistic2
```

!!! warning "`dropOffZones` n'est pas lu par CTLD 2.x"
    La table `dropOffZones` de la v1 (points de déploiement automatique de l'IA) n'a pas de réglage
    équivalent dans CTLD 2. Le drop-off IA se configure avec les
    [zones de transport IA](#ai-transport-zones-aiz) — une entrée `aiZones` avec `isDropoff: true`.
    Une config v1 portant `dropOffZones` verra cette table ignorée — CTLD le signale une fois au
    démarrage de la mission, dans le rapport de démarrage. La couleur de fumigène de la v1 n'a pas
    d'équivalent : une zone IA n'est délibérément pas marquée. Voir
    [Migration v1 → v2](../developer/migration-v1-v2.fr.md#dropoffzones-is-gone-use-an-aizones-entry)
    pour l'exemple avant/après et la façon de marquer quand même l'endroit.

> Les zones héritées et les zones auto-découvertes (TRZ / WPZ / LGZ) coexistent sans conflit : une
> zone déjà enregistrée via la découverte par nom de trigger n'est jamais écrasée par la config
> héritée.

Pour la surface de compatibilité v1 `ctld.*` complète, voir [API héritée](legacy-api.md).
