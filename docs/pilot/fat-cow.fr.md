# Fat Cow

Une Fat Cow est un CH-47 qui se pose sur le terrain et devient un point de ravitaillement et de réarmement avancé pour les autres hélicoptères.
L'US Army la décrit comme une FARP déployée en un instant : le Chinook emporte son carburant dans des réservoirs en soute et le distribue au sol.

DCS ne sait pas faire passer du carburant d'un appareil à l'autre, alors CTLD installe une petite FARP à côté de la cow : un héliport invisible, un dépôt de carburant derrière la rampe, quelques caisses et trois soldats.
Le stock de la FARP est exactement ce que la cow transporte.
Une fois épuisé, il n'y en a plus.

Il y a deux façons d'avoir une cow : la piloter soi-même, ou en demander une IA à CTLD.
Tout se trouve dans **F10 → CTLD → Fat Cow**.

## Piloter une cow (CH-47F)

1. Posez-vous dans une zone logistique.
2. Chargez ce que vous voulez emporter :
    - **Charger**, puis un lot : ses caisses sont posées à côté de vous, à charger comme n'importe quelle caisse CTLD.
      Chaque lot emporte deux réservoirs de 800 gal (4 800 kg de carburant jet) et des armes :

      | Menu | Lots |
      |---|---|
      | **Charger** (Apache) | 40 Hellfire (25 laser, 15 radar) et 2 400 obus de 30 mm ; 60 Hellfire (38 laser, 22 radar) et 1 200 obus ; 40 Hellfire laser et 2 400 obus ; 60 Hellfire laser et 1 200 obus |
      | **Charger → Russes** | Ka-50 : 40 Vikhr et 920 obus de 2A42 (moitié explosifs, moitié perforants), ou 60 Vikhr et 460 obus ; Mi-24P : 32 Ataka ou 32 Shturm, avec 500 obus de GSh-30 |
      | **Charger → Mixtes** | 20 Hellfire (12 laser, 8 radar), 20 Vikhr, 1 200 obus de 30 mm et 460 de 2A42 ; 20 Hellfire laser, 16 Ataka, 1 200 obus de 30 mm et 500 de GSh-30 |

      Cela fait de 6 400 à 8 200 kg en 5 à 8 caisses, ce qu'emporte un CH-47F avec 80 % de son carburant interne : inutile de faire le plein.
    - ou une caisse à la fois, **Demander une caisse** : un réservoir (2 400 kg), 20 Hellfire laser ou 20 radar, 1 200 obus de 30 mm, 20 Vikhr, 16 Ataka, 16 Shturm, 460 obus de 2A42 explosifs ou perforants, 500 obus de GSh-30, puis chargez-la comme n'importe quelle caisse CTLD.

    La dernière caisse de chaque sorte peut n'être que partiellement remplie : elle ne contient et ne pèse que ce que le lot y met.
    **Décharger les caisses Fat Cow** vide la soute, pour composer un autre lot.
3. Volez jusqu'aux hélicoptères d'attaque qui ont besoin de vous, et posez-vous.
4. **Déployer la FARP Fat Cow.**
   La FARP ouvre quelques secondes plus tard et on vous annonce ce qu'elle contient.
   Les caisses quittent votre soute : leur contenu est désormais le stock de la FARP, et votre hélicoptère s'allège.
   Une caisse chargée par la fenêtre cargo de DCS portes fermées reste à DCS et n'est pas prise : ouvrez les portes et utilisez d'abord **Commandes de caisses → Ajouter le parachute** pour la confier à CTLD. Si d'autres caisses sont déjà confiées à CTLD, la FARP ouvre avec elles et le nombre de caisses restées en soute vous est annoncé.
5. Les autres hélicoptères se posent à côté de vous et se ravitaillent par le menu de leur équipe au sol, comme sur n'importe quelle FARP.
6. Décollez quand vous voulez : la FARP reste ouverte, et on vous annonce son nom sur la carte F10 et ce qu'elle contient encore.
   Partez faire autre chose (une CSAR, un autre transport), ou allez ouvrir une autre FARP ailleurs : chaque FARP vit sa vie.
7. Pour la déplacer, posez-vous à moins de 150 m et **Replier la FARP Fat Cow**.
   Ce qui reste est posé à côté de vous en caisses Fat Cow (des pleines, et une dernière partiellement remplie de chaque sorte) ; une FARP vide n'en donne aucune.
   Chargez-les, partez ailleurs et redéployez-les, ou laissez-les là pour un autre.

**Stock de la Fat Cow** vous dit ce que contiennent les caisses Fat Cow de votre soute.
Une FARP ouverte reste jusqu'à ce qu'un CH-47 la replie, quoi qu'il arrive à celui qui l'a installée : abattu, son pilote parti, un autre pilote dans le slot.
N'importe quel CH-47 piloté de votre coalition peut la replier, pas seulement le vôtre.

!!! tip "L'équipe au sol ne répond pas"
    Vérifiez d'abord votre cockpit : l'équipe au sol ne vous entend que si la radio est réglée pour elle.
    UH-1H : mettez l'**intercom** sur ON.
    Ka-50 : mettez le sélecteur radio sur **GRND CREW**.
    Cela vaut sur n'importe quel FARP, pas seulement celui d'une Fat Cow.
    Un soldat ennemi près du FARP d'une Fat Cow, un pilote éjecté par exemple, ne l'empêche pas de servir : le FARP garde son camp.

!!! note "Quand le stock s'épuise"
    Un hélicoptère qui demande plus que ce qui reste reçoit ce qui reste, et son équipe au sol répond « Unable to comply ».
    Une demande sur une FARP vide reçoit « We don't have this in stock ».

## Demander une cow IA

Tout pilote d'hélicoptère dont l'appareil n'est pas une cow peut **Demander une Fat Cow**, au sol comme en vol, et choisir son lot.
Un avion n'a pas de menu Fat Cow : la cow ravitaille et réarme des hélicoptères.
Un CH-47 décolle de la zone logistique amie la plus proche de vous, et on vous annonce d'où il vient, à quelle distance il est et quand il devrait vous rejoindre.

La cow fait ensuite ce que votre patrouille lui dit, et rien d'elle-même :

| Commande | Ce que fait la cow |
|---|---|
| **Atterris ici** | se pose dans la clairière la plus proche d'un point situé à environ 120 m à votre gauche (dans un rayon de 300 m, aussi loin des arbres et des bâtiments que possible, jamais à moins de 60 m de vous) et ouvre sa FARP une minute après avoir touché le sol |
| **Redécolle** | replie sa FARP, décolle et tourne sur place |
| **Reste ici en orbite** | replie sa FARP si besoin et tourne au-dessus de votre position |
| **Rejoins-nous** | replie sa FARP si besoin et suit votre patrouille |
| **Rentre à la base** | replie sa FARP et rentre à la base, où elle disparaît |
| **Libérer la Fat Cow** | quitte votre patrouille et reste où elle est, pour qu'une autre patrouille la reprenne : au sol sa FARP reste ouverte, en vol elle tourne sur place ; tant qu'aucune patrouille (la vôtre comprise) ne l'a reprise, vous n'en obtenez pas d'autre |

Vous pouvez donc redécoller pour vous déplacer en stationnaire jusqu'à sa FARP, ou vous repositionner, sans que la cow parte.

Une cow qui n'a plus rien n'ouvre pas de FARP : vous le lisez quand le délai s'écoule, avec le conseil de la renvoyer avec **Rentre à la base**.

Une cow en l'air qui a moins d'un quart de son carburant rentre toute seule à la base, quel que soit l'ordre reçu (en attente, en suivi ou libérée), et votre patrouille lit « La Fat Cow n'a presque plus de carburant et rentre à la base. »

**Statut Fat Cow** dit où est la cow de votre patrouille (phase, distance et relèvement), quand elle devrait vous rejoindre, et ce qu'elle contient encore, y compris avant qu'elle se soit posée.

**Demander une Fat Cow** ouvre la liste des lots, les mêmes que ceux d'une cow pilotée (Apache en tête, **Russes** et **Mixtes** un niveau plus bas) : choisissez ce dont votre patrouille a besoin.
C'est toujours un CH-47, quel que soit votre appareil.
Une cow par patrouille.

### Reprendre une cow libre

Si la patrouille qu'une cow sert est abattue, ou si son dernier joueur quitte son slot, la cow replie sa FARP et rentre à la base.
Chaque patrouille d'hélicoptères de sa coalition qui n'a pas de cow est prévenue : où elle est par rapport à vous, où elle rentre et ce qu'elle transporte.

Tant qu'une cow rentre, pour cette raison ou après un **Rentre à la base**, vide ou non, ou a été libérée par sa patrouille (**Libérer la Fat Cow**, qui prévient aussi ces patrouilles), elles la trouvent dans **Fat Cow → Reprendre une Fat Cow** : une entrée par cow, dans l'ordre des numéros des cows, nommée **Fat Cow #N** avec ce qu'elle fait (*en attente*, *rentre à sa base*, ou *rentre à* sa base).
L'entrée n'affiche jamais de distance, elle ne change donc jamais sous votre doigt : la distance et le relèvement sont dans le message reçu quand cette cow a perdu sa patrouille ou a été libérée, qui nomme le même **#N**, et la confirmation de la reprise donne sa distance et le temps qu'il lui faut pour vous rejoindre.
La cow choisie rejoint votre patrouille et obéit à ses commandes comme si vous l'aviez demandée.
Une cow libérée au sol replie sa FARP avant de vous rejoindre.
Une entrée disparaît dès que sa cow est reprise, posée à sa base ou abattue.

!!! tip "Posez-vous à découvert"
    La cow cherche une clairière près du point situé 120 m à votre gauche, mais seulement dans un rayon de 300 m : en forêt, choisissez quand même un terrain dégagé pour **Atterris ici**.

## Ce que contient encore une FARP

**Statut FARP**, dans le même menu, dit ce que contient encore la FARP Fat Cow où vous êtes (la plus proche à moins de 2 km), à qui qu'elle appartienne.
