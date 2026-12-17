# Configurer CTLD avec `ctld-tools` { #configuring-ctld-with-ctld-tools }

`ctld-tools` permet de configurer CTLD **sans écrire de Lua**. C'est une petite **application web
locale** : vous la double-cliquez, elle s'ouvre dans votre navigateur, et vous éditez la
configuration complète de CTLD via des formulaires — chaque réglage et chaque entrée du catalogue
(caisses, groupes de troupes, aéronefs, zones). Vos changements sont validés à votre bureau, avec des
erreurs claires, et injectés directement dans votre mission.

Vous ne cherchez jamais un poids de caisse ni n'éditez de Lua à la main, et les erreurs sont
détectées avant DCS.

## Récupérer l'outil { #get-the-tool }

Téléchargez **`ctld-tools.exe`** depuis la page [GitHub Releases](https://github.com/VEAF/CTLD/releases)
— il est attaché à chaque release. **Ni Python, ni Node, ni dossier `src/` de CTLD requis** : tout
(la configuration par défaut, la liste des types d'unités DCS, l'interface web) est embarqué dans le
fichier unique.

!!! warning "Débloquez d'abord le .exe (Windows)"
    Windows peut bloquer les fichiers `.exe` téléchargés depuis internet. Si l'outil ne démarre pas,
    clic droit sur `ctld-tools.exe` → **Propriétés** → onglet **Général** → cochez **Débloquer** en
    bas → **OK**.

### L'outil embarque son propre CTLD { #the-tool-carries-its-own-ctld }

L'exe **embarque le `CTLD.lua` qu'il installe**, construit depuis le commit sur lequel sa release a
été taguée. Il ne télécharge rien et ne se met jamais à jour tout seul : il fonctionne sans réseau,
et le même exe installe toujours le même moteur.

Une nouvelle version de CTLD n'arrive donc dans vos missions que lorsqu'une **release est publiée** —
le travail courant fusionné dans le dépôt ne change rien pour vous. Pour en profiter, retéléchargez
`ctld-tools.exe` depuis la page [Releases](https://github.com/VEAF/CTLD/releases) et réinjectez dans
votre mission ; réinjecter remplace ce que l'outil avait écrit au lieu de le dupliquer.

!!! note "Prenez la release *Latest*"
    La release marquée *Latest* est la dernière version stable. Une entrée marquée *Pre-release* est
    une release candidate de la version suivante : ne la prenez que pour essayer cette version.

On peut aussi vous transmettre un **build de développement** : un `ctld-tools.exe` construit à partir
du travail du jour plutôt que d'une release, reconnaissable au commit inscrit dans sa version
(`2.0.0-rc6-a1b2c3d`). N'en prenez un que si quelqu'un vous demande d'essayer quelque chose de
précis : il n'a ni notes de version, ni documentation propre.

## Ouvrir l'outil { #open-it }

**Double-cliquez `ctld-tools.exe`.** Une petite fenêtre console s'ouvre — c'est le serveur local ;
laissez-la ouverte, la fermer quitte l'outil — et votre **navigateur** s'ouvre sur l'application.
Aucune commande à taper.

L'application **démarre sur la configuration par défaut de CTLD** : il n'y a rien à charger avant de
commencer.

(Depuis un terminal vous pouvez aussi lancer `ctld-tools serve`. Le même fichier est aussi un outil
en ligne de commande — utilisé par le build de CTLD — mais en tant que Mission Maker vous n'en aurez
pas besoin.)

## Se repérer { #finding-your-way-around }

Un bandeau en haut montre les trois étapes : **Charger → Régler → Injecter dans la mission**, l'étape
courante étant mise en évidence. L'en-tête indique en permanence quelle configuration est ouverte,
combien de réglages vous avez modifiés, et si votre travail est enregistré.

!!! tip "Interface en français"
    L'interface suit la langue de votre Windows, et un sélecteur **Langue** dans l'en-tête permet de
    basculer entre français et anglais à tout moment — y compris les textes d'aide des réglages.
    Votre choix est mémorisé.

!!! tip "Aide intégrée"
    Le bouton **Aide** de l'en-tête ouvre un guide de l'éditeur dans votre langue : les trois étapes,
    comment lire un réglage, ce que signifie le voyant de validation, et la règle du snapshot complet.
    Il liste aussi **votre** configuration — chaque famille avec ce qu'elle couvre, et chaque tableau
    de données de mission avec le nombre d'entrées qu'il contient. Il est généré depuis la
    configuration ouverte : il décrit donc toujours ce que vous avez réellement sous les yeux.

La colonne de gauche liste les **familles fonctionnelles** de CTLD — Général, Appareils, Caisses,
Troupes, Zones, Embarquement, FOB / FARP, JTAC, Reconnaissance, Système AA, Beacons, Fumigènes,
Mines, Parachute, Poids soldats. Choisissez une famille et vous obtenez **tout** ce qui concerne
cette partie de CTLD au même endroit : ses réglages *et* ses entrées de catalogue, avec une phrase
sous le titre qui indique ce que couvre la famille. Caisses, par exemple, contient les réglages des
caisses *et* la liste des caisses que vous pouvez faire apparaître.

Dans une famille, les réglages sont séparés en **Réglages courants** et une section **Réglages
avancés** qui reste repliée jusqu'à ce que vous en ayez besoin (elle s'ouvre d'elle-même si elle
contient un réglage que vous avez modifié).

**Vous ne savez pas où se trouve un réglage ?** Utilisez le **champ de recherche** : il parcourt
toutes les familles à la fois, par nom ou par description, et indique à quelle famille appartient
chaque résultat.

## Éditer votre configuration { #editing-your-configuration }

Chaque réglage affiche un **nom en langage clair**, son unité quand CTLD la documente (mètres,
kilogrammes, secondes), une courte description, et l'éditeur adapté à son type — un interrupteur pour
on/off, une liste déroulante pour les choix fixes, un champ nombre ou texte sinon. Un champ **nombre
entier** (un effectif de soldats, un quota, une limite, un code laser) arrondit ou refuse une
décimale saisie ; un champ continu (un poids, une distance, une durée) ne le fait pas. Le **nom
technique du réglage** (celui utilisé dans la documentation CTLD et sur les forums) est affiché à
côté en petit.

Les entrées de catalogue — **caisses**, **groupes de troupes**, **capacités des aéronefs** (choisir un
type d'aéronef dans la liste DCS), **zones**, noms des pilotes de transport, poids des véhicules —
s'éditent sous forme de tableaux, en bas de la famille à laquelle elles appartiennent.

- **Replier.** La flèche sur le titre de chaque tableau, et de chaque section du catalogue de caisses,
  le replie sur cette ligne de titre ; un nouveau clic le déplie. Le navigateur retient ce que vous avez
  replié ; rien n'en est écrit dans votre configuration.
- **Sections de caisses.** À côté du titre de chaque section du catalogue de caisses, **Masquer du menu
  F10** retire cette section du menu Request Equipment des pilotes, et la croix rouge retire toutes les
  caisses de la section après une confirmation (la section reste, vide) — voir
  [Masquer une section](crates-catalogue.md#hiding-a-section).
- **Types d'appareils.** La liste proposée quand vous ajoutez un type d'appareil contient les avions et
  hélicoptères de la version de DCS que l'outil connaît. Les champs qui attendent un type de véhicule ou
  d'objet (caisses, véhicules entiers, stocks des zones IA) proposent tous les types DCS.
- **Un appareil de mod** n'est pas dans la liste. Déclarez son nom de type DCS exact dans la liste des
  **types de mod** (`modTypes`) pour que la validation l'accepte, puis tapez ce même nom dans le champ
  d'ajout d'un type d'appareil et cliquez sur **+ Ajouter un appareil**. Placez aussi un de ces appareils
  dans la mission, pour que DCS charge le mod — voir [Valider votre config](asset-validation.md).

### Sons des balises { #beacon-sounds }

Les deux sons de balise — l'audible et le silencieux réservé aux appareils FC3 — sont le seul
endroit où un réglage est un **fichier** : ils ont donc un sélecteur plutôt qu'une zone de texte.
**Par défaut** utilise le son embarqué dans l'outil, **Personnalisé** ouvre un explorateur de
fichiers pour votre propre `.ogg`.

Le fichier que vous choisissez est lu **immédiatement** et voyage dans la mission. C'est plus
important qu'il n'y paraît : rouvrir ce `.miz` plus tard en ramène le son, donc vous pouvez
reconfigurer et réinstaller la mission **sur une autre machine, des mois après, même si vous avez
supprimé le fichier d'origine**.

Deux détails à connaître :

- **Dans la mission, le fichier est renommé** en `CTLD_beacon_custom.ogg` (ou
  `CTLD_beaconsilent_custom.ogg`). Votre fichier à vous n'est pas touché, et l'outil conserve son
  nom pour vous l'afficher — ce nom réservé est ce qui lui permet de distinguer votre son de celui
  d'origine, même si le vôtre s'appelle lui aussi `beacon.ogg`.
- **Un `.yaml` enregistré ne peut pas porter le son**, seulement son nom. Si vous rouvrez une telle
  configuration, l'outil signalera le fichier manquant et refusera d'installer tant que vous ne
  l'aurez pas resélectionné — mieux vaut ça qu'une mission dont les balises sont muettes sans que
  rien ne l'explique. Si la mission visée contient déjà le fichier, il n'y a rien à faire.

!!! tip "Ajouter le son vous-même"
    Saisir un nom de fichier fonctionne toujours, pour un son que vous avez ajouté via l'éditeur de
    mission : CTLD joue le `l10n/DEFAULT/<nom>` que vous lui indiquez. Le sélecteur est la voie
    recommandée ; le champ texte reste là pour une mission câblée à la main.

### Annuler une modification { #undoing-a-change }

Tout réglage que vous modifiez est marqué **modifié**, et la famille reçoit un compteur dans la
colonne de gauche : vous voyez donc toujours ce que vous avez touché. Une **flèche de
réinitialisation** apparaît à côté d'un réglage modifié et remet la valeur par défaut de CTLD.

Vous préférez repartir de zéro ? **Partir des défauts CTLD**. Pour reprendre une configuration
précédente, utilisez **Ouvrir un fichier de config…** (dialogue de fichier natif). Les deux vous
avertissent d'abord si vous avez des modifications non enregistrées.

### Validation { #validation }

La **validation en direct** s'exécute pendant que vous éditez. Un voyant dans l'en-tête indique
**VALIDE** ou **À VÉRIFIER**, et un panneau au-dessus des réglages liste chaque problème en langage
clair — types d'unités DCS inconnus, poids de caisse en double, un champ nombre entier contenant une
décimale (issue d'un YAML modifié à la main, ou d'une configuration enregistrée avant l'existence de
ce contrôle), etc. Cliquez sur un problème et l'application saute directement au réglage concerné.

## Enregistrer et utiliser { #saving-and-using-it }

- **Enregistrer sous…** écrit votre configuration dans un fichier (dialogue d'enregistrement natif)
  pour la rouvrir plus tard.
- **Injecter dans la mission…** choisit une mission et y insère votre configuration comme trigger
  MISSION START, prête à jouer. Le bouton reste **désactivé tant qu'une erreur de validation
  subsiste**.

L'injection est **idempotente** — ré-injecter met à jour le même trigger au lieu de le dupliquer — et
place le trigger **en premier**, pour qu'il s'exécute avant CTLD.

**Configuration seule.** Par défaut, l'installation écrit le moteur CTLD, les sons des balises et votre
configuration. Cochez **Configuration seule** à côté du bouton pour une mission qui charge déjà CTLD à sa façon (un
script à vous, un chargeur serveur) : seule votre configuration est écrite, et un trigger moteur laissé par une
installation complète précédente est retiré.

Après le choix de la mission, et avant toute écriture, l'outil regarde comment la mission charge CTLD : un trigger
qui exécute un script mentionnant `CTLD.lua`, ou qui inclut un fichier nommé `CTLD.lua` (les triggers de l'outil ne
comptent pas). Quand la case et la mission ne concordent pas, il demande :

- **La case est décochée et la mission charge déjà CTLD** : une installation complète chargerait le moteur deux
  fois. La fenêtre cite les triggers trouvés et propose **Configuration seule** (le choix par défaut), **Installer
  quand même** (par exemple pour remplacer un ancien moteur ajouté à la main) ou **Annuler**.
- **La case est cochée et la mission ne charge aucun moteur CTLD** : CTLD ne démarrerait pas. La fenêtre propose
  **Installation complète** (le choix par défaut), **Configuration seule quand même** (quand le moteur se charge
  d'une façon que l'outil ne voit pas) ou **Annuler**.

Rien n'est écrit avant votre réponse, et la case indique ensuite le mode écrit. Un moteur renommé à la main (autre
que `CTLD.lua`) n'est pas reconnu.

!!! warning "Sauvegardez votre mission et testez-la dans DCS"
    L'injection modifie la mission directement. Gardez une sauvegarde, et ouvrez le résultat dans DCS
    une fois pour confirmer qu'elle charge et que CTLD prend votre config. L'outil valide la
    structure, mais seul DCS confirme que la mission tourne.

## Le modèle de snapshot complet { #the-complete-snapshot-model }

Votre configuration est un **snapshot complet**, pas une liste de changements : elle **remplace
entièrement** les valeurs par défaut de CTLD. Ce que vous retirez d'une liste est absent à l'exécution — pas
remis silencieusement au défaut. (Un *réglage* est différent : il ne peut pas être retiré, CTLD retombe donc sur
son défaut et le signale au démarrage de la mission.) C'est pourquoi vous partez toujours **des défauts** (ou d'une config
existante) : pour ne rien perdre par accident.

### Quand CTLD est mis à jour { #when-ctld-is-updated }

CTLD estampille une **version de catalogue** sur sa configuration (`2.3.0` aujourd'hui). Elle ne change que
lorsque CTLD gagne un réglage ou un champ, pas à chaque release. L'en-tête de l'outil affiche deux versions :
**Version de la config**, celle pour laquelle votre configuration ouverte a été écrite, et **Catalogue de
l'outil**, celle que porte cette copie de l'outil, mise en évidence quand elles diffèrent.

Quand vous ouvrez une configuration ou une mission, **l'outil la met à jour et vous dit ce qu'il a ajouté** :

- chaque **réglage** qui manque à la configuration est ajouté avec sa valeur par défaut ;
- pour une configuration écrite pour une version *plus ancienne*, les **champs** que le catalogue a donnés aux
  entrées que vous avez déjà sont ajoutés aussi : secteur et distance d'apparition des crates de chaque type
  d'aéronef, taille d'un modèle de crate. Un type d'aéronef ou une crate que vous avez ajoutés vous-même
  sont laissés tels quels, et une liste ou une entrée que vous avez retirées n'est pas recréée.

**Rien de ce que vous avez saisi n'est jamais modifié.** Si un défaut a changé depuis que vous avez écrit votre
configuration, l'outil le liste à titre d'information et garde votre valeur.

Un récapitulatif liste tout ce qui a été ajouté, les champs groupés par type d'aéronef ou par modèle de crate,
avec un bouton **Annuler** sur chaque ligne ; vous pouvez continuer à travailler pendant qu'il est affiché. La
configuration compte comme non enregistrée tant que vous ne l'enregistrez pas, et l'enregistrement écrit la
version de catalogue courante : un champ que vous retirez ensuite reste retiré à la prochaine ouverture.

!!! note "Configurations écrites à la main"
    Une configuration qui ne passe jamais par l'outil fonctionne quand même. Pour un réglage manquant, CTLD
    utilise son défaut et affiche au démarrage de la mission un message qui donne la version de la configuration et
    celle du catalogue. `ctld-tools validate` affiche les deux versions quand elles diffèrent.

## Charger à la main (alternative à l'injection) { #loading-it-by-hand-alternative-to-inject }

Si vous préférez ajouter le trigger vous-même, chargez la configuration exactement comme le modèle
écrit à la main :

1. **MISSION START → DO SCRIPT FILE** → votre `CTLD_userConfig.lua`
2. **MISSION START → DO SCRIPT FILE** → `CTLD.lua`

Le trigger de configuration doit venir **avant** le trigger CTLD. Voir
[Configuration](configuration.fr.md) pour la voie Lua manuelle — pleinement supportée pour les
utilisateurs avancés ; `ctld-tools` est la voie recommandée pour la plupart des missions.
