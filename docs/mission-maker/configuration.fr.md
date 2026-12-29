# Configuration

CTLD est livré avec des valeurs par défaut sensées pour chaque paramètre. Vous n'éditez jamais
les fichiers source : toute la personnalisation vit dans un unique fichier,
**`CTLD_userConfig.lua`**, que votre mission charge via un trigger `DO SCRIPT FILE`.

Ce fichier porte un **instantané de configuration complet** — toute la configuration de CTLD, et non
une liste de modifications — et il **remplace intégralement** les valeurs par défaut intégrées. Vous
partez donc toujours des valeurs par défaut courantes pour les ajuster, ce que `ctld-tools` fait
précisément pour vous.

!!! tip "Recommandé : utiliser l'application `ctld-tools`"
    Plutôt que d'écrire l'instantané à la main, le flux recommandé est l'application **`ctld-tools`** :
    double-cliquez-la, éditez la configuration complète de CTLD dans votre navigateur via des
    formulaires, et injectez-la dans votre mission. Elle part des valeurs par défaut courantes, valide
    vos changements contre le vrai catalogue et la liste des types DCS, et détecte les erreurs avant
    DCS. `ctld-tools.exe` est attaché à chaque Release GitHub (pas besoin de Python) — voir
    [Configurer CTLD avec `ctld-tools`](ctld-tools.fr.md). L'écriture manuelle de l'instantané reste
    entièrement possible pour les utilisateurs avancés, et cette page documente chaque réglage qu'il
    contient.

Cette page couvre les **réglages globaux** et les **capacités par appareil**
(`capabilitiesByType`). Les listes de zones, les définitions de crate, les scènes FOB, le
minefield et les traductions ont chacun leur propre page — voir [Où le reste se configure](#where-the-rest-is-configured).

## Comment fonctionne la configuration { #how-configuration-works }

Au démarrage, CTLD analyse **un seul** document de configuration : `ctld.configUser` si votre mission
en fournit un, sinon les valeurs par défaut embarquées dans `CTLD.lua`. Les deux ne sont jamais
fusionnés. Un `ctld.configUser` qui ne s'analyse pas est une erreur fatale plutôt qu'un retour
silencieux aux défauts — une raison de plus de le produire avec `ctld-tools`, qui valide avant export.

Tout au long de la mission en cours, chaque paramètre est lu via un unique accesseur :

```lua
ctld.gs("parameterName")   -- the only authorised read form
```

### Ordre de chargement dans le Mission Editor { #load-order-in-the-mission-editor }

`CTLD.lua` démarre automatiquement avec les valeurs par défaut — aucun fichier de config
n'est requis. Si vous souhaitez personnaliser, ajoutez `CTLD_userConfig.lua` comme **premier**
trigger, avant `CTLD.lua` :

| Ordre | Action | Fichier | Requis ? |
|---|---|---|---|
| 1 | DO SCRIPT FILE | `CTLD_userConfig.lua` | Optionnel — uniquement si personnalisation |
| 2 | DO SCRIPT FILE | `CTLD.lua` | Toujours |

`CTLD_userConfig.lua` pose `ctld.configUser` dans l'environnement global ; `CTLD.lua` l'analyse
au démarrage et initialise CTLD automatiquement. L'action **Injecter dans la mission…** de
`ctld-tools` écrit exactement ce trigger, à cette position, pour vous. (Si vous devez exécuter une
configuration supplémentaire entre le chargement et le démarrage, positionnez
`ctld.dontInitialize = true` avant le chargement de `CTLD.lua` et appelez `ctld.initialize()`
vous-même.)

### À quoi ressemble l'instantané { #what-the-snapshot-looks-like }

L'instantané est du **YAML dans une chaîne longue Lua**, au même format que le
`src/CTLD_config.yaml` de CTLD : une balise `configVersion`, puis les sections `mm_facing` et
`advanced` qui portent chaque réglage et chaque table du catalogue. `mm_facing` regroupe ce qu'un
concepteur de mission touche habituellement, `advanced` le reste ; le moteur fusionne les deux, la
séparation n'existe que pour la lisibilité. Si vous écrivez un instantané à la main, recopiez la
structure de `src/CTLD_config.yaml` (ou exportez-en un depuis `ctld-tools`) plutôt que d'inventer le
placement.

```lua
-- CTLD_userConfig.lua — a COMPLETE configuration snapshot, not a list of overrides.
ctld = ctld or {}
ctld.configUser = [[
configVersion: "2.0.0"
mm_facing:
  numberOfTroops: 8
  maximumDistanceLogistic: 300
  slingLoad: true
  spawnableCrates:
    # ... every crate section ...
  # ... every other mm_facing setting and table ...
advanced:
  maximumDistancePackableUnitsSearch: 350
  # ... every advanced setting ...
]]
```

`configVersion` enregistre la version de configuration contre laquelle votre instantané a été écrit.
Lors d'une mise à jour de CTLD, `ctld-tools` la lit et vous dit ce qui a changé — réglages apparus,
réglages devenus inutiles, valeurs par défaut déplacées — sans jamais rien fusionner à votre insu.

!!! warning "Ce que signifie une omission"
    Les deux natures de valeur ne se comportent pas pareil, et c'est volontaire :

    - un **réglage** (une valeur unique — booléen, nombre, chaîne) que vous omettez retombe sur la
      valeur par défaut de CTLD, car le moteur a besoin d'une valeur pour calculer. Chaque réglage
      résolu de cette façon est nommé une fois dans le rapport de démarrage à l'écran : un instantané
      écrit à la main qui a dérivé fonctionne quand même, et vous le dit.
    - une **liste** (une section de caisses, un groupe de troupes, une entrée de zone, un nom de
      pilote) que vous omettez est réellement absente. C'est ainsi qu'on en retire une — et c'est
      pourquoi rien n'est fusionné.
      Seule exception : une liste que CTLD a ajoutée après votre `configVersion` (les caisses et
      chargements de la Fat Cow sont arrivés en `2.3.0`). Vous ne pouvez pas avoir retiré ce qui
      n'existait pas encore : CTLD utilise sa liste par défaut et la nomme dans le même rapport de
      démarrage. Ouvrir l'instantané dans `ctld-tools` l'ajoute pour de bon.

    La validation de `ctld-tools` signale un réglage manquant comme une erreur et refuse d'injecter :
    un instantané produit par l'outil est donc toujours complet.

!!! note "Passez à un niveau de crochets supérieur si nécessaire"
    L'instantané se place entre `[[` et `]]`. Si votre texte contient un jour `]]`, utilisez
    `[==[ ... ]==]`.

## Réglages globaux { #global-settings }

### Système { #system }

| Paramètre | Défaut | Description |
|---|---|---|
| `debug` | `false` | Journalisation verbeuse vers `CTLD.log` (nécessite une installation DCS non sanitized) |
| `i18n_lang` | `"en"` | Langue de l'interface CTLD : `en`, `fr`, `es` ou `ko` |
| `ctldLogPath` | `""` | Surcharge le chemin du fichier de log ; vide = dossier Saved Games DCS par défaut |
| `debugScreenLog` | `false` | Répète aussi les messages de log à l'écran DCS via `outText` |
| `debugScreenLogDuration` | `10` | Durée (secondes) d'affichage d'une ligne de journal à l'écran quand `debugScreenLog` est activé |
| `location_DMS` | `false` | Affiche les coordonnées en Degrés-Minutes-Secondes au lieu de Degrés-Minutes-Décimales |
| `disableAllSmoke` | `false` | Désactive globalement toute la smoke aux zones de pickup et de drop-off |
| `smokeRefreshInterval` | `300` | Fréquence (secondes) à laquelle CTLD rallume le fumigène des zones de troupes qui en ont un, et des zones logistiques quand `logisticZoneSmokeColor` donne une couleur à leur coalition (rien avec `disableAllSmoke`) |
| `groundAglThreshold` | `5.0` | Hauteur (m) au-dessus du sol sous laquelle un appareil que DCS dit en vol, mais quasi immobile (moins de 0,5 m/s), est considéré au sol. Couvre les appareils à châssis haut au repos comme le CH-47 |
| `modTypes` | `{}` | Noms de types DCS hors-stock (mod) utilisés par votre config custom (crates, rôles de troupes, véhicules). Lu par la validation de ctld-tools pour ne pas les signaler — voir [Valider votre config](asset-validation.md) |

### Crates & slingload

| Paramètre | Défaut | Description |
|---|---|---|
| `enableCrates` | `true` | Interrupteur maître pour le spawn et le déballage des crate |
| `enableAllCrates` | `true` | Affiche les entrées raccourci « All crates » dans les menus Request Equipment. Mettre à `false` pour ne conserver que les entrées de crate individuelles |
| `hiddenCrateSections` | `[]` | Sections du catalogue de caisses absentes du menu Request Equipment des pilotes, par exemple `[SAM mid range, SAM long range]`. Se coche dans ctld-tools avec **Masquer du menu F10** sur chaque section. Les caisses d'une section masquée restent valables partout ailleurs (déballage, systèmes AA, scripts). Un nom qui ne correspond à aucune section est ignoré, avec une ligne dans `dcs.log` — voir [Masquer une section](crates-catalogue.md#hiding-a-section) |
| `slingLoad` | `false` | Utilise la physique sling-load de DCS au lieu du système virtuel de hover |
| `enableHoverSlingload` | `true` | Autorise le chargement de crate en hover au-dessus. Si `false`, les crate ne se chargent que via le menu F10 (`loadCrateFromMenu`) |
| `hoverTime` | `10` | Durée (secondes) pendant laquelle un pilote doit tenir le stationnaire au-dessus d'une caisse, à moins de `maxDistanceFromCrate` et entre `minimumHoverHeight` et `maximumHoverHeight`, pour l'accrocher. Chargement en stationnaire seulement (`enableHoverSlingload`) |
| `maxDistanceFromCrate` | `5.5` | Distance horizontale (m) sous laquelle un appareil en stationnaire compte comme au-dessus d'une caisse pour le chargement en stationnaire. Chargement en stationnaire seulement (`enableHoverSlingload`) |
| `loadCrateFromMenu` | `true` | Autorise le chargement de crate via le menu F10 (utile pour les fixed-wing incapables de hover) |
| `enableSmokeDrop` | `true` | Active l'entrée F10 « Drop Smoke » |
| `smokeAutoResume` | `false` | État initial de la relance automatique des fumigènes de chaque joueur, qu'il peut basculer dans le menu F10 : activée, les fumigènes que le joueur lâche par CTLD sont rallumés toutes les `smokeAutoResumeInterval` secondes |
| `smokeAutoResumeInterval` | `270` | Avec la relance automatique des fumigènes, délai (secondes) après lequel un fumigène est rallumé (un fumigène DCS dure environ 5 minutes) |
| `crateSpacing` | `5` | Distance (m) entre les caisses d'une même demande quand elles sont placées autour de l'appareil (types sans plan de placement), et entre les objets qu'une scène pose en ligne |
| `spawnableCratesModels` | `{...}` | L'objet statique DCS utilisé pour les caisses, selon la façon de les transporter : dynamic (appareils utilisant le cargo natif DCS, `slingLoad` désactivé), sling (`slingLoad` activé), load (sinon) ; chacun donne son type DCS, sa forme et sa taille (m, utilisée pour espacer les caisses posées en ligne) |
| `forbidUnpackInLogisticZone` | `false` | Si `true`, une caisse ordinaire (véhicule, système AA) ne peut pas être déballée dans une zone logistique amie (le pilote lit « You can't unpack that here! »), et une caisse d'équipement larguée qui y atterrit ne se déballe pas toute seule (le pilote qui l'a larguée est prévenu). Les caisses FOB et FARP gardent leurs propres règles. Remplace le `minimumDeployDistance` de la v1 |
| `keepCargoOnGroundAbandon` | `false` | Si `true`, le chargement d'un appareil dont le slot est quitté au sol est posé là où il était au lieu d'être détruit. Voir [Chargement d'un appareil abandonné](crates-catalogue.md#abandoned-aircraft) |

### Distances (mètres)

| Paramètre | Défaut | Description |
|---|---|---|
| `maximumDistanceLogistic` | `200` | Distance max depuis une zone logistique pour charger ou spawn une crate |
| `maxExtractDistance` | `125` | Distance max entre le véhicule et les troops pour l'extraction |
| `maximumSearchDistance` | `4000` | Distance max dans laquelle un groupe déposé (troupes, ou véhicule déchargé d'un transport) cherche l'ennemi le plus proche pour s'y rendre. `0` n'en cherche aucun |
| `maximumMoveDistance` | `2000` | Sans ennemi à portée, un groupe déposé marche vers un point tiré au hasard dans cette distance de l'endroit où il a été déposé. Avec celle-ci et `maximumSearchDistance` à `0`, un groupe déposé reste où il a été déposé |
| `maximumDistancePackableUnitsSearch` | `200` | Distance max pour chercher des véhicules pack-ables |
| `spawnDistanceInCircle` | `10` | Rayon (m) du cercle où les troupes débarquées sont posées, son centre à cette distance au-delà de la distance de dégagement de l'appareil. Élargit aussi le cercle d'un groupe de scène disposé en cercle |
| `dynamicZoneRadius` | `200` | Rayon (m) de chaque zone logistique déclarée par une zone de déclenchement `LGZ_` ; le rayon de la zone de déclenchement elle-même n'est pas utilisé |

#### Un groupe déposé en marche { #a-dropped-group-on-the-march }

Certains types d'unités ne suivent jamais une route dans DCS : le `2B11 mortar` ne peut pas bouger, et une unité du
type DCS `JTAC` n'en suit pas non plus. Quand CTLD envoie un groupe déposé en marche — là où l'envoie
l'[ordre de mission](#the-mission-order-of-a-troop-template) de son modèle —, il les emmène ([ADR 0031](https://github.com/VEAF/CTLD/blob/develop/dev/adr/0031-immobile-units-are-carried-or-stand-in-during-a-march.md)) :

- **le mortier est porté par son servant** : il quitte le terrain quand le groupe part, compte toujours comme une
  troupe (un pilote qui extrait le groupe en route l'embarque), et revient à côté de son servant là où le groupe
  arrive ou s'arrête (à côté d'un autre soldat si le servant a été tué) ;
- **un JTAC du type DCS `JTAC`** (seulement dans un modèle qui le demande par `componentTypes` ; le JTAC de CTLD est
  un fantassin et marche) marche sous la forme d'un fantassin portant le même nom d'unité, et reprend son type à la
  fin de la marche.

La marche se termine quand une unité du groupe est à moins de 50 m de sa destination, ou quand le groupe n'a pas bougé
depuis 60 s (un combat, un JTAC qui désigne une cible, un obstacle) ; le groupe est alors reconstruit là où il se
trouve. Limites :

- une route donnée par un autre script (pas par CTLD) laisse toujours le mortier sur place ;
- un groupe arrêté par un combat ne reprend pas sa marche ensuite ;
- un groupe avec une unité de type DCS `JTAC` est recréé au départ et à l'arrivée : un script qui garde un de ses
  objets DCS doit le relire par son nom.

### Troops

| Paramètre | Défaut | Description |
|---|---|---|
| `numberOfTroops` | `10` | Taille de groupe de troops par défaut / max par transport (surchargée par appareil via `maxTroopsOnboard`) |
| `troopSkill` | `Excellent` | Compétence IA de chaque unité de troupes créée par CTLD — déposée, en fast-rope, parachutée (virtuelle ou animée), redéployée après une extraction, ou créée par un script : `Average`, `Good`, `High`, `Excellent`, ou `Random` (DCS tire un niveau pour chaque soldat). Une valeur inconnue donne `Excellent`. Les véhicules, systèmes AA, drones JTAC et le Fat Cow gardent leurs propres niveaux. Un script de mission peut le changer en cours de mission pour les groupes à venir avec `CTLDTroopManager.getInstance():setTroopSkill("Good")` (les groupes déjà sur le terrain gardent le leur ; un redémarrage de la mission repart de ce réglage — voir la référence API développeur). **Changé dans cette version :** les troupes recevaient `High` (les troupes parachutées un niveau tiré au hasard par soldat) ; la valeur par défaut `Excellent` est le niveau de CTLD v1 |
| `enableFastRopeInsertion` | `true` | Autorise le déploiement en fast-rope |
| `fastRopeMaximumHeight` | `18.28` | Hauteur max (m) pour l'insertion fast-rope (≈ 60 ft) |
| `allowRandomAiTeamPickups` | `false` | Autorise les transports IA à choisir aléatoirement un template de troop aux zones de pickup. Si `false`, l'IA prend toujours le premier template disponible pour sa coalition |
| `nbLimitSpawnedTroops` | `{0, 0}` | Plafond cumulé de troops par coalition `{RED, BLUE}` — `0` = illimité (table Lua) |
| `extractableGroups` | `[]` | Noms des groupes pré-placés dans le Mission Editor extractibles au menu F10 (liste de chaînes) |
| `loadableGroups` | `{...}` | Les modèles de troupes que les pilotes peuvent embarquer dans une zone de ramassage, une entrée par modèle : son nom et sa composition (fusiliers, mitrailleuses, antichars, AA, mortiers, JTAC…) |

Au lieu de (ou en plus de) lister un groupe dans `extractableGroups`, vous pouvez simplement le
nommer `EXTR_<nom>` dans le Mission Editor — aucune entrée de config nécessaire. Les deux voies
n'enregistrent le même groupe qu'une seule fois si vous utilisez les deux. Un groupe doit exister
au démarrage de la mission ; un groupe spawné ou activé plus tard n'est pas détecté.

#### L'ordre de mission d'un modèle de troupes { #the-mission-order-of-a-troop-template }

Chaque modèle de troupes (une entrée de `loadableGroups`) peut dire ce que fait son groupe de lui-même une fois déposé,
quelle que soit la façon dont il arrive au sol : posé ou en fast-rope par un pilote, parachuté (virtuel ou animé),
déposé par un transport IA, ou créé par un script. Un groupe qu'un pilote extrait puis dépose à nouveau garde l'ordre
de son modèle.

| `dropOrder` | Ce que fait le groupe | Si rien ne convient |
|---|---|---|
| `zoneThenEnemyThenWander` (défaut) | Marche vers le centre de la [zone de waypoint](zones.md#waypoint-zones-wpz) où il arrive ; hors de toute zone, vers le groupe terrestre ennemi le plus proche dans `maximumSearchDistance` ; s'il n'y en a aucun, vers un point au hasard à moins de `maximumMoveDistance` de là où il a été déposé | Reste où il a été déposé si les deux distances valent `0` |
| `zoneOnly` | Marche vers le centre de la zone de waypoint de son camp la plus proche, même s'il arrive hors de toute zone ; il ignore les ennemis en chemin | Reste où il a été déposé (aucune zone de waypoint) |
| `enemyOnly` | Marche vers le groupe terrestre ennemi le plus proche dans `maximumSearchDistance`, même s'il arrive dans une zone de waypoint | Reste où il a été déposé (aucun ennemi à portée) : pas de marche au hasard |

Le point que CTLD compare aux zones de waypoint dépend de la façon dont le groupe arrive au sol : pour un groupe
parachuté, c'est le point d'atterrissage de son premier soldat (voir
[ce que fait un groupe déposé par défaut](zones.md#what-a-dropped-group-does-by-default)).

Un modèle sans `dropOrder` reçoit le défaut, le comportement de CTLD avant ce réglage. Dans ctld-tools, le tableau des
groupes de troupes a une colonne **Ordre de mission après atterrissage** : sa liste affiche des libellés lisibles, et chaque valeur a une
infobulle qui dit ce que fait le groupe. Dans une configuration écrite à la main :

```yaml
loadableGroups:
- name: Assault Squad
  inf: 6
  mg: 2
  dropOrder: enemyOnly
```

Une valeur inconnue est signalée par ctld-tools, et CTLD écrit un avertissement dans son log et applique le défaut.
Les noms de l'ancienne tâche de modèle, `gotoNearestWPZ` et `AttackNearestEnemyOnLos`, sont toujours lus, comme
`zoneOnly` et `enemyOnly`.

### Simulation du poids de l'infanterie { #infantry-weight-simulation }

CTLD estime le poids de chaque groupe de troops pour vérifier s'il tient dans un transport (voir
`capabilitiesByType[type].maxTroopsOnboard` et les poids de véhicules). Chaque soldat pèse un
aléatoire de 90–120 % de `SOLDIER_WEIGHT`, plus l'équipement et le matériel propre au rôle.

| Paramètre | Défaut | Description |
|---|---|---|
| `SOLDIER_WEIGHT` | `80` | Poids corporel de base par soldat (kg) |
| `KIT_WEIGHT` | `20` | Casque + sac à dos par soldat (kg) |
| `RIFLE_WEIGHT` | `5` | Équipement standard de fusilier (kg) |
| `MANPAD_WEIGHT` | `18` | Tube MANPAD du soldat AA (kg) |
| `RPG_WEIGHT` | `7.6` | RPG + roquette du soldat AT (kg) |
| `MG_WEIGHT` | `10` | Arme du mitrailleur + bande de 200 cartouches (kg) |
| `MORTAR_WEIGHT` | `26` | Tube + obus de l'équipe de mortier (kg) |
| `JTAC_WEIGHT` | `15` | Laser + radio + jumelles du JTAC (kg) |
| `CIV_WEIGHT` | `2` | Effets personnels légers pour le rôle civil (kg) |

### FOB

| Paramètre | Défaut | Description |
|---|---|---|
| `enabledFOBBuilding` | `true` | Autorise la construction de FOB depuis des crate |
| `troopPickupAtFOB` | `true` | Autorise le pickup de troops aux FOB construits |
| `troopPickupAtFARP` | `true` | Autorise le pickup de troops aux FARP construites |
| `fobMinDistanceFromZones` | `500` | Distance minimale (m) de toute zone logistique à laquelle un FOB peut être déployé |
| `fobLogisticZoneRadius` | `150` | Rayon (m) de la zone logistique créée autour d'un FOB déployé |
| `fobTroopPickupRadius` | `150` | Rayon (m) dans lequel les troops peuvent embarquer à un FOB |
| `farpTroopPickupRadius` | `150` | Rayon (m) dans lequel les troops peuvent embarquer à une FARP |
| `fobDestructionThreshold` | `0.5` | Fraction d'objets de scène détruits avant qu'un FOB soit considéré perdu (0.0–1.0) |
| `enableFARPRepack` | `true` | Autorise les joueurs à pack une scène FARP déployée de nouveau en crate pour redéploiement |
| `fatCowEnabled` | `true` | Fat Cow : un CH-47 qui ouvre une FARP approvisionnée avec ce qu'il transporte — voir [Fat Cow](fat-cow.md) pour ce réglage et les autres `fatCow*` |

!!! note
    Le nombre de crate nécessaires pour construire un FOB n'est **pas** un réglage global — il
    provient du modèle de scène FOB (`cratesRequired`, défaut 3), collectées dans un rayon de
    750 m. Voir [Scenes & FOB](scenes-fob.md).

### Véhicules & packing { #vehicles-packing }

| Paramètre | Défaut | Description |
|---|---|---|
| `enablePackingVehicles` | `true` | Autorise le pack des véhicules de nouveau en crate |
| `spawnedUnitsPlayerCanDrive` | `true` | Si `true`, les unités au sol créées par un geste (troops déposées ou parachutées, équipe JTAC, véhicule transporté, déchargé ou déballé d'une crate, système AA) peuvent être conduites par un joueur Combined Arms ou un game master, comme dans CTLD v1. `false` les crée non conduisibles. Les véhicules de soutien et les gardes d'une FARP restent non conduisibles dans les deux cas |
| `groundVehicleWeights` | `{...}` | Poids (kg) par type DCS de véhicule, comparé au `maxVehicleWeight` de chaque appareil pour le transport de véhicule entier (table Lua) |
| `capabilitiesByType` | `{...}` | Table unifiée des capacités par appareil — voir [Capacités par appareil](#per-aircraft-capabilities) ci-dessous |

### Parachute

| Paramètre | Défaut | Description |
|---|---|---|
| `enableParachuteDrop` | `true` | Interrupteur maître pour le parachutage (caisses, troupes, véhicules). À `false`, toutes les entrées F10 « Parachute » sont masquées pour tous les appareils, quelle que soit leur capacité `canParachuteDrop` |
| `parachuteDescentRateTroops` | `5` | Vitesse de descente (m/s) du **parachutage virtuel des troupes** seulement. Le parachutage animé descend à la vitesse que fixe DCS (environ 4,3 m/s) ; il demande le [mod ParaSimNative](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative) sur le serveur (voir ci-dessous) |

#### Parachutage animé des troupes (mod ParaSim) { #animated-troop-parachute-parasim-mod }

Pour que les pilotes **voient** leurs troupes sauter et descendre sous voile, installez le mod **ParaSim**
([le télécharger ici](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative)) sur la machine qui fait tourner la mission :
le serveur dédié, ou le PC en solo.

- **Version et installation.** ParaSimNative **0.3 ou plus**, sur le serveur seulement : les clients n'installent
  rien. Il n'y a aucun réglage CTLD : quand le mod est là et fonctionne, CTLD s'en sert pour tout parachutage de
  troupes.
- **Ce qui change.** Les soldats sautent l'un après l'autre de l'appareil, sous leurs noms d'unité définitifs, et le
  groupe est recréé sous son propre nom là où ils se sont posés, avec ses vrais types d'unités (le servant d'un
  mortier à côté de son mortier). CTLD fait ensuite ce qu'il faisait avant : le groupe est un groupe déposé, son
  JTAC pointe au laser, il reçoit son ordre (l'[ordre de mission](#the-mission-order-of-a-troop-template) de son modèle).
- **Le repli.** Sans le mod, avec une version antérieure à 0.3, ou quand le mod signale qu'il n'est pas prêt (par
  exemple après une mise à jour de DCS), CTLD garde son parachutage virtuel des troupes, inchangé. Le log de CTLD
  dit pourquoi, une fois par mission : `animated troop parachute not used (…): virtual troops parachute`.
- **Pendant la descente**, les soldats sont déjà des unités au sol, sous leurs noms définitifs. Vos propres
  scripts qui comptent les unités au sol (zones, conditions de victoire) les voient avant que le groupe existe.
- **Limites.** Seul le parachutage des troupes est concerné : caisses et véhicules gardent le leur. Un mortier et un
  JTAC ne suivent pas de route dans DCS : ils restent là où ils se sont posés quand leur groupe se met en marche
  (limite connue, notée dans la roadmap du projet).

### Beacons

| Paramètre | Défaut | Description |
|---|---|---|
| `enabledRadioBeaconDrop` | `true` | Autorise le déploiement de beacon |
| `deployedBeaconBattery` | `30` | Durée de vie de la batterie du beacon (minutes) |
| `beaconRefreshInterval` | `60` | Fréquence (secondes) à laquelle CTLD relance les émissions radio de chaque balise déployée et la contrôle : une balise à batterie vide ou dont une unité est détruite est retirée |
| `radioSound` | `"beacon.ogg"` | Fichier son du beacon — l'outil le place dans le `.miz` ; si vous installez à la main, ajoutez-le vous-même, sinon les balises resteront muettes. `CTLD_beacon_custom.ogg` désigne [un son que vous avez choisi](ctld-tools.fr.md#beacon-sounds) |
| `radioSoundFC3` | `"beaconsilent.ogg"` | Fichier de beacon silencieux pour les appareils FC3, même règle (personnalisé : `CTLD_beaconsilent_custom.ogg`) |

### Systèmes AA { #aa-systems }

| Paramètre | Défaut | Description |
|---|---|---|
| `AASystemLimitBLUE` | `20` | Nombre max de systèmes AA actifs pour BLUE |
| `AASystemLimitRED` | `20` | Nombre max de systèmes AA actifs pour RED |
| `AASystemCrateStacking` | `false` | Autorise plusieurs jeux de crate à ajouter des launchers supplémentaires (N×crates → N×launchers) |

### JTAC

| Paramètre | Défaut | Description |
|---|---|---|
| `JTAC_LIMIT_BLUE` | `10` | Nombre max d'objets JTAC que BLUE peut spawn (quota fixe — non réapprovisionné lorsqu'un JTAC est tué) |
| `JTAC_LIMIT_RED` | `10` | Nombre max d'objets JTAC que RED peut spawn (idem) |
| `JTAC_dropEnabled` | `true` | Autorise le spawn de crate JTAC depuis F10 |
| `JTAC_maxDistance` | `10000` | Portée en ligne de vue du JTAC (mètres) |
| `JTAC_lock` | `"all"` | Filtre de cible : `"vehicle"` \| `"troop"` \| `"all"` |
| `JTAC_targetDeconfliction` | `true` | Si `true`, un JTAC ignore une cible qu'un autre JTAC lase déjà, pour que deux JTAC ne marquent pas la même cible. Si `false`, chacun prend la cible la plus proche |
| `JTAC_location` | `true` | Si `true`, le message de nouvelle cible d'un JTAC donne la position de la cible : latitude/longitude (format selon `location_DMS`), MGRS et altitude |
| `JTAC_laseIntervalSeconds` | `15` | Pendant qu'un JTAC lase, fréquence (secondes) à laquelle il revérifie sa cible (détruite, hors de vue) et y replace son laser |
| `JTAC_searchIntervalSeconds` | `10` | Fréquence (secondes) à laquelle un JTAC sans cible recherche de nouveau ; c'est aussi son rythme en veille ou transporté dans un appareil |
| `JTAC_jtacStatusF10` | `true` | Affiche la section JTAC Status du menu F10 : une commande d'état et un sous-menu par JTAC actif de la coalition du joueur |
| `JTAC_allowStandbyMode` | `true` | Autorise l'activation/désactivation du lasing |
| `JTAC_laseSpotCorrections` | `true` | Anticipe les cibles mobiles, en tenant compte du vent et de la vitesse de la cible |
| `JTAC_allow9Line` | `true` | Autorise les requêtes 9-line |
| `JTAC_allowSmokeRequest` | `true` | Autorise les requêtes de smoke-on-target |
| `JTAC_smokeOn_RED` | `false` | Active le marquage smoke pour les JTAC RED |
| `JTAC_smokeOn_BLUE` | `false` | Active le marquage smoke pour les JTAC BLUE |
| `JTAC_smokeColour_RED` | `4` | Couleur de smoke du JTAC RED — 0=Green 1=Red 2=White 3=Orange 4=Blue |
| `JTAC_smokeColour_BLUE` | `1` | Couleur de smoke du JTAC BLUE — 0=Green 1=Red 2=White 3=Orange 4=Blue |
| `JTAC_smokeMarginOfError` | `50` | Rayon max d'erreur de placement aléatoire (m) pour la smoke |
| `JTAC_smokeOffset_x` | `0.0` | Offset Est/Ouest fixe (m) ajouté avant l'erreur aléatoire |
| `JTAC_smokeOffset_y` | `2.0` | Offset vertical fixe (m) — garde la smoke visible au-dessus du terrain |
| `JTAC_smokeOffset_z` | `0.0` | Offset Nord/Sud fixe (m) ajouté avant l'erreur aléatoire |
| `JTAC_droneRadiusNoLase` | `2000` | Rayon d'orbite (m) tant qu'un JTAC drone cherche sans laser |
| `JTAC_droneRadiusOnLase` | `1000` | Rayon d'orbite (m) une fois qu'un JTAC drone illumine une cible — plus serré, pour rester près de ce qu'il désigne |
| `JTAC_droneAltitude` | `3000` | Altitude d'orbite AGL (m) des JTAC drones, utilisée aussi pour l'altitude d'apparition |
| `JTAC_droneSpeed` | `150` | Vitesse d'orbite (km/h) des JTAC drones, utilisée aussi pour la vitesse d'apparition |
| `enableAutoOrbitingFlyingJtacOnTarget` | `true` | Si `true`, un JTAC volant (drone) tourne autour de sa cible dès qu'il la lase, à `JTAC_droneRadiusOnLase`. Si `false`, il garde sa route initiale |
| `jtacLaserCodeMin` | `1111` | Plus petit code laser que CTLD attribue automatiquement |
| `jtacLaserCodeMax` | `1688` | Plus grand code laser que CTLD attribue automatiquement (attribué en premier) |

#### Codes laser et radio des JTAC { #laser-codes-and-jtac-radio }

CTLD attribue les codes laser automatiquement dans `jtacLaserCodeMin`..`jtacLaserCodeMax`, en écartant tout code contenant un `0` ou un `9` (dans DCS, les chiffres après le premier vont de 1 à 8 — à confirmer en jeu : `1199` est-il refusé ?).
Avec les valeurs par défaut, cela fait 384 codes.

Un code **imposé** par un script (`CTLDJTACManager:autoLase(groupe, 1688, ...)`, `ctld.JTACAutoLase`) est réservé définitivement : CTLD ne l'attribue jamais automatiquement, même après la mort du JTAC.
Si un JTAC détient déjà ce code automatiquement — par exemple un groupe pré-placé que CTLD a codé au démarrage —, il reçoit un nouveau code et l'annonce à sa coalition sur la radio qu'il utilisait.
Deux JTAC imposés sur le même code le gardent tous les deux, avec un avertissement dans le log.

Un JTAC s'annonce sur la **radio** passée à `autoLase` (`{ freq, mod, name }`, utilisée telle quelle ; `name` vaut par défaut le nom du groupe).
Sans radio, il utilise la fréquence FM dérivée de son code laser.

#### Groupes JTAC pré-placés (auto-détection) { #pre-placed-jtac-groups-auto-detection }

CTLD détecte au démarrage les groupes JTAC placés dans le Mission Editor. Un groupe est reconnu
comme JTAC lorsque son **nom de groupe contient `jtac`** (insensible à la casse) — par exemple
`jtac_blue_1`, `JTAC_Red_Forward`, `blue_jtac_drone`.

!!! warning "Naming rule (mandatory)"
    Tout groupe JTAC placé dans le Mission Editor **doit** inclure `jtac` dans son nom de groupe.
    CTLD utilise le nom de groupe — pas le type d'unité — pour identifier les JTAC pré-placés. Un
    groupe contenant un Hummer ou un SKP-11 ne sera **pas** détecté à moins que son nom contienne
    `jtac`. Les groupes JTAC en late-activation sont supportés et enregistrés automatiquement
    lors de leur activation.

### RECON

| Paramètre | Défaut | Description |
|---|---|---|
| `reconF10Menu` | `true` | Active le sous-menu F10 RECON |
| `reconEnabled` | `false` | Interrupteur maître — doit être `true` pour que les commandes de scan fonctionnent |
| `reconSearchRadius` | `5000` | Rayon de scan en ligne de vue (mètres) |
| `reconMinAltitude` | `50` | Altitude AGL minimale (m) requise pour effectuer un scan |
| `reconRefreshInterval` | `10` | Intervalle de rafraîchissement automatique (secondes) |
| `reconIconScale` | `1.0` | Multiplicateur de taille d'icône (1.0 = défaut, 2.0 = double) |

### Minefield

| Paramètre | Défaut | Description |
|---|---|---|
| `showMinefieldOnF10Map` | `true` | Dessine un quadrilatère englobant sur la carte F10 lorsqu'un minefield est déployé |
| `demineRadius` | `150` | Distance max (m) du joueur au centre du minefield pour que l'entrée « Clear Mine Field » apparaisse |

Voir [Minefield](minefield.md) pour le déploiement.

## Capacités par appareil { #per-aircraft-capabilities }

`capabilitiesByType` est l'unique table qui définit chaque capacité par appareil. **Un appareil
listé ici est un transport ; un appareil absent conserve les parties de CTLD qui ne transportent
rien.** Chaque clé est le **nom de type DCS exact** de l'appareil (mods inclus, ex. `"Hercules"`,
`"76MD"`, `"UH-60L"`).

| Avec une entrée | Sans entrée |
| --- | --- |
| caisses, troupes, beacons, fumigènes | — |
| menu `CTLD`, **Check Cargo**, **RECON**, statut **JTAC** | identiques, inchangés |

Un pilote aux commandes d'un appareil que vous avez oublié de lister a donc bien un menu CTLD —
il ne transporte simplement rien. C'est le symptôme à chercher quand quelqu'un signale « le menu
est là mais il est vide ».

Dans `ctld-tools`, c'est la famille **Appareils** : choisissez un type dans la liste DCS et
remplissez le formulaire. Dans un instantané écrit à la main, cette table vit sous `mm_facing` :

```yaml
mm_facing:
  capabilitiesByType:
    UH-1H:
      cratesEnabled: true              # can load/unpack crates
      troopsEnabled: true              # can load/deploy infantry
      canParachuteDrop: true           # enables Parachute F10 entries
      canSlingload: true               # enables hover-pickup + Slingload menus
      canTransportWholeVehicle: true   # whole-vehicle transport
      useNativeDcsCargoSystem: true    # use the DCS native cargo system for crates
      convertNativeLoadToCTLD: true    # convert DCS-native cargo loads to CTLD-managed
      maxTroopsOnboard: 8              # max soldiers (overrides numberOfTroops)
      maxCratesOnboard: 1              # max crates carried at once
      maxWholeVehiclesOnboard: 1       # max whole vehicles carried at once
      maxVehicleWeight: 1360           # max whole-vehicle weight (kg) this aircraft can lift
      loadableVehiclesRED:
      - BRDM-2
      - BTR_D
      loadableVehiclesBLUE:
      - M1045 HMMWV TOW
      - M1043 HMMWV Armament
      - Hummer
    C-130J-30:
      cratesEnabled: true
      troopsEnabled: true
      canParachuteDrop: true
      canSlingload: false
      canTransportWholeVehicle: true
      useNativeDcsCargoSystem: true
      convertNativeLoadToCTLD: false
      maxTroopsOnboard: 80
      maxCratesOnboard: 22
      maxWholeVehiclesOnboard: 2
      maxVehicleWeight: 20000
      loadableVehiclesRED:
      - BRDM-2
      - BTR_D
      loadableVehiclesBLUE:
      - M1045 HMMWV TOW
      - M1043 HMMWV Armament
      - Hummer
    # ... one entry per aircraft type
```

**Référence des champs :**

| Champ | Type | Description |
| --- | --- | --- |
| `cratesEnabled` | bool | Peut charger / spawn / déballer des crate |
| `troopsEnabled` | bool | Peut charger / déployer des groupes d'infanterie |
| `canParachuteDrop` | bool | Active les entrées F10 « Parachute » |
| `canSlingload` | bool | Active le hover-pickup et les menus « Release/Cut Slingload » |
| `canTransportWholeVehicle` | bool | Peut charger et redéployer des véhicules entiers |
| `useNativeDcsCargoSystem` | bool | Si `true`, CTLD fait spawn les crate comme objets cargo DCS (intégration cargo native). Si `false`, les crate sont créées directement comme objets statiques |
| `convertNativeLoadToCTLD` | bool | Si `true`, une crate chargée via l'UI cargo DCS est convertie en crate gérée par CTLD une fois que DCS l'a libérée, ce qui demande les portes de soute ouvertes au sol : portes fermées, la crate reste une crate DCS normale et le pilote est invité à les ouvrir, puis à utiliser F10 > CTLD > Crate Commands > Ajouter le parachute. Mettre à `true` pour les hélicoptères où l'UI cargo DCS est exposée mais où le parachute CTLD est nécessaire (`UH-1H`, `CH-47Fbl1`) ; laisser à `false` pour les appareils qui s'appuient sur le cargo natif DCS pour les opérations au sol (`C-130J-30`, `Hercules`) |
| `maxTroopsOnboard` | number | Nombre max de soldats que cet appareil peut transporter (surcharge `numberOfTroops`) |
| `maxCratesOnboard` | number | Nombre max de crate chargées à la fois (repli : 1 pour les types non listés) |
| `maxWholeVehiclesOnboard` | number | Nombre max de véhicules entiers transportés à la fois (0 = désactivé) |
| `maxVehicleWeight` | number | Poids max de véhicule entier (kg) que cet appareil peut soulever ; les véhicules plus lourds sont ignorés par l'auto-pickup de l'IA. Omettre ou mettre à `nil` pour illimité |
| `loadableVehiclesRED` | string[] | Noms de type DCS des véhicules de coalition RED que cet appareil peut transporter entiers |
| `loadableVehiclesBLUE` | string[] | Noms de type DCS des véhicules de coalition BLUE que cet appareil peut transporter entiers |

!!! note
    Quand `canTransportWholeVehicle = true` et que `loadableVehiclesRED/BLUE` liste un type de
    véhicule, ce type apparaît dans le menu F10 **Request Equipment**. Le sélectionner fait spawn
    le véhicule comme unité en attente près du transport (au lieu d'une crate) ; le pilote le
    charge ensuite depuis le cockpit. Voir le [guide Pilote](../pilot/index.md) pour le
    déroulement en cockpit.

Les appareils **non** listés dans `capabilitiesByType` ne reçoivent aucun menu CTLD. L'instantané
étant complet, la table que vous livrez *est* la table utilisée par CTLD : incluez chaque appareil que
vous voulez rendre CTLD-capable. Pour changer un seul champ sur un seul appareil — disons
`maxTroopsOnboard` sur le `Mi-8MT` — partez de la table par défaut et modifiez ce champ sur place ;
n'écrivez pas une table ne contenant que votre appareil, sinon tous les autres types perdent leurs
menus. `ctld-tools` s'en charge : il part toujours de la table par défaut complète et marque les
champs que vous avez modifiés.

## Contrôle d'accès { #access-control }

Deux paramètres décident quelles unités joueur reçoivent les menus F10 de CTLD.

| Paramètre | Défaut | Description |
|---|---|---|
| `addPlayerAircraftByType` | `true` | Comment CTLD sélectionne les unités joueur qui reçoivent les menus |
| `transportPilotNames` | `{...}` | Liste blanche de **noms d'unité** DCS — active quand `addPlayerAircraftByType = false`, et toujours utilisée pour les transports IA |

**`addPlayerAircraftByType = true`** (défaut) — tout joueur dont le type d'appareil est listé
dans `capabilitiesByType` obtient automatiquement les menus CTLD en entrant dans un slot.
Recommandé pour les serveurs multijoueurs ouverts.

**`addPlayerAircraftByType = false`** — seuls les noms d'unité explicitement listés dans
`transportPilotNames` obtiennent les menus de **transport**. Utilisez ceci pour réserver le
travail de transport à un ensemble fixe de slots nommés (ex. une escadrille de transport
dédiée). Les appareils CTLD-capables **non** listés rejoignent la mission normalement et ne
transportent ni troupes, ni caisses, ni véhicules — quel que soit leur type.

Ils conservent en revanche les fonctions CTLD qui n'ont rien à voir avec le transport :
**reconnaissance**, **fumigènes**, **List Beacons**, **JTAC Status** et **List active FOBs**.
N'importe quel pilote peut s'en servir, un chasseur compris, et les couper n'a jamais été le
but de ce réglage. Chacune garde son propre interrupteur global (`reconF10Menu`,
`enableSmokeDrop`, `enabledRadioBeaconDrop`, `JTAC_jtacStatusF10`) si vous voulez la
supprimer pour tout le monde.

!!! warning "Modifié en 2.0.0-rc11"
    Avant la rc11, un pilote absent de la liste n'avait **aucun** menu CTLD. Si votre mission
    comptait là-dessus pour masquer CTLD entièrement, désactivez les quatre réglages ci-dessus.

```yaml
mm_facing:
  addPlayerAircraftByType: false
  transportPilotNames:
  - transport_slot_1
  - transport_slot_2
  - transport_slot_3
```

!!! note "AI transports"
    Les transports IA utilisent toujours `transportPilotNames`, indépendamment de
    `addPlayerAircraftByType`. Ajoutez-y les noms d'unité IA pour activer le comportement
    d'auto-pickup / drop-off.

## Où le reste se configure { #where-the-rest-is-configured }

La configuration qui n'est pas globale vit sur des pages dédiées :

| Sujet | Page |
|---|---|
| Zones de troop / logistique / extract / waypoint (`troopZones`, `aiZones`, `wpZones`, `logisticUnits`…) | [Zone setup](zones.md) |
| Construction de FOB et déploiement de scène | [Scenes & FOB](scenes-fob.md) |
| `spawnableCrates`, descripteurs de crate et templates AA | [Crate catalogue](crates-catalogue.md) |
| Déploiement de minefield | [Minefield](minefield.md) |
| Localisation et surcharges de traduction | [Translations](translations.md) |
| Compatibilité v1 `ctld.*` pour les scripts existants | [Legacy API](legacy-api.md) |

Pour opérer CTLD depuis le cockpit (le menu F10), voir le [guide Pilote](../pilot/index.md).
