# Assemblage des systèmes AA { #aa-system-assembly }

`CTLDCrateAssemblyManager` (`src/CTLD_aasystem.lua`) transforme plusieurs crates déballés à
proximité les uns des autres en un système de défense antiaérienne complet. C'est un singleton
obtenu via `CTLDCrateAssemblyManager.getInstance()`, qui couvre trois opérations sur les
systèmes pris en charge — **HAWK, Patriot, NASAMS, BUK, KUB, S-300** :

- **assemblage** — spawn d'un système complet une fois que tous les crates de pièces requis sont packés ensemble ;
- **rearm** — ajout de launchers à un système complet existant ;
- **réparation** — respawn sur place d'un système endommagé.

Le manager conserve un unique champ, `_completeSystems` (`groupName → { details, template }`),
qui suit chaque système qu'il a spawné afin de pouvoir ensuite les compter, les rearm ou les
réparer.

## Templates

Les templates sont dans le catalogue, `aaSystemTemplates` (catalogue 2.9.0) : une entrée par système, indexée par son
display name, décrite pour les mission makers dans [Systèmes AA](../../mission-maker/aa-systems.md). Au chargement de
la config, `CTLDCrateAssemblyManager.buildTemplates(map)` les transforme en `CTLDCrateAssemblyManager.TEMPLATES`,
triés par nom :

```lua
{
    name = "HAWK AA System", side = 2, count = 5,   -- count = nombre de pièces
    overCrating = "reinforce", minSpacing = 10, depthStep = 30, clearance = 50, active = true,
    parts = {
        { DCSTypename = "Hawk ln", desc = "HAWK Launcher", crateWeight = 1004.01, launcher = true,
          traverse = 360, units = { { angle = 0, distance = 50, heading = 0 }, ... } },
        ...
    },
}
```

`units` suit la convention polaire des étapes de scène : `angle` 0 dans l'axe de défense principal, 90 à sa droite,
`distance` depuis le centre du site, `heading` relatif à l'axe. `traverse` est l'angle de couverture de la pièce.
`buildTemplates` journalise un avertissement quand deux templates partagent un poids de caisse. Une ancienne config
sans `aaSystemTemplates` garde les templates livrés, et son `aaLaunchers` numérique redimensionne leurs launchers via
`resizeLaunchers(map, n)` (espacement de CTLD 2).

Un template inactif (`active = false`) disparaît de la mission : `inactiveWeights()` retire ses caisses de Request
Equipment, `tryUnpackOrRepair` répond qu'il n'est pas disponible, la sélection des zones IA l'ignore et
`spawnSystemAt` le refuse.

## Les crates AA dans `spawnableCrates` { #crate-injection-into-spawnablecrates }

Les crates AA déployables sont des **entrées de catalogue ordinaires** dans `src/CTLD_config.yaml`,
sous les sections `SAM mid range` et `SAM long range`. Elles ne sont plus générées à l'exécution :
l'ancienne étape `CTLDCrateAssemblyManager.injectAACrates(spawnableCrates)` a été supprimée et son
résultat déplié une fois dans le YAML (comparé au golden de l'ancienne injection). Les crates
transitent donc par les passes normales de `CTLDCrateManager._processSpawnableCrates()`, comme
n'importe quelle autre crate.

Chaque section contient donc, explicitement :

1. une entrée de crate par pièce qui porte un `weight` (les pièces `NoCrate` avec un poids obtiennent
   tout de même une entrée de menu mais ne sont pas comptées dans le set) ;
2. une entrée `mixedSet` **All crates** listant les poids des pièces non-`NoCrate` ;
3. l'entrée du crate de réparation, taguée avec le flag interne `_repairFor = <nom du template>`
   (ce n'est pas un type name DCS).

`CTLDCrateAssemblyManager.TEMPLATES` porte les **règles d'assemblage** dont le runtime a besoin —
pièces, count, launcher, disposition — construites depuis `aaSystemTemplates` ; chaque pièce désigne sa caisse
par `crateWeight`. Une section peut
contenir à la fois des entrées AA et des entrées de crate ordinaires ; ce qui change, c'est
seulement que plus rien n'injecte les entrées AA à votre insu.

## Assemblage, rearm et réparation { #assembly-rearm-and-repair }

Le contrôleur de menu M7 appelle le point d'entrée unique avant de retomber sur un unpack
standard :

```lua
local aam     = CTLDCrateAssemblyManager.getInstance()
local handled = aam:tryUnpackOrRepair(heli, crate, allCrates, radius)
-- if handled == false, the caller performs the standard unpack.
```

`tryUnpackOrRepair` résout le template à partir du descripteur du crate le plus proche
(`getTemplateForUnit(unit, _repairFor)`). Si le crate n'appartient à aucun template, elle renvoie
`false`. Sinon, elle aiguille :

- `_repairFor` défini → `_repair()` ;
- sinon → `_assemble()`.

**`_assemble`** tente d'abord la voie rearm lorsque le crate le plus proche est le launcher du
template (`_getLauncherUnit`) et qu'un système complet de ce template existe à moins de
`_REARM_DIST` (300 m). Sinon, elle collecte tous les crates au sol dont le type appartient au
template et qui se trouvent dans le rayon d'assemblage (`radius`, par défaut `_ASSEMBLY_DIST` =
500 m) de l'origine de référence, vérifie la complétude par pièce (`found >= required`) et — si la
limite de systèmes de la coalition l'autorise — détruit les crates consommés et spawn le groupe.
Les pièces manquantes produisent un message `Cannot build …` par groupe, listant chaque manque.

Lorsque `AASystemCrateStacking` est activé, chaque pièce est construite `max(1, floor(found / required))` fois
(jeux de caisses complets) ; les pièces `NoCrate` suivent un seul jeu. L'emplacement des jeux en plus vient de
`layout(template, sets)`, ci-dessous.

**`_rearm`** capture les positions, types et caps actuels du système complet existant, le détruit,
le respawn entièrement rearm dans la même disposition, puis détruit le crate de launcher.

**`_repair`** utilise les `details` persistés (positions/types/caps capturés au spawn) pour
respawner sur place un système endommagé, puis détruit le crate de réparation. Si aucun système
endommagé du template ne se trouve à moins de `_REARM_DIST`, elle signale `Cannot repair …`.

## Géométrie de spawn { #spawn-geometry }

Le site est construit **devant le transport de déballage, tourné selon son cap** (l'axe de défense principal) : le
centre est à `centreDistance(template, sets)` mètres devant (`max(100, unité la plus éloignée + clearance)`), et
`computeSite(template, centre, axis, sets)` tourne chaque unité de `layout(template, sets)` selon l'axe.

`layout` renvoie un `{ type, angle, distance, heading }` par unité. Un seul jeu donne le dessin. Les jeux en plus
suivent l'`overCrating` de la pièce, sinon celui du template : `reinforce` intercale les unités en plus entre celles
du dessin (empilement de CTLD 2), `opposite` tourne la pièce de `360 * j / sets`, `depth` éloigne chaque unité en
plus de `depthStep` mètres. Les unités du dessin ne bougent jamais ; chaque unité en plus s'éloigne ensuite du
centre, mètre par mètre, jusqu'à être à `minSpacing` de toutes les unités déjà placées. `_spawnGroup()` construit le
groupe `Group.Category.GROUND` via `ctld.utils.dynAdd`.

## Limites de systèmes { #system-limits }

`countComplete(coalitionId)` compte les systèmes vivants dans `_completeSystems` qui contiennent
encore au moins `template.count` types de pièces uniques vivants. `getAllowedCount(coalitionId)`
renvoie le plafond par coalition défini dans la config :

| Clé de config | Rôle | Défaut |
| --- | --- | --- |
| `AASystemLimitBLUE` | nombre max de systèmes complets pour BLUE | 20 |
| `AASystemLimitRED` | nombre max de systèmes complets pour RED | 20 |
| `AASystemCrateStacking` | des jeux complets de caisses en plus construisent un site plus grand (`layout`) | `false` |

L'assemblage est refusé avec un message de rupture de pièces lorsque `active + 1 > allowed`.

## Livraison par zone IA (`isAASystem`) { #ai-zone-delivery-isaasystem }

Les transports IA peuvent livrer un système entier sans assemblage de crates. Un dropoff résout
le type livré via `CTLDZoneManager` (`getTypeAt`), qui tague les templates AA avec
`isAASystem = true` lorsque `getTemplateByName(typeName)` correspond ; un mission maker le demande
via le `vehicleStock` d'une zone :

```lua
vehicleStock = { ["HAWK AA System"] = 1 }
```

Dans `CTLDCoreManager:onAILand`, lorsque l'entrée sélectionnée porte `isAASystem`, la branche de
dropoff appelle :

```lua
CTLDCrateAssemblyManager.getInstance():spawnSystemAt(vEntry.type, pt, coa, u:getCountry(), axis)
```

`spawnSystemAt(templateName, point, coa, countryId, axis)` résout le template par son display name,
applique la même limite de coalition, construit le site devant `point` tourné selon `axis` (le cap du transport),
spawn le groupe, l'enregistre dans `_completeSystems` et publie `OnAASystemDeployed`.

## Événements { #events }

Le manager publie sur le [bus d'événements](../events.md) via
`EventDispatcher.getInstance():publish(...)` :

| Événement | Quand |
| --- | --- |
| `OnAASystemDeployed` | un système complet est assemblé (assemblage de crates ou livraison IA) |
| `OnAASystemRearmed` | des launchers sont ajoutés à un système complet existant |
| `OnAASystemRepaired` | un système endommagé est respawné sur place |

Chaque payload porte `systemName`, `groupName`, `coalition`, `timestamp` et (sauf pour le
déploiement IA) l'unité `heli` ; les payloads de déploiement incluent également `position`.

## Voir aussi { #related }

- [Crates](crates.md) — spawn/chargement/déchargement des crates et le menu unpack M7 qui pilote l'assemblage
- [Architecture](../architecture.md) — l'idiome manager/singleton et la séquence d'init
- [Événements](../events.md) — le bus d'événements et le catalogue complet
