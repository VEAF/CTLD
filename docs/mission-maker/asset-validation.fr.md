# Valider votre config pendant le développement { #validating-your-config-during-development }

CTLD ne vérifie **pas** les noms de types DCS au démarrage de la mission — il ne spawn aucun objet
sonde caché (ça gaspillait des ressources et émettait des events de naissance/mort parasites que
votre logique de mission pouvait voir). Une faute de frappe ou un mod manquant se révèle au
**développement**, dans `ctld-tools`, avant même de lancer la mission.

## Ce que vérifie ctld-tools { #what-ctld-tools-checks }

Le panneau de validation de [ctld-tools](ctld-tools.md) compare chaque type DCS cité par votre
configuration aux types DCS d'origine et aux types de mods que vous avez déclarés :

| Où | Quand le type est inconnu |
| --- | --- |
| le `unit` d'une caisse (`spawnableCrates`) | **erreur** — bloque l'installation |
| `logisticUnitTypes`, `troopZoneShipTypes` | **erreur** |
| les types d'unités personnalisés d'un modèle de troupes (`loadableGroups[].componentTypes`) | **erreur** |
| les `vehicleTypes` d'une zone IA | **erreur** |
| les `loadableVehiclesRED` / `loadableVehiclesBLUE` d'un appareil | **erreur** |
| une clé du `vehicleStock` d'une zone IA | **avertissement** — ce peut être le nom d'une scène, que l'outil ne peut pas connaître |

C'est une simple lecture : **aucun objet n'est spawné, aucun event n'est émis**. Corrigez toute faute
signalée avant d'installer. Les systèmes AA et les objets des scènes propres à CTLD sont fixés dans
CTLD lui-même, pas dans votre configuration.

### Déclarer les types mod { #declaring-mod-types }

Si votre config utilise légitimement le type DCS d'un mod, listez le(s) nom(s) exact(s) dans le
setting `modTypes` (dans `ctld-tools`, une liste éditable de noms de type DCS), pour que la validation
ne les signale pas :

```yaml
advanced:
  modTypes:
  - Your_Mod_Type
  - Another_Mod_Type
```

Tous les *autres* types restent vérifiés, donc une vraie faute de frappe est toujours détectée. (Les
scènes déclarent leurs propres types mod dans `modTypes` sur le modèle de scène — voir
[Scènes & FOB](scenes-fob.md).)

!!! note "Votre responsabilité"
    La validation confirme qu'un *nom* de type est connu ; elle ne peut pas confirmer que chaque client
    a bien le mod installé. S'assurer que les mods requis sont présents sur tous les clients reste de
    votre ressort — testez la mission dans DCS.

!!! info "Le compagnon asset-check a disparu"
    Les versions précédentes livraient `CTLD_asset_check.lua`, un script chargé dans la mission pour
    faire le même contrôle dans DCS. ctld-tools le couvre désormais avant le lancement de DCS, et le
    compagnon a été retiré. Si votre mission le charge encore, retirez ce déclencheur.
