# Roadmap — CTLD

Registre d'idées futures non encore formalisées en lots backlog. Format minimal : titre + contexte.
Avant toute création de lot, vérifier si l'idée est déjà ici et formaliser depuis l'entrée existante.
Chemin vers la formalisation : `grill-with-docs` → `to-prd` → `to-issues`.

---

## AA System → Scenes — Remplacer CTLDCrateAssemblyManager par des scènes

Contexte: analyser si la mécanique AA system (`CTLD_aasystem.lua` / `CTLDCrateAssemblyManager`)
peut être remplacée par des scènes pilotées par `CTLDSceneManager`. Les scènes gèrent déjà le
spawn ; la question porte sur la mécanique d'*assembly* (construction progressive depuis des
caisses) : absorbable par les scènes, ou couche séparée inévitable ?

## ctld-tools — dépréciation du companion asset-check

Contexte (émergé du grill TUI). Le **companion asset-check** (`tools/companion/asset_check.lua`)
fait exactement la même validation que `ctld-tools validate` (même datamine stock + `modTypes`
déclarés par le MM, depuis `FIX-VALIDATE-MODTYPES`, PR #87), mais **dans DCS après coup** →
largement **redondant** avec `ctld-tools`. À déprécier/retirer. Résidu couvert : les types
**injectés au runtime** (scènes de plugins) que le design-time ne voit pas — marginal, et rattrapé
par le test-en-DCS. `logDefaults` reste (debug power-user). Décision David (2026-07-20) : pas
maintenant, à faire en lot séparé.

## ctld-tools — générer les tableaux de config de la doc depuis le schéma

Les **descriptions** des settings (EN+FR) vivent désormais dans `src/CTLD_config_schema.yaml`
(seedées depuis `configuration(.fr).md`, lot CTLD-TOOLS-TUI-POLISH) et sont affichées + cherchables
dans la TUI. Il reste une **duplication** : les tableaux de settings de `docs/mission-maker/
configuration.md` / `.fr.md` répètent ces descriptions. Candidat lot : **générer** ces tableaux depuis
le schéma (le schéma est la source de vérité) pour supprimer la double maintenance.

## ctld-tools — descriptions manquantes pour une trentaine de réglages

Constaté le 2026-08-10 (~44 réglages), recompté le 2026-11-30 : **31** entrées de `src/CTLD_config_schema.yaml` n'ont
pas de `description`. Une dizaine sont des listes (`capabilitiesByType`, `extractableGroups`, `groundVehicleWeights`,
`loadableGroups`, `logisticUnits`, `spawnableCrates`, `spawnableCratesModels`, `transportPilotNames`, `troopZones`,
`wpZones`) ; `tableFields` décrit les champs de six d'entre elles, mais rien ne décrit `extractableGroups`,
`logisticUnits`, `spawnableCratesModels` ni `transportPilotNames`. Les autres sont des réglages simples : `JTAC_jtacStatusF10`,
`JTAC_laseIntervalSeconds`, `JTAC_location`, `JTAC_searchIntervalSeconds`, `JTAC_targetDeconfliction`,
`beaconAutoRefreshLayer`, `beaconIconRadius`, `beaconLayerEnabled`, `beaconRefreshInterval`, `beaconTextSize`,
`crateSpacing`, `debugScreenLogDuration`, `dynamicZoneRadius`, `enableAutoOrbitingFlyingJtacOnTarget`,
`groundAglThreshold`, `hoverTime`, `maxDistanceFromCrate`, `smokeAutoResume`, `smokeAutoResumeInterval`,
`smokeRefreshInterval`, `spawnDistanceInCircle`. Les inventer serait contraire à la règle zéro-supposition : chacune
doit être écrite d'après le code qui lit le réglage. Une dette de documentation, pas un lot en soi.

## Lien générique zone ↔ objet de référence (owner-triggered)

Idée écartée comme prématurée, à reconsidérer : le registre générique `linkZonesToOwner` /
`unlinkOwner` n'est PAS construit. `FEAT-FARP-TROOP-PICKUP` a confirmé que le FARP (le seul second
candidat « propriétaire composite » envisagé) n'en a pas besoin (Airbase binaire, pas un jugement
composite comme le FOB) — il ne reste qu'un seul consommateur réel (le FOB), ce qui rend le registre
générique prématuré (CLAUDE.md, pas d'abstraction spéculative). À reconsidérer si un vrai deuxième
propriétaire composite apparaît un jour.

## Cargo natif — adopter les objets que CTLD ne suit pas

Le lot `FIX-NATIVE-CARRY-DETECTION` ignore (trace debug) tout objet de la liste de cargo à bord qui n'est pas un
véhicule ou une caisse suivi : cargo créé par la tablette de loadmaster, caisses d'éditeur de type inconnu
(`ammo_cargo` posé dans l'éditeur). Idée : les adopter comme caisses génériques CTLD, pour qu'elles
bénéficient du suivi (déballage, menus). À cadrer : quel descripteur, quelle coalition, quel poids.
Voisine de l'issue [#332](https://github.com/VEAF/CTLD/issues/332) (lot `FIX-NATIVE-GROUND-UNLOAD-LOST`), qui
concerne des caisses que CTLD suit et perdait au déchargement, pas du cargo étranger. Le rattachement d'une caisse à
un objet DCS retrouvé par son nom, ajouté par ce lot, pourrait servir ici aussi.

## Cargo natif — étendre `convertNativeLoadToCTLD` aux véhicules

La conversion d'un chargement natif en chargement CTLD (UH-1H, CH-47Fbl1 par défaut) ne s'applique qu'aux
caisses. Pour les types dont l'interface cargo DCS accepterait un véhicule entier, la même conversion
donnerait accès au parachute virtuel et aux menus de CTLD. Non applicable au Mi-8MT, dont l'interface cargo
DCS n'accepte que des caisses (constaté en jeu).

## Cargo natif — limite de poids des véhicules appliquée pour l'IA seulement

`maxVehicleWeight` n'est appliqué qu'au chargement automatique par l'IA ; un chargement natif par un joueur
n'est limité que par DCS. Idée : une limite manuelle configurable, si le besoin se confirme.

## Véhicule `WAITING` dont l'unité a disparu reste suivi

Constaté en jeu le 2026-10-01 : `veh_15`, demandé par Request Equipment, est resté en état `WAITING` dans
`CTLDVehicleSpawner` sans unité vivante (`isExist() == false`), sans événement `OnVehicleDead`. Cause non
établie (hors du lot natif : il n'a jamais été chargé). À reproduire et à traiter.

## Cargo natif — types non vérifiés en jeu

Le CH-47F et le Mi-24P n'ont pas été vérifiés en jeu (modules non possédés) : lecture de la liste de cargo
à bord, chargement et libération. Le défaut `canTransportWholeVehicle: true` du CH-47F n'est couvert que par
busted. Le lot `FEAT-NATIVE-CRATE-SPAWN-NEAR` y ajoute les valeurs `crateSpawnDistance` du CH-47F (3,7 m) et du
Mi-24P (5,1 m), déduites de leur coque de collision seule.

Le risque d'un objet de caisse recréé par DCS sous une nouvelle identité est traité par le lot
`FIX-NATIVE-GROUND-UNLOAD-LOST` (#332) : une caisse dont l'objet a disparu est retrouvée par son nom, ou signalée
dans le journal après 10 s. Mesuré en solo sur le C-130J-30 le 2026-11-30 : jamais observé (15 caisses chargées,
un vol, déchargement au sol, sortie du slot), mais les CH-47F et Mi-24P restent à vérifier.

## Cargo natif — contrôle de position au sol d'une caisse encore listée

Idée de l'utilisateur (grill de #332, 2026-11-30), non retenue faute de cas observé : si DCS gardait dans la liste
de bord une caisse déjà sortie, comparer sa place dans le repère de l'avion à celle de son chargement, **avion au sol
seulement** (en vol, une extraction par gravité fait rouler les caisses vers l'arrière alors qu'elles sont encore à
bord). Chiffres mesurés : DCS range les caisses du C-130J-30 par paires, à 1,5 m d'écart, à partir de 9 m vers
l'avant de l'origine de l'avion, au plancher (y = -3) ; la place ne varie pas d'un demi-mètre pendant un vol. Aucune
caisse n'est restée listée après sa sortie. Demanderait un additif à l'ADR 0022 (contrôle par-dessus la liste, pas de
boîte par type) et une décision sur une caisse que DCS tient encore (le déballage laisserait une entrée fantôme dans
la tablette). À reprendre si le cas est observé.

## Cargo natif — portée de chargement et point de mesure de DCS

Constaté en jeu le 2026-10-01 (lot `FEAT-NATIVE-CRATE-SPAWN-NEAR`) : une caisse à environ 8 m du Mi-8MT se charge
par l'interface cargo native, une à 23 m est refusée pour son éloignement. La limite exacte et le point depuis
lequel DCS mesure (centre de l'appareil ou coque) n'ont pas été établis ; la valeur déclarée étant la distance de
dégagement de coque, la plus proche possible, cette borne ne la change pas. Ce qui limite réellement un
chargement, c'est la capacité de la soute (Mi-8MT trois caisses, UH-1H une), pas le poids (DCS n'applique pas le
plafond affiché) ni la distance. À mesurer si un besoin d'éloigner les caisses apparaît.

## ctld-tools — la complétion ne couvre que les tables clé → entrée

Le lot `FEAT-CTLD-TOOLS-CONFIG-COMPLETION` (PR #222) complète les champs scalaires manquants des entrées d'une
table identifiée par clé (`capabilitiesByType`, `spawnableCratesModels`) quand la configuration est plus ancienne
que le catalogue. Les listes d'enregistrements (`loadableGroups`, `spawnableCrates`, `aiZones`…), dont les entrées
n'ont pas de clé stable, ne sont pas complétées : un champ ajouté à ces enregistrements ne serait pas propagé aux
configurations existantes. À cadrer le jour où le catalogue gagne un tel champ : quelle identité d'entrée (nom,
`unit`…).

## ctld-tools — « Configuration seule » oubliée sur une mission à moteur de dev

Constaté le 2026-10-01 : injecter dans `Test_CTLDNEXT_01.miz` sans cocher « Configuration seule » a embarqué le
moteur (1,2 Mo), les sons et deux déclencheurs en plus de la configuration, alors que cette mission charge déjà
le moteur du dépôt par son déclencheur `CTLD_DEV_ROOT`. Idée : détecter ce chargeur dans la mission et avertir
(ou proposer le mode configuration seule par défaut) avant d'écrire. À cadrer.

## ctld-tools — les tests lisent la copie de travail de la mission partagée

Quatre tests (`test_install`, `test_inject_into_miz`) échouent en local quand `missions/Test_CTLDNEXT_01.miz` a
été réexportée par ctld-tools (elle porte alors déjà un moteur et des sons, `replacedPrevious` vaut vrai), alors
qu'ils passent contre la version commitée utilisée par le CI. Idée : les faire partir d'une copie « pristine »
comme le fait déjà la fixture `pristine_miz`, ou d'une fixture minimale indépendante de la mission de dev.

## Fat Cow — Mi-8 piloté en « petite cow » (lot 3, optionnel)

Le Mi-8MTV2 pilotable comme cow : 13 000 kg max, 8 866 kg à vide, 1 929 kg de carburant, soit 2 591 kg de charge utile à 80 % de carburant.
Assez pour un ou deux hélicos (par exemple 1 400 kg de carburant et 20 Vikhr) : fidèle au réel, où le Mi-8 ravitailleur emporte des réservoirs de convoyage d'environ 900 L.
Demande un réservoir plus petit que celui de 800 gal du CH-47 et son entrée dans `fatCowTypes` / `capabilitiesByType`.

## Scènes — le bouton « Pack » est offert avant la fin de la pose de la FARP

**Le point à traiter.** Une scène est inscrite dans l'ensemble des scènes actives dès son premier tick, et
`findNearbyRepackableScenes` la propose donc aussitôt dans **Pack Equipt**. Or une FARP Countryside met environ
trente secondes à se poser : l'héliport et les repères au départ, les camions à +5 s, la tente, la caisse de
munitions à +15 s, les gardes à +20 s, les lumières, la manche à air et le marqueur à +25 s, et seulement à +30 s
l'étape qui remplit (ou restaure) l'entrepôt, suivie de l'enregistrement de la zone de ramassage de troupes. Pendant
cette demi-minute, le pilote peut cliquer sur Pack. La question : faut-il le lui permettre, et sinon comment le lui
dire ?

**Ce qui est déjà réglé** (lot `FIX-SCENE-PACK-WHILE-LAYING-OUT`, PR #304, vérifié en jeu le 2026-11-09). Packer en
cours de pose arrête maintenant la scène : ses étapes restantes ne tournent plus, il ne reste aucun objet orphelin
(six avaient été comptés pour un pack à +3 s ; zéro désormais). Le lot a volontairement laissé l'entrée visible : la
cacher est un choix d'interface, pas un correctif.

**Pourquoi il reste quelque chose à traiter.**

1. *Un stock perdu en silence.* L'instantané de l'entrepôt est pris au moment du pack. Sur une FARP **redéployée**
   depuis des caisses, l'entrepôt n'est restauré qu'à l'étape de +30 s. Un pack à +10 s lit donc un entrepôt encore
   vide : les caisses emportent un instantané vide, et le prochain déploiement remet la FARP à zéro. Le carburant
   et les armes de la FARP d'origine sont perdus, sans autre signe que le message de succès. *Déduit, pas mesuré* :
   il vient de l'ordre des étapes et de la mesure de `FEAT-FAT-COW` (un héliport invisible créé en cours de mission
   démarre avec un entrepôt vide) ; à confirmer en jeu avant d'en faire un lot.
2. *Un message qui ment un peu.* Le pilote lit « FARP packed successfully! » pour une FARP qui n'a jamais fini de se
   poser ; ce qu'il récupère (les caisses) est correct, ce que la FARP contenait ne l'est pas.
3. *Une incohérence avec la Fat Cow.* La FARP de la Fat Cow en cours de pose est déjà protégée (la cow arrête sa
   scène avant de la packer) ; celle d'une scène classique ne l'est que depuis la PR #304, et par un arrêt
   silencieux, pas par un refus expliqué au pilote.
4. *Aucune explication.* L'entrée est là, elle marche, et rien n'indique qu'il vaut mieux attendre.

**Pourquoi ce n'est pas un correctif.** Il y a au moins trois réponses valables, qui changent ce que voit le
pilote, et le choix ne se déduit pas du code :

- *Cacher l'entrée tant que la scène n'est pas terminée.* Le drapeau `_completed` existe depuis la PR #304. Mais le
  menu F10 ne se reconstruit que sur des événements : il faudrait rafraîchir la section Pack à la fin de la scène
  (son `onComplete`), sans quoi l'entrée n'apparaîtrait qu'au rafraîchissement suivant.
- *Garder l'entrée mais refuser avec un message* du type « FARP en cours de pose, patientez N s ». Plus simple
  (pas de rafraîchissement à ajouter), au prix d'une entrée qui ne fait rien pendant trente secondes.
- *Ne rien changer* : le pack arrête la scène, comme aujourd'hui. Reste alors le stock perdu du point 1, qu'il
  faudrait au moins signaler.

**Pourquoi c'est peu urgent.** La fenêtre dure une demi-minute, une fois par déploiement ; un pilote qui packe sa
FARP à peine posée est rare, et depuis la PR #304 plus rien ne traîne dans la mission. Le cas qui fait mal est le
point 1 : une FARP redéployée avec du stock, packée aussitôt. À reprendre si un équipage le rencontre, ou avec un
prochain lot sur les FARP.

**Où regarder.** `CTLDSceneManager:findNearbyRepackableScenes` (la liste), `CTLDCrateManager:refreshPackEquiptSection`
(l'entrée et son rappel), `_completed` et `onComplete` de `CtldScene`, l'étape 11 de la FARP Countryside (la
restauration de l'entrepôt). Seule la FARP Countryside déclare `onRepack` aujourd'hui.

## Parachutage — transports IA : embarquer des groupes, les larguer sur un point, puis les envoyer sur un objectif

Aujourd'hui, seul un pilote parachute des troupes (menu **Parachute Troops**). Un transport IA ne parachute jamais :
le mode `aiDropMode` d'une zone IA ne sert qu'au dépôt après atterrissage.

L'idée, demandée le 2026-11-30 pendant le grill de l'intégration de ParaSimNative :

- faire **embarquer un ou plusieurs groupes** sur un transport IA ;
- lui **assigner un point de parachutage**, où il larguera ces groupes en vol ;
- assigner à chaque groupe un **point de ciblage**, qu'il rejoindra une fois reconstruit au sol.

À cadrer : la forme de l'appel (fonction de script de mission, réglage d'une zone IA, ou les deux), l'ordre de
priorité avec l'ordre de groupe déposé (ADR 0029) et les zones de waypoint, le comportement sans ParaSimNative
(parachutage virtuel de CTLD), et ce que devient un groupe dont le transport est abattu avant le largage.

<!-- Groupes déposés — le mortier et le JTAC ne suivent pas la route de leur groupe : formalisé en lot
     `.backlog/FEAT-IMMOBILE-TYPES-MARCH/` (ADR 0031) — mortier porté par son servant, JTAC immobile sous un remplaçant
     du même nom, groupe reconstruit là où il arrive ou s'arrête. -->

## Groupes déposés — liste des types immobiles configurable

Le lot `FEAT-IMMOBILE-TYPES-MARCH` (ADR 0031) tient la liste des types qui ne suivent pas une route (`2B11 mortar`,
`JTAC`) dans le code. Si un créateur de mission utilise un type de mod qui a le même défaut, la liste pourrait devenir
un réglage du catalogue (incrément de `configVersion` et forme de catalogue, selon `CLAUDE.md`). À faire le jour où le
besoin se présente.

## Besoins non couverts par l'API de mission

Registre des besoins de CTLD que l'API de script de mission de DCS ne permet pas de satisfaire, chacun avec son cas
concret et son contournement éventuel. Il sert à décider, le jour venu, s'il faut un mod d'accès au moteur (un hook qui
charge un module natif et expose des fonctions à la mission, sur le modèle de ParaSimNative), et quoi y mettre. Idée
discutée le 2026-12-01 : **pas de mod tant qu'il n'y a pas deux ou trois besoins sans contournement acceptable.**
S'il voit le jour : un projet à part, un contrat versionné, un adaptateur côté CTLD (comme `CTLDParaSim`), activation
automatique et repli, CTLD restant complet sans lui. Risques à peser : la fragilité aux mises à jour de DCS (fonctions
internes), la licence d'ED et la règle « rien de décompilé dans un dépôt », la confiance demandée aux administrateurs
de serveurs.

- **Lire la compétence (skill) d'une unité vivante.** Cas : la reconstruction d'un groupe en marche (ADR 0031,
  `FEAT-IMMOBILE-TYPES-MARCH`) ne peut pas recopier la compétence ; elle donne `High` à toutes les unités recréées.
  L'API n'offre aucun getter (`Unit`, `Group`, `Controller`) ; `env.mission` ne connaît que les unités de l'éditeur.
  - **Enquête côté moteur (réponse du 2026-12-01, `C:\tmp\note-unit-skill-runtime-answer.md`, hors dépôt) :** le
    moteur garde une compétence par unité et l'expose par une méthode virtuelle `getSkill()`, présente pour les
    véhicules, l'infanterie, les avions et les hélicoptères ; un module natif peut l'appeler en lecture seule (noms
    exportés, emplacement retrouvé au démarrage, auto-contrôle contre `env.mission`). Elle renvoie le **niveau
    résolu** (Excellent, High, Good, Average, Cadet, Player). Une fonction d'accès dédiée est proposée dans le projet
    du mod d'accès au moteur, **pas commencée**. Vérifié en solo ; **serveur dédié non vérifié**.
  - **Correction :** une unité créée **sans** compétence (parachutage virtuel, ParaSimNative) n'a pas un niveau « par
    défaut » : DCS **tire un niveau au hasard par unité**, une fois, à l'apparition. La reconstruction actuelle
    (`High` pour tous) rend donc un groupe parachuté un peu plus fort après sa marche ; un groupe créé par le registre
    d'objets (déjà `High`) ne change pas.
  - **Contournement sans DLL, à faire en priorité :** CTLD retient ce qu'il a donné à chaque apparition, **y compris
    « rien »**, et le réutilise à la reconstruction : `High` reste `High`, « rien » refait un tirage au hasard (même
    distribution, pas le même tirage). Il peut aussi transmettre une compétence à ParaSimNative, dont le contrat
    accepte un `skill` par unité. Ne couvre pas un groupe créé par un autre script ; le niveau exact demande la
    fonction moteur.

## Groupes déposés — reprendre la marche après un arrêt

Avec l'ADR 0031, un groupe qui s'arrête en route (un combat, un JTAC qui lase, un obstacle) est reconstruit sur place,
avec son mortier, et sa marche s'arrête là : il ne repart pas vers son objectif après le combat. Le reprendre
demanderait de retirer à nouveau le mortier puis de le remettre au prochain arrêt, à chaque arrêt. Écarté pour
l'instant (plus fragile, gain discutable) ; à reprendre si des équipages le demandent. Un ordre de tir donné aux
mortiers (CTLD n'en donne aucun aujourd'hui) reste aussi à définir.
