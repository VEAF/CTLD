--[[
    CTLD — French dictionary
    Translation version: 1.8

    Translator: FullGas1
    To update: run tools/build/generate_i18n_dicts.ps1 after any ctld.tr() change.
]]
if not ctld then ctld = {} end
if not ctld.i18n then ctld.i18n = {} end

ctld.i18n["fr"] = {}
ctld.i18n["fr"].translation_version = "1.55"

--- groups names
ctld.i18n["fr"]["%1 has landed: assemble it from the Unpack menu."] = "%1 est au sol : assemblez-le depuis le menu Unpack."
ctld.i18n["fr"]["Standard Group"] = "Groupe standard"
ctld.i18n["fr"]["Anti Air"] = "Défense aérienne"
ctld.i18n["fr"]["Anti Tank"] = "Anti-char"
ctld.i18n["fr"]["Mortar Squad"] = "Groupe mortier"
ctld.i18n["fr"]["JTAC Group"] = "Groupe JTAC"
ctld.i18n["fr"]["Single JTAC"] = "JTAC seul"
ctld.i18n["fr"]["2x - Standard Groups"] = "2x - Groupes standards"
ctld.i18n["fr"]["2x - Anti Air"] = "2x - Défenses aériennes"
ctld.i18n["fr"]["2x - Anti Tank"] = "2x - Anti-char"
ctld.i18n["fr"]["2x - Standard Groups + 2x Mortar"] = "2x - Groupes standards + 2x Groupes mortiers"
ctld.i18n["fr"]["3x - Standard Groups"] = "3x - Groupes standards"
ctld.i18n["fr"]["3x - Anti Air"] = "3x - Défenses aériennes"
ctld.i18n["fr"]["3x - Anti Tank"] = "3x - Anti-char"
ctld.i18n["fr"]["3x - Mortar Squad"] = "3x - Groupes mortiers"
ctld.i18n["fr"]["5x - Mortar Squad"] = "5x - Groupes mortiers"
-- STALE: ctld.i18n["fr"]["Mortar Squad Red"] = "Groupe mortier rouge"

--- crates names (untranslated = keep EN via fallback)
ctld.i18n["fr"]["Humvee - MG"] = "Humvee - MG"
ctld.i18n["fr"]["Humvee - TOW"] = "Humvee - TOW"
ctld.i18n["fr"]["Light Tank - MRAP"] = "Char léger - MRAP"
ctld.i18n["fr"]["Med Tank - LAV-25"] = "Char moyen - LAV-25"
ctld.i18n["fr"]["Heavy Tank - Abrams"] = "Char lourd - Abrams"
ctld.i18n["fr"]["BTR-D"] = "BTR-D"
ctld.i18n["fr"]["BRDM-2"] = "BRDM-2"
ctld.i18n["fr"]["Hummer - JTAC"] = "Hummer - JTAC"
ctld.i18n["fr"]["M-818 Ammo Truck"] = "M-818 Camion de munitions"
ctld.i18n["fr"]["M-978 Tanker"] = "M-978 Citerne"
ctld.i18n["fr"]["SKP-11 - JTAC"] = "SKP-11 - JTAC"
ctld.i18n["fr"]["These troops cannot be disembarked."] = "Ces troupes ne peuvent pas être débarquées."
ctld.i18n["fr"]["Ural-375 Ammo Truck"] = "Ural-375 Camion de munitions"
ctld.i18n["fr"]["KAMAZ Ammo Truck"] = "KAMAZ Camion de munitions"
-- STALE: ctld.i18n["fr"]["KAMAZ Ammo Truck - All crates"] = "KAMAZ Camion de munitions - Toutes les caisses"
ctld.i18n["fr"]["EWR Radar"] = "Radar de détection TEL"
-- FOB Crate, FARP Alpha Crate, Countryside FARP Crate: declared in their respective scene files.
ctld.i18n["fr"]["You must be on the ground to deploy a FOB."] = "Vous devez être au sol pour déployer un FOB."
ctld.i18n["fr"]["FOB needs %1 crate(s) within %2 m - only %3 found."] = "FOB : %1 caisse(s) requise(s) dans %2 m - seulement %3 trouvee(s)."
ctld.i18n["fr"]["You can't deploy a FOB inside a logistic zone. Move out of it, at least %1 m away."] = "Impossible de déployer un FOB dans une zone logistique. Sortez-en et éloignez-vous d'au moins %1 m."
ctld.i18n["fr"]["FOB deployment blocked: move at least %1 m away from any logistic zone or FOB under construction."] = "Déploiement du FOB bloqué : éloignez-vous d'au moins %1 m de toute zone logistique et de tout FOB en construction."
ctld.i18n["fr"]["%1 started building a FOB (%2 crate(s)). Construction in progress."] = "%1 commence la construction d'un FOB (%2 caisse(s)). Construction en cours."
-- FOB established...: declared in CTLD_fobScene.lua.
ctld.i18n["fr"]["MQ-9 Repear - JTAC"] = "MQ-9 Reaper - JTAC"
ctld.i18n["fr"]["RQ-1A Predator - JTAC"] = "RQ-1A Predator - JTAC"
ctld.i18n["fr"]["MLRS"] = "MLRS"
ctld.i18n["fr"]["SpGH DANA"] = "SpGH DANA"
ctld.i18n["fr"]["T155 Firtina"] = "T155 Firtina"
ctld.i18n["fr"]["Howitzer"] = "Obusier"
ctld.i18n["fr"]["SPH 2S19 Msta"] = "SPH 2S19 Msta"
ctld.i18n["fr"]["M1097 Avenger"] = "M1097 Avenger"
ctld.i18n["fr"]["M48 Chaparral"] = "M48 Chaparral"
ctld.i18n["fr"]["Roland ADS"] = "Roland ADS"
ctld.i18n["fr"]["Gepard AAA"] = "Gepard AAA"
ctld.i18n["fr"]["LPWS C-RAM"] = "LPWS C-RAM"
ctld.i18n["fr"]["9K33 Osa"] = "9K33 Osa"
ctld.i18n["fr"]["9P31 Strela-1"] = "9P31 Strela-1"
ctld.i18n["fr"]["9K35M Strela-10"] = "9K35M Strela-10"
ctld.i18n["fr"]["9K331 Tor"] = "9K331 Tor"
ctld.i18n["fr"]["2K22 Tunguska"] = "2K22 Tunguska"
-- STALE: ctld.i18n["fr"]["Patriot ICC"] = "Patriot - ICC"
-- STALE: ctld.i18n["fr"]["Patriot EPP"] = "Patriot - EPP"
-- STALE: ctld.i18n["fr"]["Humvee - TOW - All crates"] = "Humvee - TOW - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Light Tank - MRAP - All crates"] = "Light Tank - MRAP - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Med Tank - LAV-25 - All crates"] = "Med Tank - LAV-25 - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Heavy Tank - Abrams - All crates"] = "Heavy Tank - Abrams - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Hummer - JTAC - All crates"] = "Hummer - JTAC - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["M-818 Ammo Truck - All crates"] = "M-818 Ammo Truck - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["M-978 Tanker - All crates"] = "M-978 Tanker - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Ural-375 Ammo Truck - All crates"] = "Ural-375 Ammo Truck - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["EWR Radar - All crates"] = "EWR Radar - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["MLRS - All crates"] = "MLRS - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["SpGH DANA - All crates"] = "SpGH DANA - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["T155 Firtina - All crates"] = "T155 Firtina - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Howitzer - All crates"] = "Howitzer - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["SPH 2S19 Msta - All crates"] = "SPH 2S19 Msta - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["M1097 Avenger - All crates"] = "M1097 Avenger - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["M48 Chaparral - All crates"] = "M48 Chaparral - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Roland ADS - All crates"] = "Roland ADS - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["Gepard AAA - All crates"] = "Gepard AAA - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["LPWS C-RAM - All crates"] = "LPWS C-RAM - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["9K33 Osa - All crates"] = "9K33 Osa - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["9P31 Strela-1 - All crates"] = "9P31 Strela-1 - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["9K35M Strela-10 - All crates"] = "9K35M Strela-10 - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["9K331 Tor - All crates"] = "9K331 Tor - Toutes les caisses"
-- STALE: ctld.i18n["fr"]["2K22 Tunguska - All crates"] = "2K22 Tunguska - Toutes les caisses"

--- mission design error messages
-- STALE: ctld.i18n["fr"]["CTLD.lua ERROR: Can't find trigger called %1"] = "CTLD.lua ERREUR : Impossible de trouver le déclencheur appelé %1"
-- STALE: ctld.i18n["fr"]["CTLD.lua ERROR: Can't find zone called %1"] = "CTLD.lua ERREUR : Impossible de trouver la zone appelée %1"
-- STALE: ctld.i18n["fr"]["CTLD.lua ERROR: Can't find zone or ship called %1"] = "CTLD.lua ERREUR : Impossible de trouver la zone ou le navire appelé %1"
-- STALE: ctld.i18n["fr"]["CTLD.lua ERROR: Can't find crate with weight %1"] = "CTLD.lua ERREUR : Impossible de trouver une caisse avec un poids de %1"

--- runtime messages
-- STALE: ctld.i18n["fr"]["No more JTAC Crates Left!"] = "Plus de caisses JTAC disponibles !"
-- STALE: ctld.i18n["fr"]["Sorry you must wait %1 seconds before you can get another crate"] = "Désolé, vous devez attendre %1 secondes avant de pouvoir obtenir une autre caisse"
-- STALE: ctld.i18n["fr"]["%1 fast-ropped troops from %2 into combat"] = "%1 a largué rapidement des troupes de %2 au combat"
-- STALE: ctld.i18n["fr"]["%1 dropped troops from %2 into combat"] = "%1 a largué des troupes de %2 au combat"
-- STALE: ctld.i18n["fr"]["%1 fast-ropped troops from %2 into %3"] = "%1 a largué rapidement des troupes de %2 à %3"
-- STALE: ctld.i18n["fr"]["%1 dropped troops from %2 into %3"] = "%1 a largué des troupes de %2 à %3"
-- STALE: ctld.i18n["fr"]["Too high or too fast to drop troops into combat! Hover below %1 feet or land."] = "Trop haut ou trop rapide pour larguer des troupes au combat ! Survolez en dessous de %1 pieds ou atterrissez."
-- STALE: ctld.i18n["fr"]["%1 dropped vehicles from %2 into combat"] = "%1 a largué des véhicules de %2 au combat"
-- STALE: ctld.i18n["fr"]["%1 loaded troops into %2"] = "%1 a chargé des troupes dans %2"
-- STALE: ctld.i18n["fr"]["%1 loaded %2 vehicles into %3"] = "%1 a chargé %2 véhicules dans %3"
-- STALE: ctld.i18n["fr"]["%1 delivered a FOB Crate"] = "%1 a livré une caisse FOB"
-- STALE: ctld.i18n["fr"]["Delivered FOB Crate 60m at 6'oclock to you"] = "Caisse FOB livrée à 60 m à 6 heures de vous"
-- STALE: ctld.i18n["fr"]["FOB Crate dropped back to base"] = "Caisse FOB ramenée à la base"
-- STALE: ctld.i18n["fr"]["FOB Crate Loaded"] = "Caisse FOB chargée"
-- STALE: ctld.i18n["fr"]["%1 loaded a FOB Crate ready for delivery!"] = "%1 a chargé une caisse FOB prête à être livrée !"
-- STALE: ctld.i18n["fr"]["There are no friendly logistic units nearby to load a FOB crate from!"] = "Il n'y a pas d'unités logistiques alliée à proximité pour charger une caisse FOB !"
-- STALE: ctld.i18n["fr"]["This area has no more reinforcements available!"] = "Cette zone n'a plus de renforts disponibles !"
-- STALE: ctld.i18n["fr"]["You are not in a pickup zone and no one is nearby to extract"] = "Vous n'êtes pas dans une zone d'embarquement et personne n'est à proximité pour être extrait."
-- STALE: ctld.i18n["fr"]["You are not in a pickup zone"] = "Vous n'êtes pas dans une zone d'embarquement"
-- STALE: ctld.i18n["fr"]["No one to unload"] = "Personne à débarquer"
-- STALE: ctld.i18n["fr"]["Dropped troops back to base"] = "Troupes larguées à la base"
-- STALE: ctld.i18n["fr"]["Dropped vehicles back to base"] = "Véhicules largués à la base"
-- STALE: ctld.i18n["fr"]["You already have troops onboard."] = "Vous avez déjà des troupes à bord."
-- STALE: ctld.i18n["fr"]["Count Infantries limit in the mission reached, you can't load more troops"] = "Nombre maximum de troupes sur mission atteint, vous ne pouvez pas charger plus de troupes"
-- STALE: ctld.i18n["fr"]["You already have vehicles onboard."] = "Vous avez déjà des véhicules à bord."
-- STALE: ctld.i18n["fr"]["Sorry - The group of %1 is too large to fit. \n\nLimit is %2 for %3"] = "Désolé - Le groupe de %1 est trop important. \n\nLa limite est de %2 pour %3"
-- STALE: ctld.i18n["fr"]["%1 extracted troops in %2 from combat"] = "%1 troupes extraites du combat en %2"
-- STALE: ctld.i18n["fr"]["%1 extracted vehicles in %2 from combat"] = "%1 véhicules extraits du combat en %2"
-- STALE: ctld.i18n["fr"]["No extractable vehicles nearby!"] = "Aucun véhicule extractible à proximité !"
-- STALE: ctld.i18n["fr"]["%1 troops onboard (%2 kg)\n"] = "%1 troupes à bord (%2 kg)\n"
-- STALE: ctld.i18n["fr"]["%1 vehicles onboard (%2)\n"] = "%1 véhicules à bord (%2)\n"
-- STALE: ctld.i18n["fr"]["1 FOB Crate oboard (%1 kg)\n"] = "1 caisse FOB à bord (%1 kg)\n"
-- STALE: ctld.i18n["fr"]["%1 crate onboard (%2 kg)\n"] = "%1 caisse à bord (%2 kg)\n"
-- STALE: ctld.i18n["fr"]["Total weight of cargo : %1 kg\n"] = "Poids total de la cargaison : %1 kg\n"
-- STALE: ctld.i18n["fr"]["No cargo."] = "Aucune cargaison."
-- STALE: ctld.i18n["fr"]["Hovering above %1 crate. \n\nHold hover for %2 seconds! \n\nIf the countdown stops you're too far away!"] = "Stationaire au-dessus de la caisse %1. \n\nMaintenez le stationaire pendant %2 secondes ! \n\nSi le compte à rebours s'arrête, vous êtes trop loin !"
-- STALE: ctld.i18n["fr"]["Too low to hook %1 crate.\n\nHold hover for %2 seconds"] = "Trop bas pour accrocher la caisse %1.\n\nMaintenez le stationaire pendant %2 secondes"
-- STALE: ctld.i18n["fr"]["Too high to hook %1 crate.\n\nHold hover for %2 seconds"] = "Trop haut pour accrocher la caisse %1.\n\nMaintenez le stationaire pendant %2 secondes"
-- STALE: ctld.i18n["fr"]["No Crates within 50m to load!"] = "Aucune caisse à moins de 50 m pour charger !"
-- STALE: ctld.i18n["fr"]["%1\n%2 crate - kg %3 - %4 m - %5 o'clock"] = "%1\n%2 caisse - kg %3 - %4 m - %5 heures"
-- STALE: ctld.i18n["fr"]["FOB Crate - %1 m - %2 o'clock\n"] = "Caisse FOB - %1 m - %2 heures\n"
-- STALE: ctld.i18n["fr"]["No Nearby Crates"] = "Aucune caisse à proximité"
-- STALE: ctld.i18n["fr"]["Nearby Crates:\n%1"] = "Caisses à proximité :\n%1"
-- STALE: ctld.i18n["fr"]["Nearby FOB Crates (Not Slingloadable):\n%1"] = "Caisses FOB à proximité (non chargeables par élingue) :\n%1"
-- STALE: ctld.i18n["fr"]["%1\nFOB @ %2"] = "%1\nFOB @ %2"
-- STALE: ctld.i18n["fr"]["Sorry, there are no active FOBs!"] = "Désolé, il n'y a pas de FOB actif !"
-- STALE: ctld.i18n["fr"]["Sorry you must move this crate before you unpack it!"] = "Désolé, vous devez déplacer cette caisse avant de la déballer !"
-- STALE: ctld.i18n["fr"]["%1 successfully deployed %2 to the field"] = "%1 a déployé avec succès %2 sur le terrain."
-- STALE: ctld.i18n["fr"]["No friendly crates close enough to unpack, or crate too close to aircraft."] = "Aucune caisse alliée n'est suffisamment proche pour être déballée, ou la caisse est trop proche d'un avion."
-- STALE: ctld.i18n["fr"]["Finished building FOB! Crates and Troops can now be picked up."] = "Construction du FOB terminée ! Les caisses et les troupes peuvent maintenant embarqués."
-- STALE: ctld.i18n["fr"]["Finished building FOB! Crates can now be picked up."] = "Construction du FOB terminée ! Les caisses peuvent maintenant être embarqués."
-- STALE: ctld.i18n["fr"]["%1 started building FOB using %2 FOB crates, it will be finished in %3 seconds.\nPosition marked with smoke."] = "%1 a commencé à construire le FOB en utilisant %2 caisses FOB, il sera terminé dans %3 secondes.\nPosition marquée par le fumigène."
-- STALE: ctld.i18n["fr"]["Cannot build FOB!\n\nIt requires %1 Large FOB crates ( 3 small FOB crates equal 1 large FOB Crate) and there are the equivalent of %2 large FOB crates nearby\n\nOr the crates are not within 750m of each other"] = "Impossible de construire le FOB !\n\nIl nécessite %1 grandes caisses FOB (3 petites caisses FOB équivalent à 1 grande caisse FOB) et il y a l'équivalent de %2 grandes caisses FOB à proximité\n\nOu les caisses ne sont pas à moins de 750 m les unes des autres autre"
-- STALE: ctld.i18n["fr"]["You are not currently transporting any crates. \n\nTo Pickup a crate, hover for %1 seconds above the crate or land and use F10 Crate Commands."] = "Vous ne transportez actuellement aucune caisse. \n\nPour charger une caisse, survolez la caisse pendant %1 secondes ou atterrissez et utilisez les commandes de caisse F10."
-- STALE: ctld.i18n["fr"]["You are not currently transporting any crates. \n\nTo Pickup a crate, hover for %1 seconds above the crate."] = "Vous ne transportez actuellement aucune caisse. \n\nPour ramasser une caisse, survolez la caisse pendant %1 secondes."
-- STALE: ctld.i18n["fr"]["You are not currently transporting any crates. \n\nTo Pickup a crate, land and use F10 Crate Commands to load one."] = "Vous ne transportez actuellement aucune caisse. \n\nPour charger une caisse, atterrissez et utilisez les commandes de caisse F10."
-- STALE: ctld.i18n["fr"]["%1 crate has been safely unhooked and is at your %2 o'clock"] = "%1 caisse a été décrochée en toute sécurité et se trouve à vos %2 heures"
-- STALE: ctld.i18n["fr"]["%1 crate has been safely dropped below you"] = "%1 caisse a été déposée en toute sécurité sous vous"
-- STALE: ctld.i18n["fr"]["You were too high! The crate has been destroyed"] = "Vous étiez trop haut! La caisse a été détruite"
--- Radio Beacon messages
ctld.i18n["fr"]["No Radio Beacons within %1m."] = "Aucune balise radio dans un rayon de %1 m."
ctld.i18n["fr"]["Navigation beacon deployed - %1"] = "Balise de navigation déployée - %1"
ctld.i18n["fr"]["Radio beacon removed - %1"] = "Balise radio retirée - %1"
ctld.i18n["fr"]["Radio Beacons:"] = "Balises radio :"
ctld.i18n["fr"]["No Active Radio Beacons"] = "Aucune balise radio active"
-- STALE: ctld.i18n["fr"]["Beacon layer enabled. %1 beacon(s)."] = "Couche balises activée. %1 balise(s)."
-- STALE: ctld.i18n["fr"]["Beacon layer disabled."] = "Couche balises désactivée."
ctld.i18n["fr"]["CTLD"] = "CTLD"
ctld.i18n["fr"]["Radio Beacons"] = "Balises radio"
ctld.i18n["fr"]["Drop Beacon"] = "Déposer balise"
ctld.i18n["fr"]["Remove Closest Beacon"] = "Retirer balise la plus proche"
ctld.i18n["fr"]["List Beacons"] = "Lister balises"
-- STALE: ctld.i18n["fr"]["Radio Beacons:\n%1"] = "Balises radio :\n%1"
-- STALE: ctld.i18n["fr"]["%1 deployed a Radio Beacon.\n\n%2"] = "%1 a déployé une balise radio.\n\n%2"
-- STALE: ctld.i18n["fr"]["You need to land before you can deploy a Radio Beacon!"] = "Vous devez atterrir avant de pouvoir déployer une balise radio !"
-- STALE: ctld.i18n["fr"]["%1 removed a Radio Beacon.\n\n%2"] = "%1 a supprimé une balise radio.\n\n%2"
-- STALE: ctld.i18n["fr"]["You need to land before remove a Radio Beacon"] = "Vous devez atterrir avant de retirer une balise radio"
-- STALE: ctld.i18n["fr"]["%1 successfully deployed a full %2 in the field. \n\nAA Active System limit is: %3\nActive: %4"] = "%1 a déployé avec succès un %2 complet sur le terrain. \n\nLa limite du système actif AA est : %3\nActif : %4"
-- STALE: ctld.i18n["fr"]["Cannot repair %1. No damaged %2 within 300m"] = "Impossible de réparer %1. Aucun %2 endommagé à moins de 300 m"
-- STALE: ctld.i18n["fr"]["%1 successfully deployed %2 to the field using %3 crates."] = "%1 a déployé avec succès %2 sur le terrain en utilisant %3 caisses."
-- STALE: ctld.i18n["fr"]["Cannot build %1!\n\nIt requires %2 crates and there are %3 \n\nOr the crates are not within 300m of each other"] = "Impossible de construire %1 !\n\nIl faut %2 caisses et il y en a %3 \n\nOu les caisses ne sont pas à moins de 300 m les unes des autres"
-- STALE: ctld.i18n["fr"]["%1 dropped %2 smoke."] = "%1 a largué un fumigène %2."

--- JTAC messages
-- STALE: ctld.i18n["fr"]["JTAC Group %1 KIA!"] = "Groupe JTAC %1 KIA !"
-- STALE: ctld.i18n["fr"]["new target, "] = "nouvelle cible, "
-- STALE: ctld.i18n["fr"]["standing by on %1"] = "en attente sur %1"
-- STALE: ctld.i18n["fr"]["lasing %1"] = "laser %1"
-- STALE: ctld.i18n["fr"][", temporarily %1"] = ", temporairement %1"
-- STALE: ctld.i18n["fr"]["target lost"] = "cible perdue"
-- STALE: ctld.i18n["fr"]["target destroyed"] = "cible détruite"
-- STALE: ctld.i18n["fr"][", selected %1"] = ", %1 sélectionné"
-- STALE: ctld.i18n["fr"]["%1 %2 target lost."] = "%1 %2 cible perdue."
-- STALE: ctld.i18n["fr"]["%1 %2 target destroyed."] = "%1 %2 cible détruite."
-- STALE: ctld.i18n["fr"]["JTAC STATUS: \n\n"] = "ÉTAT JTAC : \n\n"
-- STALE: ctld.i18n["fr"][", available on %1 %2,"] = ", disponible sur %1 %2,"
-- STALE: ctld.i18n["fr"][" targeting "] = " ciblage "
-- STALE: ctld.i18n["fr"][" targeting selected unit "] = " ciblage de l'unité sélectionnée "
-- STALE: ctld.i18n["fr"][" attempting to find selected unit, temporarily targeting "] = " tentative de recherche de l'unité sélectionnée, ciblage temporaire "
-- STALE: ctld.i18n["fr"]["(Laser OFF) "] = "(Laser INACTIF) "
-- STALE: ctld.i18n["fr"]["Visual On: "] = "Visuel activé : "
-- STALE: ctld.i18n["fr"][" searching for targets %1\n"] = " recherche de cibles %1\n"
-- STALE: ctld.i18n["fr"]["No Active JTACs"] = "Aucun JTAC actif"
-- STALE: ctld.i18n["fr"][", targeting selected unit, %1"] = ", ciblage de l'unité sélectionnée, %1"
-- STALE: ctld.i18n["fr"][", target selection reset."] = ", sélection de cible réinitialisée."
-- STALE: ctld.i18n["fr"]["%1, laser and smokes enabled"] = "%1, laser et fumigènes activés"
-- STALE: ctld.i18n["fr"]["%1, laser and smokes disabled"] = "%1, laser et fumigènes désactivés"
-- STALE: ctld.i18n["fr"]["%1, wind and target speed laser spot compensations enabled"] = "%1, compensations activées de la vitesse du vent et de la cible pour le spot laser"
-- STALE: ctld.i18n["fr"]["%1, wind and target speed laser spot compensations disabled"] = "%1, compensations désactivées de la vitesse du vent et de la cible pour le spot laser"
-- STALE: ctld.i18n["fr"]["%1, WHITE smoke deployed near target"] = "%1, fumigène BLANCHE déployée près de la cible"

--- F10 menu messages
-- STALE: ctld.i18n["fr"]["Actions"] = "Actions"
-- STALE: ctld.i18n["fr"]["Troop Transport"] = "Transport troupes"
-- STALE: ctld.i18n["fr"]["Unload / Extract Troops"] = "Débarqt / Embarqt Troupes"
-- STALE: ctld.i18n["fr"]["Next page"] = "page suiv."
-- STALE: ctld.i18n["fr"]["Vehicle / FOB Transport"] = "Transport Vehicule / FOB"
-- STALE: ctld.i18n["fr"]["Crates: Vehicle / FOB / Drone"] = "Caisses Vehicule / FOB / Drone"
-- STALE: ctld.i18n["fr"]["Load / Unload FOB Crate"] = "Chargt / Déchargt Caisse FOB"
-- STALE: ctld.i18n["fr"]["Pack Vehicles"] = "Emballer véhicules"
-- STALE: ctld.i18n["fr"]["CTLD Commands"] = "Commandes CTLD"
-- STALE: ctld.i18n["fr"]["Load Nearby Crate(s)"] = "Charger caisse(s) proche"
-- STALE: ctld.i18n["fr"]["Unpack Any Crate"] = "Déballer caisses"
-- STALE: ctld.i18n["fr"]["List FOBs"] = "Liste FOBs"
-- STALE: ctld.i18n["fr"]["List Radio Beacons"] = "Liste Radio balises"
-- STALE: ctld.i18n["fr"]["Smoke Markers"] = "Marques Fumées"
-- STALE: ctld.i18n["fr"]["DISABLE "] = "DESACTIVE "
-- STALE: ctld.i18n["fr"]["ENABLE "] = "ACTIVE "
-- STALE: ctld.i18n["fr"]["REQUEST "] = "DEMANDE"

--- F10 RECON menus
-- STALE: ctld.i18n["fr"]["activate"] = "activer"
-- STALE: ctld.i18n["fr"]["deactivate"] = "désactiver"
ctld.i18n["fr"]["RECON"] = "RECONNAISSANCE"
--- RECON layer names
ctld.i18n["fr"]["RECON [Start]"] = "RECON [Démarrer]"
ctld.i18n["fr"]["RECON [Stop]"] = "RECON [Arrêter]"
-- STALE: ctld.i18n["fr"]["Scan Area"] = "Scanner la zone"
-- STALE: ctld.i18n["fr"]["Hide All Targets"] = "Masquer toutes les cibles"
-- STALE: ctld.i18n["fr"]["Toggle %s"] = "Basculer %s"
-- STALE: ctld.i18n["fr"]["Auto-Refresh: [OFF]"] = "Actualisation auto : [OFF]"
-- STALE: ctld.i18n["fr"]["Auto-Refresh: [ON]"] = "Actualisation auto : [ON]"
ctld.i18n["fr"]["Altitude too low for recon scan (min %1 m)"] = "Altitude trop basse pour le scan reco (min %1 m)"
-- STALE: ctld.i18n["fr"]["No recon layers enabled. Activate layers first."] = "Aucune couche reco activée. Activez les couches d'abord."
ctld.i18n["fr"]["RECON started. Activate layers to see targets."]  = "RECON démarré. Activez les couches pour voir les cibles."
ctld.i18n["fr"]["Recon stopped. %1 targets hidden."] = "Reconnaissance arrêtée. %1 cible(s) masquée(s)."
-- STALE: ctld.i18n["fr"]["No active recon scan to hide."] = "Aucun scan de reconnaissance actif à masquer."
ctld.i18n["fr"]["No active recon scan. Use 'Scan Area' first."] = "Aucun scan actif. Utilisez 'Scanner la zone' d'abord."
-- STALE: ctld.i18n["fr"]["Auto-refresh enabled. Targets update every %1 s."] = "Actualisation automatique activée. Mise à jour toutes les %1 s."
ctld.i18n["fr"]["Auto-refresh disabled. Current targets frozen on map."] = "Actualisation automatique désactivée. Cibles gelées sur la carte."
ctld.i18n["fr"]["Recon layer '%1': %2"] = "Couche reco '%1' : %2"
-- STALE: ctld.i18n["fr"]["Layers"] = "Couches"
-- STALE: ctld.i18n["fr"]["Show targets in LOS (refresh)"] = "Marquer cibles visibles sur carte F10"
-- STALE: ctld.i18n["fr"]["Hide targets in LOS"] = "Effacer marques sur carte F10"
-- STALE: ctld.i18n["fr"]["Scan targets in LOS"] = "Scanner les cibles en LOS"
-- STALE: ctld.i18n["fr"]["START autoRefresh"] = "Démarrer actualisation auto"
-- STALE: ctld.i18n["fr"]["STOP autoRefresh"] = "Stopper actualisation auto"
-- STALE: ctld.i18n["fr"]["START autoRefresh targets in LOS"] = "Lancer suivi automatique des cibles"
-- STALE: ctld.i18n["fr"]["STOP autoRefresh targets in LOS"] = "Stopper suivi automatique des cibles"

--- Load Crate submenu
ctld.i18n["fr"]["Load Crate"] = "Charger caisse"
ctld.i18n["fr"]["Land to load crates"] = "Atterrissez pour charger une caisse"
-- STALE: ctld.i18n["fr"]["No crates within 50m"] = "Aucune caisse dans 50 m"
ctld.i18n["fr"]["You must land before you can load a crate!"] = "Vous devez atterrir avant de pouvoir charger une caisse !"
ctld.i18n["fr"]["Maximum number of crates are on board!"] = "Capacité caisse atteinte ! (%1/%2)"
-- STALE: ctld.i18n["fr"]["No crates within 50m to load!"] = "Aucune caisse à moins de 50 m pour charger !"
ctld.i18n["fr"]["Loaded %1 crate!"] = "Caisse %1 chargée !"

--- Drop Crate(s)
ctld.i18n["fr"]["No crates on board to drop."] = "Aucune caisse à bord à déposer."
ctld.i18n["fr"]["You must land before dropping crates!"] = "Vous devez atterrir avant de déposer les caisses !"
ctld.i18n["fr"]["%1 crate(s) dropped at your %2 o'clock"] = "%1 caisse(s) déposée(s) à vos %2 heures"

--- Unpack Crate submenu
ctld.i18n["fr"]["Unpack Crate"] = "Déballer caisses"
ctld.i18n["fr"]["Land to unpack crates"] = "Atterrissez pour déballer"
ctld.i18n["fr"]["No complete crate sets nearby"] = "Aucun lot complet de caisses à proximité"
-- Build FOB: declared in CTLD_fobScene.lua.
-- Deploy FARP Alpha, --- FARP Dynamic Deployment...: declared in CTLD_farpAlphaScene.lua.
-- Deploy Countryside FARP, --- Countryside FARP Deployment...: declared in CTLD_countrysideFarpScene.lua.
-- STALE: ctld.i18n["fr"]["You must be on the ground to deploy a FARP."] = "Vous devez être au sol pour déployer un FARP."
ctld.i18n["fr"]["You must land before unpacking crates!"] = "Vous devez atterrir avant de déballer les caisses !"
ctld.i18n["fr"]["Not enough crates nearby to unpack!"] = "Pas assez de caisses à proximité pour déballer !"
ctld.i18n["fr"]["%1 unpacked successfully!"] = "%1 déballé avec succès !"

--- Pack Equipt submenu (unifié — remplace Pack FARP + Pack Vehicle)
ctld.i18n["fr"]["Pack Equipt"]                                 = "Emballer équipement"
ctld.i18n["fr"]["Pack %1"]                                     = "Remballer %1"
ctld.i18n["fr"]["You must be on the ground to pack a FARP."]   = "Vous devez être au sol pour remballer un FARP."
ctld.i18n["fr"]["FARP no longer deployed."]                    = "Le FARP n'est plus déployé."
ctld.i18n["fr"]["FARP packed successfully!"]                   = "FARP remballé avec succès !"
-- STALE: ctld.i18n["fr"]["No packable vehicles nearby"] = "Aucun véhicule emballable à proximité"
ctld.i18n["fr"]["Vehicle no longer exists."] = "Le véhicule n'existe plus."
ctld.i18n["fr"]["Cannot pack this vehicle type."] = "Impossible d'emballer ce type de véhicule."

--- Load / Unload Vehicle submenu (GAP-1)
ctld.i18n["fr"]["Land to load vehicles"] = "Atterrissez pour charger des véhicules"
ctld.i18n["fr"]["No vehicles nearby"] = "Aucun véhicule à proximité"
ctld.i18n["fr"]["Vehicle no longer available."] = "Le véhicule n'est plus disponible."
ctld.i18n["fr"]["Land to unload vehicles"] = "Atterrissez pour décharger des véhicules"
ctld.i18n["fr"]["No vehicle loaded."] = "Aucun véhicule chargé."
ctld.i18n["fr"]["Vehicle loaded: %1."] = "Véhicule chargé : %1."
ctld.i18n["fr"]["Vehicle unloaded: %1."] = "Véhicule déchargé : %1."
ctld.i18n["fr"]["Vehicle no longer loaded."] = "Le véhicule n'est plus chargé."
ctld.i18n["fr"]["Cannot load more vehicles (%1/%2)."] = "Impossible de charger davantage de véhicules (%1/%2)."

--- List Nearby Crates
ctld.i18n["fr"]["List Nearby Crates"] = "Liste caisses proches"
-- STALE: ctld.i18n["fr"]["No crates within 300m."] = "Aucune caisse dans un rayon de 300m."
-- STALE: ctld.i18n["fr"]["Crates within 300m:"] = "Caisses dans un rayon de 300m :"
ctld.i18n["fr"]["  %1: %2/%3 — READY"] = "  %1 : %2/%3 — PRÊT"
ctld.i18n["fr"]["  %1: %2/%3 — incomplete"] = "  %1 : %2/%3 — incomplet"

--- Check Cargo summary
ctld.i18n["fr"]["No cargo on board."] = "Aucune cargaison à bord."
ctld.i18n["fr"]["%1: %2 crate(s) onboard (%3 kg)"] = "%1 : %2 caisse(s) en soute (%3 kg)"
ctld.i18n["fr"]["%1 troop(s) onboard (%2 kg)"] = "%1 soldat(s) en soute (%2 kg)"
ctld.i18n["fr"]["%1: %2 vehicle(s) onboard"] = "%1 : %2 véhicule(s) en soute"
ctld.i18n["fr"]["Total cargo weight: %1 kg"] = "Poids total du chargement : %1 kg"

--- Request JTAC Equipment menu
ctld.i18n["fr"]["Request JTAC Equipment"] = "Demander équipement JTAC"
-- STALE: ctld.i18n["fr"]["You must be landed to request JTAC equipment."] = "Vous devez être posé pour demander un équipement JTAC."
ctld.i18n["fr"]["You are not close enough to friendly logistics."] = "Vous n'êtes pas assez proche de la logistique alliée."
ctld.i18n["fr"]["%1 is ready for pickup."] = "%1 est prêt pour embarquement."
ctld.i18n["fr"]["JTAC limit reached for your coalition."] = "Limite JTAC atteinte pour votre coalition."

--- Request Equipment spawn messages
ctld.i18n["fr"]["Land near logistics to request equipment"] = "Atterrissez près d'une logistique pour demander du matériel"
ctld.i18n["fr"]["No logistics in range"] = "Aucune logistique à portée"
ctld.i18n["fr"]["All crates"] = "Toutes les caisses"
ctld.i18n["fr"]["You must be landed to request a crate."] = "Vous devez être posé pour demander une caisse."
ctld.i18n["fr"]["You are not close enough to friendly logistics to get a crate!"] = "Vous n'êtes pas assez proche de la logistique alliée pour obtenir une caisse !"
ctld.i18n["fr"]["A %1 crate weighing %2 kg has been brought out and is at your %3 o'clock "] = "Une caisse %1 pesant %2 kg a été apportée et se trouve à vos %3 heures"
ctld.i18n["fr"]["%1 crates have been brought out at your %2 o'clock"] = "%1 caisses ont été apportées à vos %2 heures"

--- FOBs List menu
ctld.i18n["fr"]["FOBs List"] = "Liste des FOBs"
ctld.i18n["fr"]["List active FOBs"] = "Lister les FOBs actifs"
ctld.i18n["fr"]["No active FOBs."] = "Aucun FOB actif."
ctld.i18n["fr"]["FOB Positions:"] = "Positions FOB :"

--- Keys added by generate_i18n_dicts.ps1 on 2026-03-21
ctld.i18n["fr"]["→ Next Page"] = "→ Page suivante"

--- Feature H — Smoke auto-resume toggle
ctld.i18n["fr"]["Smoke Auto-Resume [activate]"]   = "Fumée auto-reprise [activer]"
ctld.i18n["fr"]["Smoke Auto-Resume [deactivate]"] = "Fumée auto-reprise [désactiver]"
-- STALE: ctld.i18n["fr"]["Smoke auto-resume ON (%1s interval)"]  = "Fumée auto-reprise ACTIVE (intervalle %1s)"
-- STALE: ctld.i18n["fr"]["Smoke auto-resume OFF"]                = "Fumée auto-reprise DÉSACTIVÉE"

--- JTAC toggles
ctld.i18n["fr"]["Lasing [activate]"]                          = "Laser [activer]"
ctld.i18n["fr"]["Lasing [deactivate]"]                        = "Laser [désactiver]"
ctld.i18n["fr"]["Spot Corrections [activate]"]                = "Corrections spot [activer]"
ctld.i18n["fr"]["Spot Corrections [deactivate]"]              = "Corrections spot [désactiver]"
ctld.i18n["fr"]["Lasing activated: %1"]                       = "Laser activé : %1"
ctld.i18n["fr"]["Lasing deactivated (standby): %1"]           = "Laser désactivé (veille) : %1"
ctld.i18n["fr"]["Spot corrections activated: %1"]             = "Corrections spot activées : %1"
ctld.i18n["fr"]["Spot corrections deactivated: %1"]           = "Corrections spot désactivées : %1"
ctld.i18n["fr"]["JTAC not found."]                            = "JTAC introuvable."

--- Troop parachute
ctld.i18n["fr"]["Altitude too low for parachute drop. Minimum: %1m AGL (current: %2m AGL)"] = "Altitude trop basse pour le largage en parachute. Minimum : %1m sol (actuel : %2m sol)"
ctld.i18n["fr"]["Parachuting %1 (%2 troops) — landing in ~%3s"] = "Parachutage de %1 (%2 soldats) — atterrissage dans ~%3s"
ctld.i18n["fr"]["Parachuting vehicle %1 — landing in ~%2s"]    = "Parachutage du véhicule %1 — atterrissage dans ~%2s"
ctld.i18n["fr"]["Parachuting %1 crate(s) — landing in ~%2s"]  = "Parachutage de %1 caisse(s) — atterrissage dans ~%2s"

--- Multi-group transport menus
-- STALE: ctld.i18n["fr"]["Unload Troops"]                              = "Décharger les troupes"
-- STALE: ctld.i18n["fr"]["Unload All"]                                 = "Tout décharger"
ctld.i18n["fr"]["Parachute All"]                              = "Tout parachuter"
ctld.i18n["fr"]["Check Cargo"]                                = "Vérifier la cargaison"
ctld.i18n["fr"]["Disembark Troops"]                           = "Débarquer les troupes"
ctld.i18n["fr"]["Disembark All"]                              = "Tout débarquer"
ctld.i18n["fr"]["Embark / Extract Troops"]                    = "Embarquer / Extraire des troupes"
ctld.i18n["fr"]["Extract from field"]                         = "Extraire du terrain"
-- STALE: ctld.i18n["fr"]["Extract: %1"]                                = "Extraire : %1"
ctld.i18n["fr"]["No troops onboard."]                         = "Aucune troupe à bord."
ctld.i18n["fr"]["Transport weight limit exceeded (%1 kg max)."] = "Limite de poids dépassée (%1 kg max)."
ctld.i18n["fr"]["Vehicle ready for loading"]                    = "Un %1 est prêt à être chargé."
ctld.i18n["fr"]["AI %1 picked up troops: %2 (%3)"]             = "IA %1 a embarqué des troupes : %2 (%3 soldats)"
ctld.i18n["fr"]["AI %1 dropped troops: %2 (%3)"]               = "IA %1 a déposé des troupes : %2 (%3 soldats)"
ctld.i18n["fr"]["AI %1 loaded: %2"]                    = "IA %1 a chargé le véhicule : %2"
ctld.i18n["fr"]["AI %1 unloaded: %2"]                  = "IA %1 a déposé le véhicule : %2"
ctld.i18n["fr"]["AI %1 delivered: %2"]                 = "IA %1 a livré le véhicule : %2"

--- AIZ zone validation (_validateZoneNames)
ctld.i18n["fr"]["  AIZ[%1] ERROR: missing dcsZoneName"]                                    = "  AIZ[%1] ERREUR : dcsZoneName manquant"
ctld.i18n["fr"]["  AIZ[%1] ERROR '%2': duplicate dcsZoneName — entry ignored"]             = "  AIZ[%1] ERREUR '%2' : dcsZoneName dupliqué — entrée ignorée"
ctld.i18n["fr"]["  AIZ[%1] ERROR '%2': not found in Mission Editor — entry ignored"]       = "  AIZ[%1] ERREUR '%2' : zone introuvable dans l'éditeur de mission — entrée ignorée"
ctld.i18n["fr"]["  AIZ[%1] ERROR '%2': missing or invalid coalition (expected RED/BLUE/NEUTRAL) — entry ignored"] = "  AIZ[%1] ERREUR '%2' : coalition manquante ou invalide (attendu RED/BLUE/NEUTRAL) — entrée ignorée"
ctld.i18n["fr"]["  AIZ[%1] ERROR '%2': neither isPickup nor isDropoff — zone does nothing, entry ignored"]        = "  AIZ[%1] ERREUR '%2' : ni isPickup ni isDropoff — la zone ne fait rien, entrée ignorée"
ctld.i18n["fr"]["  AIZ[%1] ERROR '%2': cargoType '%3' requires whole-vehicle transport but no aircraft has canTransportWholeVehicle=true — entry ignored"] = "  AIZ[%1] ERREUR '%2' : cargoType '%3' nécessite un transport de véhicule entier mais aucun aéronef n'a canTransportWholeVehicle=true — entrée ignorée"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': invalid cargoType '%3' — defaulting to T"]           = "  AIZ[%1] AVERT '%2' : cargoType '%3' invalide — valeur par défaut T"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': invalid aiDropMode '%3' — defaulting to GP"]         = "  AIZ[%1] AVERT '%2' : aiDropMode '%3' invalide — valeur par défaut GP"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': isPickup=true with troop cargo but troopStock nil/invalid — use a {[templateName]=N} table"] = "  AIZ[%1] AVERT '%2' : isPickup=true avec cargo de troupes mais troopStock nil/invalide — utiliser une table {[nomTemplate]=N}"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': isPickup=true with vehicle cargo but vehicleStock not defined — vehicle pickup disabled"] = "  AIZ[%1] AVERT '%2' : isPickup=true avec cargo de véhicule mais vehicleStock non défini — pickup de véhicule désactivé"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': troopTemplates['%3'] not found in loadableGroups"]   = "  AIZ[%1] AVERT '%2' : troopTemplates['%3'] introuvable dans loadableGroups"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': all troopTemplates are unknown — troop pickup will always be skipped"]      = "  AIZ[%1] AVERT '%2' : tous les troopTemplates sont inconnus — le pickup de troupes sera toujours ignoré"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': all vehicleTypes entries are unknown in loadable vehicle lists — vehicle pickup will always be skipped"] = "  AIZ[%1] AVERT '%2' : toutes les entrées vehicleTypes sont inconnues dans les listes de véhicules loadables — le pickup de véhicule sera toujours ignoré"
ctld.i18n["fr"]["  AIZ WARN: '%1' (P) overlaps '%2' (D) same coalition — risk of instant pickup+dropoff loop"]    = "  AIZ AVERT : '%1' (P) chevauche '%2' (D) même coalition — risque de boucle pickup+dropoff instantanée"
ctld.i18n["fr"]["[CTLD] Zone validation — %1 error(s), %2 warning(s):"]                    = "[CTLD] Validation des zones — %1 erreur(s), %2 avertissement(s) :"
ctld.i18n["fr"]["CTLDZoneManager: zone config valid"]                                       = "CTLDZoneManager : configuration des zones valide"
ctld.i18n["fr"]["INIT-E: extractableGroup '%1' not found in mission — skipped"]            = "INIT-E : extractableGroup « %1 » introuvable dans la mission — ignoré"
ctld.i18n["fr"]["[CTLD] Config errors detected — search CTLD_STARTUP_REPORT in DCS.log"]  = "[CTLD] Erreurs de configuration détectées — rechercher CTLD_STARTUP_REPORT dans DCS.log"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-22
ctld.i18n["fr"]["--- Countryside FARP Deployment by %1 : Complete! ---"] = "--- Déploiement FARP Campagne par %1 : Terminé ! ---"
ctld.i18n["fr"]["--- FARP Dynamic Deployment by %1 : Complete! ---"]     = "--- Déploiement FARP Dynamique par %1 : Terminé ! ---"
ctld.i18n["fr"]["--- mineField Deployed by %1 ---"]                      = "--- Champ de mines déployé par %1 ---"
-- STALE: ctld.i18n["fr"]["%1 [%2] %3."]                                           = "%1 [%2] %3."
ctld.i18n["fr"]["%1 crate dropped below you."]                           = "Caisse %1 larguée sous vous."
ctld.i18n["fr"]["%1 crate safely released."]                             = "Caisse %1 relâchée en sécurité."
ctld.i18n["fr"]["%1 packed into %2 crate(s)."]                           = "%1 mis en caisses : %2 caisse(s)."
ctld.i18n["fr"]["[activate]"]                                            = "[activer]"
ctld.i18n["fr"]["[deactivate]"]                                          = "[désactiver]"
ctld.i18n["fr"]["Cargo: [%1] — %2 troops, %3 kg"]                       = "Cargaison : [%1] — %2 soldats, %3 kg"
ctld.i18n["fr"]["Clear Mine Field (%1 mines, ~%2 m)"]                    = "Déminer le champ (%1 mines, ~%2 m)"
ctld.i18n["fr"]["Crate Commands"]                                        = "Commandes de caisses"
ctld.i18n["fr"]["Cut Slingload"]                                         = "Couper le filin"
ctld.i18n["fr"]["Extracted [%1] (%2 troops)."]                           = "Extrait [%1] (%2 soldats)."
ctld.i18n["fr"]["FOB 90% complete - final installation in progress..."]  = "FOB à 90 % — installation finale en cours..."
ctld.i18n["fr"]["FOB established by %1 - logistics hub now active."]     = "FOB établi par %1 — hub logistique opérationnel."
ctld.i18n["fr"]["Group too large for this aircraft (%1/%2 troops)."]     = "Groupe trop grand pour cet aéronef (%1/%2 soldats)."
ctld.i18n["fr"]["Hovering above %s crate.\n\nHold hover for %d seconds!\n\nIf the countdown stops you're too far away!"] = "En survol au-dessus de la caisse %s.\n\nMaintenez le survol pendant %d secondes !\n\nSi le compte à rebours s'arrête, vous êtes trop loin !"
ctld.i18n["fr"]["Infantry coalition limit reached, cannot load more troops."] = "Limite de fantassins de la coalition atteinte, impossible d'embarquer davantage."
ctld.i18n["fr"]["into %1"]                                               = "vers %1"
ctld.i18n["fr"]["into combat"]                                           = "au combat"
ctld.i18n["fr"]["JTAC"]                                                  = "JTAC"
ctld.i18n["fr"]["JTAC Group 2"]                                          = "Groupe JTAC 2"
ctld.i18n["fr"]["Land near troops to extract them (%1m away)."]          = "Atterrissez près des troupes pour les extraire (%1 m)."
ctld.i18n["fr"]["Load from %1"]                                          = "Charger depuis %1"
ctld.i18n["fr"]["Loaded: %1 (%2 troops)."]                               = "Chargé : %1 (%2 soldats)."
ctld.i18n["fr"]["Mine Field"]                                            = "Champ de mines"
ctld.i18n["fr"]["Mine Field cleared by %1."]                             = "Champ de mines nettoyé par %1."
ctld.i18n["fr"]["No active JTACs."]                                      = "Aucun JTAC actif."
ctld.i18n["fr"]["No crates loaded."]                                     = "Aucune caisse chargée."
ctld.i18n["fr"]["No slingloaded crate on board."]                        = "Aucune caisse en filin à bord."
ctld.i18n["fr"]["no target"]                                             = "aucune cible"
ctld.i18n["fr"]["No troops onboard and no extractable troops nearby."]   = "Aucune troupe à bord et aucune troupe extractible à proximité."
ctld.i18n["fr"]["Parachute Crates"]                                      = "Parachuter les caisses"
ctld.i18n["fr"]["Parachute Troops"]                                      = "Parachuter les troupes"
ctld.i18n["fr"]["Parachute Vehicle"]                                     = "Parachuter le véhicule"
ctld.i18n["fr"]["RECON is disabled (set reconF10Menu=true in config)."]  = "RECON est désactivé (définissez reconF10Menu=true dans la config)."
ctld.i18n["fr"]["Release Slingload"]                                     = "Relâcher le filin"
ctld.i18n["fr"]["Request 9-Line"]                                        = "Demander 9-Lines"
ctld.i18n["fr"]["Request Equipment"]                                     = "Demander de l'équipement"
ctld.i18n["fr"]["Request Smoke on Target"]                               = "Demander fumée sur cible"
ctld.i18n["fr"]["Slingloaded %1 crate!"]                                 = "Caisse %1 accrochée au filin !"
ctld.i18n["fr"]["Smoke"]                                                 = "Fumée"
ctld.i18n["fr"]["This pickup zone is empty."]                            = "Cette zone de ramassage est vide."
ctld.i18n["fr"]["This pickup zone is not active."]                       = "Cette zone de ramassage n'est pas active."
ctld.i18n["fr"]["This pickup zone is not available to your coalition."]  = "Cette zone de ramassage n'est pas disponible pour votre coalition."
ctld.i18n["fr"]["Too fast! Slingloaded crate lost: %1"]                  = "Trop rapide ! Caisse en filin perdue : %1"
-- STALE: ctld.i18n["fr"]["Too high or too fast to drop troops! Hover below %1 ft or land."] = "Trop haut ou trop rapide pour larguer des troupes ! Survolez sous %1 ft ou atterrissez."
ctld.i18n["fr"]["Too high to fast-rope! Descend below %1 ft."] = "Trop haut pour un fast-rope ! Descendez sous %1 ft."
ctld.i18n["fr"]["Too fast to fast-rope! Slow down and hover."] = "Trop rapide pour un fast-rope ! Passez en stationnaire."
ctld.i18n["fr"]["Too high to hook crate.\n\nHold hover for %1 seconds"] = "Trop haut pour accrocher la caisse.\n\nMaintenez le survol pendant %1 secondes"
ctld.i18n["fr"]["Too high to release slingload. Descend below %1m AGL (current: %2m AGL)."] = "Trop haut pour relâcher le filin. Descendez sous %1 m sol (actuel : %2 m sol)."
ctld.i18n["fr"]["Too high! %1 crate destroyed on impact."]               = "Trop haut ! Caisse %1 détruite à l'impact."
ctld.i18n["fr"]["Too low to hook crate.\n\nHold hover for %1 seconds"]  = "Trop bas pour accrocher la caisse.\n\nMaintenez le survol pendant %1 secondes"
ctld.i18n["fr"]["Troop Commands"]                                        = "Commandes de troupes"
ctld.i18n["fr"]["Troops returned to base."]                              = "Troupes retournées à la base."
ctld.i18n["fr"]["Vehicle Commands"]                                      = "Commandes de véhicules"
ctld.i18n["fr"]["You must land inside the pickup zone to load troops."]  = "Vous devez atterrir dans la zone de ramassage pour charger des troupes."
ctld.i18n["fr"]["You must land to extract troops."]                      = "Vous devez atterrir pour extraire des troupes."

-- Keys intentionally kept in English: DCS equipment designations, military acronyms, proper nouns.
-- Excluded from i18n_audit() untranslated count and from auto-translate.
ctld.i18n["fr"].__keep_en = {
    ["%1 [%2] %3."]                    = true,
    ["%1\nFOB @ %2"]                   = true,
    ["2K22 Tunguska"]                  = true,
    ["9K33 Osa"]                       = true,
    ["9K331 Tor"]                      = true,
    ["9K35M Strela-10"]                = true,
    ["9P31 Strela-1"]                  = true,
    ["Actions"]                        = true,
    ["BRDM-2"]                         = true,
    ["BTR-D"]                          = true,
    ["CTLD"]                           = true,
    ["Gepard AAA"]                     = true,
    ["Hummer - JTAC"]                  = true,
    ["Humvee - MG"]                    = true,
    ["Humvee - TOW"]                   = true,
    ["JTAC"]                           = true,
    ["LPWS C-RAM"]                     = true,
    ["M1097 Avenger"]                  = true,
    ["M48 Chaparral"]                  = true,
    ["MLRS"]                           = true,
    ["RQ-1A Predator - JTAC"]          = true,
    ["Roland ADS"]                     = true,
    ["S-300 Grumble Big Bird SR"]      = true,
    ["S-300 Grumble C2"]               = true,
    ["S-300 Grumble Clam Shell SR"]    = true,
    ["S-300 Grumble Flap Lid-A TR"]    = true,
    ["S-300 Grumble TEL C"]            = true,
    ["S-300 Grumble TEL D"]            = true,
    ["SKP-11 - JTAC"]                  = true,
    ["SPH 2S19 Msta"]                  = true,
    ["SpGH DANA"]                      = true,
    ["T155 Firtina"]                   = true,
}
ctld.i18n["fr"]["Zone not found."]                                       = "Zone introuvable."

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-22
ctld.i18n["fr"]["%1 successfully deployed a full %2 in the field.\n\nAA Active System limit: %3\nActive: %4"] = "%1 a déployé avec succès un %2 complet sur le terrain.\n\nLimite système AA actif : %3\nActif : %4"
ctld.i18n["fr"]["%1 successfully rearmed a full %2 in the field"]                                           = "%1 a réarmé avec succès un %2 complet sur le terrain"
ctld.i18n["fr"]["%1 successfully repaired a full %2 in the field."]                                         = "%1 a réparé avec succès un %2 complet sur le terrain."
ctld.i18n["fr"]["AI deployed a full %1.\n\nAA Active System limit: %2\nActive: %3"]                         = "L'IA a déployé un %1 complet.\n\nLimite système AA actif : %2\nActif : %3"
ctld.i18n["fr"]["Cannot deploy %1: AA system limit reached (%2/%3)"]                                        = "Impossible de déployer %1 : limite du système AA atteinte (%2/%3)"
ctld.i18n["fr"]["Cannot repair %1. No damaged %1 within %2m"]                                               = "Impossible de réparer %1. Aucun %1 endommagé à moins de %2 m"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-30
-- STALE: ctld.i18n["fr"]["%1 setting(s) absent from the mission config — CTLD default used: %2"] = "%1 réglage(s) absent(s) de la config de la mission — valeur par défaut CTLD utilisée : %2"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-30

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-30
ctld.i18n["fr"]["specificParams is ignored on crates (%1) — drone orbit altitude, radii and speed now come from the JTAC_drone* settings"] = "specificParams est ignoré sur les caisses (%1) — l'altitude, les rayons et la vitesse d'orbite des drones viennent désormais des réglages JTAC_drone*"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-01
ctld.i18n["fr"]["dropOffZones is not read by CTLD 2 — declare each AI drop-off point as an aiZones entry with isDropoff: true"] = "dropOffZones n'est pas lu par CTLD 2 — déclarez chaque point de dépose IA comme une entrée aiZones avec isDropoff: true"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-01
ctld.i18n["fr"]["  AIZ[%1] ERROR '%2': name already taken by zone '%3' — entry ignored"] = "  AIZ[%1] ERREUR '%2' : nom déjà pris par la zone '%3' — entrée ignorée"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-09
ctld.i18n["fr"]["%1 (%2 troops, %3m)"] = "%1 (%2 soldats, %3 m)"
ctld.i18n["fr"]["Extract: %1 (%2 troops)"] = "Extraire : %1 (%2 soldats)"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-10
ctld.i18n["fr"]["Air Defense (AA)"] = "Défense aérienne (AA)"
ctld.i18n["fr"]["Aircraft"] = "Aéronefs"
ctld.i18n["fr"]["BUK - All crates"] = "BUK - Toutes les caisses"
ctld.i18n["fr"]["BUK CC Radar"] = "BUK - Radar de contrôle"
ctld.i18n["fr"]["BUK Launcher"] = "BUK - Lanceur"
ctld.i18n["fr"]["BUK Repair"] = "BUK - Réparation"
ctld.i18n["fr"]["BUK Search Radar"] = "BUK - Radar de recherche"
ctld.i18n["fr"]["Cannot build %1\n%2\n\nOr the crates are not close enough together"] = "Impossible de construire %1\n%2\n\nOu les caisses ne sont pas assez proches les unes des autres"
ctld.i18n["fr"]["Drop Blue Smoke"] = "Déposer Fumi Bleu"
ctld.i18n["fr"]["Drop Crate(s)"] = "Décharger caisse(s)"
ctld.i18n["fr"]["Drop Green Smoke"] = "Déposer Fumi Vert"
ctld.i18n["fr"]["Drop Orange Smoke"] = "Déposer Fumi Orange"
ctld.i18n["fr"]["Drop Red Smoke"] = "Déposer Fumi Rouge"
ctld.i18n["fr"]["FARP / FOB"] = "FARP / FOB"
ctld.i18n["fr"]["Ground Vehicles"] = "Véhicules terrestres"
ctld.i18n["fr"]["HAWK - All crates"] = "HAWK - Toutes les caisses"
ctld.i18n["fr"]["HAWK CWAR"] = "HAWK - CWAR"
ctld.i18n["fr"]["HAWK Launcher"] = "HAWK - Lanceur"
ctld.i18n["fr"]["HAWK PCP"] = "HAWK - PCP"
ctld.i18n["fr"]["HAWK Repair"] = "HAWK - Réparation"
ctld.i18n["fr"]["HAWK Search Radar"] = "HAWK - Radar de recherche"
ctld.i18n["fr"]["HAWK Track Radar"] = "HAWK - Radar de poursuite"
ctld.i18n["fr"]["Helicopters"] = "Hélicoptères"
ctld.i18n["fr"]["Infantry"] = "Infanterie"
ctld.i18n["fr"]["JTAC Status"] = "Statut JTAC"
ctld.i18n["fr"]["KUB - All crates"] = "KUB - Toutes les caisses"
ctld.i18n["fr"]["KUB Launcher"] = "KUB - Lanceur"
ctld.i18n["fr"]["KUB Radar"] = "KUB - Radar"
ctld.i18n["fr"]["KUB Repair"] = "KUB - Réparation"
ctld.i18n["fr"]["Load "] = "Charger "
ctld.i18n["fr"]["Load / Extract Vehicles"] = "Charger / décharger véhicules"
ctld.i18n["fr"]["Missing %1\n"] = "%1 manquant\n"
ctld.i18n["fr"]["NASAMS - All crates"] = "NASAMS - Toutes les caisses"
ctld.i18n["fr"]["NASAMS Command Post"] = "NASAMS - Poste de commandement"
ctld.i18n["fr"]["NASAMS Launcher 120C"] = "NASAMS - Lanceur 120C"
ctld.i18n["fr"]["NASAMS Repair"] = "NASAMS - Réparation"
ctld.i18n["fr"]["NASAMS Search/Track Radar"] = "NASAMS - Radar recherche/poursuite"
ctld.i18n["fr"]["No extractable troops nearby!"] = "Aucune troupe extractible à proximité !"
ctld.i18n["fr"]["Out of parts for AA Systems. Current limit is %1\n"] = "Plus de pièces pour les systèmes AA. La limite actuelle est de %1\n"
ctld.i18n["fr"]["Patriot - All crates"] = "Patriot - Toutes les caisses"
ctld.i18n["fr"]["Patriot AMG (optional)"] = "Patriot - AMG (optionnel)"
ctld.i18n["fr"]["Patriot ECS"] = "Patriot - ECS"
ctld.i18n["fr"]["Patriot Launcher"] = "Patriot - Lanceur"
ctld.i18n["fr"]["Patriot Radar"] = "Patriot - Radar"
ctld.i18n["fr"]["Patriot Repair"] = "Patriot - Réparation"
ctld.i18n["fr"]["S-300 - All crates"] = "S-300 - Toutes les caisses"
ctld.i18n["fr"]["S-300 Grumble Big Bird SR"] = "S-300 Grumble Big Bird SR"
ctld.i18n["fr"]["S-300 Grumble C2"] = "S-300 Grumble C2"
ctld.i18n["fr"]["S-300 Grumble Clam Shell SR"] = "S-300 Grumble Clam Shell SR"
ctld.i18n["fr"]["S-300 Grumble Flap Lid-A TR"] = "S-300 Grumble Flap Lid-A TR"
ctld.i18n["fr"]["S-300 Grumble TEL C"] = "S-300 Grumble TEL C"
ctld.i18n["fr"]["S-300 Repair"] = "S-300 - Réparation"
ctld.i18n["fr"]["Ships"] = "Navires"
ctld.i18n["fr"]["Unload Vehicles"] = "Décharger Vehicles"

--- Keys added by generate_i18n_dicts.ps1 on 2026-09-23
ctld.i18n["fr"]["  EXZ '%1': %2 — entry ignored"] = "  EXZ '%1' : %2 — entrée ignorée"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-01
ctld.i18n["fr"]["%1 setting(s) absent from the mission config (version %2, CTLD catalogue %3) — CTLD default used: %4"] = "%1 réglage(s) absent(s) de la config de la mission (version %2, catalogue CTLD %3) — valeur par défaut CTLD utilisée : %4"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["fr"]["Parachute drop failed: troops lost."] = "Échec du largage en parachute : troupes perdues."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["fr"]["[CTLD] Crate falling (DCS native parachute): %1"] = "[CTLD] Caisse en chute (parachute natif DCS) : %1"
ctld.i18n["fr"]["[CTLD] Crate loaded (DCS native): %1"] = "[CTLD] Caisse chargée (natif DCS) : %1"
ctld.i18n["fr"]["[CTLD] Crate loaded (parachute-ready): %1"] = "[CTLD] Caisse chargée (prête pour le parachutage) : %1"
ctld.i18n["fr"]["[CTLD] Crate unloaded (DCS native): %1"] = "[CTLD] Caisse déchargée (natif DCS) : %1"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["fr"]["Request failed: the equipment could not be brought out."] = "Échec de la demande : l'équipement n'a pas pu être sorti."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
-- STALE: ctld.i18n["fr"]["Crate loaded. Open the doors before takeoff to fit it with a parachute."] = "Caisse chargée. Ouvrez les portes avant le décollage pour y ajouter un parachute."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["fr"]["Crate loaded. To fit it with a parachute: open the doors, then use F10 > CTLD > %1 > %2."] = "Caisse chargée. Pour y ajouter un parachute : ouvrez les portes, puis F10 > CTLD > %1 > %2."
ctld.i18n["fr"]["Fit parachute"] = "Ajouter le parachute"
ctld.i18n["fr"]["The cargo bay doors are closed: open them, then use Fit parachute again."] = "Les portes de soute sont fermées : ouvrez-les, puis utilisez de nouveau Ajouter le parachute."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-09
ctld.i18n["fr"]["Unpack failed: the equipment could not be created."] = "Échec du déballage : l'équipement n'a pas pu être créé."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-20
-- STALE: ctld.i18n["fr"]["FARP packed: %1 of %2 crates created."] = "FARP remballé : %1 caisse(s) sur %2 créée(s)."
ctld.i18n["fr"]["Pack failed: the crates could not be created."] = "Remballage impossible : les caisses n'ont pas pu être créées."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-20
ctld.i18n["fr"]["%1, %2 new target, %3"] = "%1, nouvelle cible, %2 %3"
ctld.i18n["fr"]["%1, laser code changed to %2, now on %3 %4."] = "%1, code laser changé en %2, maintenant sur %3 %4."
ctld.i18n["fr"]["%1, laser code changed to %2."] = "%1, code laser changé en %2."
ctld.i18n["fr"]["%1, no targets in range."] = "%1, aucune cible à portée."
ctld.i18n["fr"]["%1, selected %2 %3"] = "%1, %2 %3, cible sélectionnée"
ctld.i18n["fr"]["%1, selected target destroyed."] = "%1, cible sélectionnée détruite."
ctld.i18n["fr"]["%1, selected target lost, temporarily lasing %2"] = "%1, cible sélectionnée perdue, désignation temporaire de %2"
ctld.i18n["fr"]["%1, selected target reacquired, %2"] = "%1, cible sélectionnée réacquise, %2"
ctld.i18n["fr"]["%1, target destroyed."] = "%1, cible détruite."
ctld.i18n["fr"]["%1, target lost."] = "%1, cible perdue."
ctld.i18n["fr"][". CODE: %1. POSITION: %2"] = ". CODE : %1. POSITION : %2"
ctld.i18n["fr"]["JTAC %1 KIA!"] = "JTAC %1 KIA !"
ctld.i18n["fr"]["lasing"] = "désigne"
ctld.i18n["fr"]["standing by on"] = "en attente sur"
ctld.i18n["fr"]["unknown"] = "inconnu"
ctld.i18n["fr"]["UNKNOWN"] = "INCONNU"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["fr"]["%1 is next to you: load it into your hold."] = "%1 est à côté de vous : chargez-la en soute."
ctld.i18n["fr"]["%1 kg of fuel"] = "%1 kg de carburant"
ctld.i18n["fr"]["Deploy the Fat Cow FARP"] = "Déployer la FARP Fat Cow"
ctld.i18n["fr"]["Deploying the Fat Cow FARP..."] = "Déploiement de la FARP Fat Cow..."
ctld.i18n["fr"]["Fat Cow"] = "Fat Cow"
ctld.i18n["fr"]["Fat Cow FARP open: %1"] = "FARP Fat Cow ouverte : %1"
-- STALE: ctld.i18n["fr"]["Fat Cow FARP packed: %1 left."] = "FARP Fat Cow repliée : il reste %1."
ctld.i18n["fr"]["Fat Cow fuel tank (800 gal)"] = "Réservoir Fat Cow (800 gal)"
ctld.i18n["fr"]["Fat Cow stock"] = "Stock de la Fat Cow"
ctld.i18n["fr"]["Fat Cow stock: %1"] = "Stock de la Fat Cow : %1"
ctld.i18n["fr"]["Land to deploy the Fat Cow FARP."] = "Posez-vous pour déployer la FARP Fat Cow."
ctld.i18n["fr"]["No Fat Cow crate on board: load a fuel tank or an ammo crate first."] = "Aucune caisse Fat Cow à bord : chargez d'abord un réservoir ou une caisse de munitions."
-- STALE: ctld.i18n["fr"]["No Fat Cow FARP deployed."] = "Aucune FARP Fat Cow déployée."
ctld.i18n["fr"]["Pack the Fat Cow FARP"] = "Replier la FARP Fat Cow"
ctld.i18n["fr"]["Request a Fat Cow"] = "Demander une Fat Cow"
ctld.i18n["fr"]["The Fat Cow could not be brought in."] = "La Fat Cow n'a pas pu être amenée."
ctld.i18n["fr"]["The Fat Cow crates on board are empty."] = "Les caisses Fat Cow à bord sont vides."
ctld.i18n["fr"]["The Fat Cow FARP could not be deployed."] = "La FARP Fat Cow n'a pas pu être déployée."
ctld.i18n["fr"]["The Fat Cow FARP is already deployed."] = "La FARP Fat Cow est déjà déployée."
ctld.i18n["fr"]["Your flight already has a Fat Cow."] = "Votre patrouille a déjà une Fat Cow."
ctld.i18n["fr"]["Your flight has no Fat Cow."] = "Votre patrouille n'a pas de Fat Cow."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["fr"]["%1 Fat Cow crate(s) unloaded."] = "%1 caisse(s) Fat Cow déchargée(s)."
ctld.i18n["fr"]["FARP status"] = "Statut FARP"
ctld.i18n["fr"]["Fat Cow FARP %1 m away: %2"] = "FARP Fat Cow à %1 m : %2"
ctld.i18n["fr"]["Fat Cow holding over your position."] = "Fat Cow en orbite au-dessus de ta position."
ctld.i18n["fr"]["Fat Cow joining your flight."] = "Fat Cow rejoint ta patrouille."
ctld.i18n["fr"]["Fat Cow landing next to you: FARP open %1 s after touchdown."] = "Fat Cow se pose à côté de toi : FARP ouverte %1 s après le poser."
ctld.i18n["fr"]["Fat Cow on its way from %1: %2 km, joining in about %3 min. Land here, Take off, Hold here and Join us command it."] = "Fat Cow en route depuis %1 : %2 km, rejointe dans environ %3 min. Atterris ici, Redécolle, Reste ici et Rejoins-nous la commandent."
ctld.i18n["fr"]["Fat Cow status"] = "Statut Fat Cow"
ctld.i18n["fr"]["Fat Cow taking off: it orbits where it stands."] = "Fat Cow décolle : elle tourne sur place."
ctld.i18n["fr"]["Fat Cow: %1, %2 km at %3°."] = "Fat Cow : %1, %2 km au %3°."
ctld.i18n["fr"]["Hold here"] = "Reste ici en orbite"
ctld.i18n["fr"]["Join us"] = "Rejoins-nous"
ctld.i18n["fr"]["Joining in about %1 min."] = "Rejointe dans environ %1 min."
ctld.i18n["fr"]["Land here"] = "Atterris ici"
-- STALE: ctld.i18n["fr"]["Loaded into your hold: %1"] = "Chargé en soute : %1"
ctld.i18n["fr"]["No Fat Cow FARP within %1 km."] = "Aucune FARP Fat Cow à moins de %1 km."
ctld.i18n["fr"]["No friendly logistic zone to send a Fat Cow from."] = "Aucune zone logistique amie d'où envoyer une Fat Cow."
-- STALE: ctld.i18n["fr"]["Not enough room: %1 crate(s) on board, %2 more needed, %3 at most."] = "Pas assez de place : %1 caisse(s) à bord, %2 de plus demandées, %3 au maximum."
ctld.i18n["fr"]["Stock: %1"] = "Stock : %1"
ctld.i18n["fr"]["Take off"] = "Redécolle"
ctld.i18n["fr"]["The Fat Cow is already on the ground."] = "La Fat Cow est déjà au sol."
ctld.i18n["fr"]["This loadout cannot be loaded."] = "Ce lot ne peut pas être chargé."
ctld.i18n["fr"]["Unload the Fat Cow crates"] = "Décharger les caisses Fat Cow"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["fr"]["FARP open"] = "FARP ouverte"
ctld.i18n["fr"]["following your flight"] = "suit ta patrouille"
ctld.i18n["fr"]["going home"] = "rentre"
ctld.i18n["fr"]["holding"] = "en orbite"
ctld.i18n["fr"]["landing"] = "se pose"
ctld.i18n["fr"]["on the ground"] = "au sol"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["fr"]["Fat Cow RTB."] = "Fat Cow rentre à la base."
ctld.i18n["fr"]["RTB"] = "Rentre à la base"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-27
ctld.i18n["fr"]["30 mm rounds"] = "obus de 30 mm"
ctld.i18n["fr"]["40 Hellfires (25 laser, 15 radar), 2400 rounds"] = "40 Hellfire (25 laser, 15 radar), 2400 obus"
ctld.i18n["fr"]["40 laser Hellfires, 2400 rounds"] = "40 Hellfire laser, 2400 obus"
ctld.i18n["fr"]["60 Hellfires (38 laser, 22 radar), 1200 rounds"] = "60 Hellfire (38 laser, 22 radar), 1200 obus"
ctld.i18n["fr"]["60 laser Hellfires, 1200 rounds"] = "60 Hellfire laser, 1200 obus"
ctld.i18n["fr"]["Fat Cow 30 mm (x1200)"] = "Fat Cow 30 mm (x1200)"
ctld.i18n["fr"]["Fat Cow laser Hellfires (x20)"] = "Hellfire laser Fat Cow (x20)"
ctld.i18n["fr"]["Fat Cow radar Hellfires (x20)"] = "Hellfire radar Fat Cow (x20)"
ctld.i18n["fr"]["laser Hellfire"] = "Hellfire laser"
ctld.i18n["fr"]["Load"] = "Charger"
ctld.i18n["fr"]["radar Hellfire"] = "Hellfire radar"
ctld.i18n["fr"]["Request a crate"] = "Demander une caisse"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-27
ctld.i18n["fr"]["20 Hellfires (12 laser, 8 radar), 20 Vikhr, 1200 + 460 rounds"] = "20 Hellfire (12 laser, 8 radar), 20 Vikhr, 1200 + 460 obus"
ctld.i18n["fr"]["20 laser Hellfires, 16 Ataka, 1200 + 500 rounds"] = "20 Hellfire laser, 16 Ataka, 1200 + 500 obus"
ctld.i18n["fr"]["2A42 AP rounds"] = "obus perforants de 2A42"
ctld.i18n["fr"]["2A42 HE rounds"] = "obus explosifs de 2A42"
ctld.i18n["fr"]["32 Ataka, 500 rounds (Mi-24P)"] = "32 Ataka, 500 obus (Mi-24P)"
ctld.i18n["fr"]["32 Shturm, 500 rounds (Mi-24P)"] = "32 Shturm, 500 obus (Mi-24P)"
ctld.i18n["fr"]["40 Vikhr, 920 rounds (Ka-50)"] = "40 Vikhr, 920 obus (Ka-50)"
ctld.i18n["fr"]["60 Vikhr, 460 rounds (Ka-50)"] = "60 Vikhr, 460 obus (Ka-50)"
ctld.i18n["fr"]["Ataka"] = "Ataka"
ctld.i18n["fr"]["Fat Cow 2A42 AP (x460)"] = "2A42 perforants Fat Cow (x460)"
ctld.i18n["fr"]["Fat Cow 2A42 HE (x460)"] = "2A42 explosifs Fat Cow (x460)"
ctld.i18n["fr"]["Fat Cow Ataka (x16)"] = "Ataka Fat Cow (x16)"
ctld.i18n["fr"]["Fat Cow GSh-30 (x500)"] = "GSh-30 Fat Cow (x500)"
ctld.i18n["fr"]["Fat Cow Shturm (x16)"] = "Shturm Fat Cow (x16)"
ctld.i18n["fr"]["Fat Cow Vikhr (x20)"] = "Vikhr Fat Cow (x20)"
ctld.i18n["fr"]["GSh-30 rounds"] = "obus de GSh-30"
ctld.i18n["fr"]["Mixed"] = "Mixtes"
ctld.i18n["fr"]["Russian"] = "Russes"
ctld.i18n["fr"]["Shturm"] = "Shturm"
ctld.i18n["fr"]["Vikhr"] = "Vikhr"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-30
-- STALE: ctld.i18n["fr"]["A Fat Cow lost its flight and is going home to %1: %2 km at %3° from you, with %4. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Une Fat Cow a perdu sa patrouille et rentre à %1 : %2 km au %3° de vous, avec %4. F10 CTLD > Fat Cow > Reprendre une Fat Cow pour qu'elle vous rejoigne."
-- STALE: ctld.i18n["fr"]["A Fat Cow lost its flight and is going home: %1 km at %2° from you, with %3. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Une Fat Cow a perdu sa patrouille et rentre à sa base : %1 km au %2° de vous, avec %3. F10 CTLD > Fat Cow > Reprendre une Fat Cow pour qu'elle vous rejoigne."
ctld.i18n["fr"]["Fat Cow joining your flight: %1 km, in about %2 min, with %3."] = "Fat Cow en route vers votre patrouille : %1 km, environ %2 min, avec %3."
ctld.i18n["fr"]["Take over a Fat Cow"] = "Reprendre une Fat Cow"
-- STALE: ctld.i18n["fr"]["Fat Cow %1 km away, going home"] = "Fat Cow à %1 km, rentre à sa base"
-- STALE: ctld.i18n["fr"]["Fat Cow %1 km away, going home to %2"] = "Fat Cow à %1 km, rentre à %2"
ctld.i18n["fr"]["This Fat Cow is no longer available."] = "Cette Fat Cow n'est plus disponible."
-- STALE: ctld.i18n["fr"]["A Fat Cow was released and waits for a flight: %1 km at %2° from you, with %3. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Une Fat Cow a été libérée et attend une patrouille : %1 km au %2° de vous, avec %3. F10 CTLD > Fat Cow > Reprendre une Fat Cow pour qu'elle vous rejoigne."
-- STALE: ctld.i18n["fr"]["Fat Cow %1 km away, waiting"] = "Fat Cow à %1 km, en attente"
ctld.i18n["fr"]["Fat Cow released: it stays where it is, for another flight to take over."] = "Fat Cow libérée : elle reste où elle est, une autre patrouille peut la reprendre."
ctld.i18n["fr"]["Release the Fat Cow"] = "Libérer la Fat Cow"

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-04
ctld.i18n["fr"]["Fat Cow FARP packed, set down next to you: %1"] = "FARP Fat Cow repliée, posée à côté de vous : %1"
ctld.i18n["fr"]["Land to pack the Fat Cow FARP."] = "Posez-vous pour replier la FARP Fat Cow."
ctld.i18n["fr"]["No Fat Cow FARP within %1 m."] = "Aucune FARP Fat Cow à moins de %1 m."
ctld.i18n["fr"]["Set down next to you, to load into your hold: %1"] = "Posé à côté de vous, à charger en soute : %1"
ctld.i18n["fr"]["The Fat Cow FARP stays open (%1 on the F10 map): %2. Land within %3 m of it to pack it."] = "La FARP Fat Cow reste ouverte (%1 sur la carte F10) : %2. Posez-vous à moins de %3 m pour la replier."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-04
ctld.i18n["fr"]["Hand the Fat Cow crates over to CTLD first: open the doors, then F10 > CTLD > %1 > %2."] = "Confiez d'abord les caisses Fat Cow à CTLD : ouvrez les portes, puis F10 > CTLD > %1 > %2."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["fr"]["minimumDeployDistance is not read by CTLD 2 — set forbidUnpackInLogisticZone: true to refuse unpacking crates inside a logistic zone"] = "minimumDeployDistance n'est pas lu par CTLD 2 — mettez forbidUnpackInLogisticZone: true pour refuser le déballage des caisses dans une zone logistique"
ctld.i18n["fr"]["You can't unpack that here! Take it to where it's needed!"] = "Vous ne pouvez déballer ça ici ! Emmenez-le là où vous en avez besoin !"

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["fr"]["Fat Cow #%1 lost its flight and is going home to %2: %3 km at %4° from you, with %5. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "La Fat Cow #%1 a perdu sa patrouille et rentre à %2 : %3 km au %4° de vous, avec %5. F10 CTLD > Fat Cow > Reprendre une Fat Cow pour qu'elle vous rejoigne."
ctld.i18n["fr"]["Fat Cow #%1 lost its flight and is going home: %2 km at %3° from you, with %4. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "La Fat Cow #%1 a perdu sa patrouille et rentre à sa base : %2 km au %3° de vous, avec %4. F10 CTLD > Fat Cow > Reprendre une Fat Cow pour qu'elle vous rejoigne."
ctld.i18n["fr"]["Fat Cow #%1 was released and waits for a flight: %2 km at %3° from you, with %4. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "La Fat Cow #%1 a été libérée et attend une patrouille : %2 km au %3° de vous, avec %4. F10 CTLD > Fat Cow > Reprendre une Fat Cow pour qu'elle vous rejoigne."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["fr"]["Fat Cow #%1 — going home"] = "Fat Cow #%1 — rentre à sa base"
ctld.i18n["fr"]["Fat Cow #%1 — going home to %2"] = "Fat Cow #%1 — rentre à %2"
ctld.i18n["fr"]["Fat Cow #%1 — waiting"] = "Fat Cow #%1 — en attente"

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["fr"]["The Fat Cow is empty: send it home with RTB."] = "La Fat Cow est vide : renvoyez-la avec « Rentre à la base »."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-24
ctld.i18n["fr"]["The Fat Cow is low on fuel and returns home."] = "La Fat Cow n'a presque plus de carburant et rentre à la base."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-01
ctld.i18n["fr"]["The FARP is still being laid out: try again in %1 s."] = "La FARP est encore en cours de mise en place : réessayez dans %1 s."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-07
ctld.i18n["fr"]["%1, target selected: %2."] = "%1, cible sélectionnée : %2."
ctld.i18n["fr"]["%1, target selection reset."] = "%1, sélection de cible réinitialisée."
ctld.i18n["fr"]["Refresh Target List"] = "Actualiser la liste des cibles"
ctld.i18n["fr"]["Reset TGT Selection"] = "Réinitialiser sélection TGT"
ctld.i18n["fr"]["Target Selection"] = "Sélection de cible"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-07
ctld.i18n["fr"]["%1 is down."] = "%1 est hors service."
ctld.i18n["fr"]["%1, available on %2 %3."] = "%1, disponible sur %2 %3."
ctld.i18n["fr"]["CODE: %1"] = "CODE : %1"
ctld.i18n["fr"]["Laser code %1."] = "Code laser %1."
ctld.i18n["fr"]["Laser off (standby)."] = "Laser coupé (veille)."
ctld.i18n["fr"]["No target, searching."] = "Pas de cible, recherche en cours."
ctld.i18n["fr"]["POSITION: %1"] = "POSITION : %1"
ctld.i18n["fr"]["Target: %1 (selected)."] = "Cible : %1 (sélectionnée)."
ctld.i18n["fr"]["Target: %1."] = "Cible : %1."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-26
ctld.i18n["fr"]["Main defence axis: %1° magnetic"] = "Axe de défense principal : %1° magnétique"
ctld.i18n["fr"]["Main defence axis: %1° (map north)"] = "Axe de défense principal : %1° (nord de la carte)"
ctld.i18n["fr"]["  AIZ[%1] WARN '%2': invalid aaAxis '%3' (expected 0-360) — the transport's heading is used"] = "  AIZ[%1] WARN '%2' : aaAxis '%3' invalide (attendu 0-360) — le cap du transport est utilisé"
ctld.i18n["fr"]["S-300 Grumble TEL D"] = "S-300 Grumble TEL D"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-26
ctld.i18n["fr"]["%1 is not available in this mission."] = "%1 n'est pas disponible dans cette mission."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-29
ctld.i18n["fr"]["%1 Fat Cow crate(s) stay in your hold: DCS still holds them. Open the doors, then F10 > CTLD > %2 > %3."] = "%1 caisse(s) Fat Cow restent dans votre soute : DCS les retient encore. Ouvrez les portes, puis F10 > CTLD > %2 > %3."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-29
ctld.i18n["fr"]["AI %1 could not deliver %2: %3"] = "L'IA %1 n'a pas pu livrer %2 : %3"
ctld.i18n["fr"]["DCS refused to create it"] = "DCS a refusé de le créer"
ctld.i18n["fr"]["unknown vehicle type"] = "type de véhicule inconnu"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-29
ctld.i18n["fr"]["AA system limit reached"] = "limite de systèmes AA atteinte"
ctld.i18n["fr"]["system not active"] = "système non activé"
ctld.i18n["fr"]["unknown scene"] = "scène inconnue"
ctld.i18n["fr"]["unknown system"] = "système inconnu"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["fr"]["FOB construction started."] = "Construction du FOB démarrée."
ctld.i18n["fr"]["FOB established - logistics hub now active."] = "FOB établi — hub logistique opérationnel."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["fr"]["%1 [%2] → %3 (code %4)%5"] = "%1 [%2] → %3 (code %4)%5"
ctld.i18n["fr"]["%1 dropped blue smoke."] = "%1 a largué un fumigène bleu."
ctld.i18n["fr"]["%1 dropped green smoke."] = "%1 a largué un fumigène vert."
ctld.i18n["fr"]["%1 dropped orange smoke."] = "%1 a largué un fumigène orange."
ctld.i18n["fr"]["%1 dropped red smoke."] = "%1 a largué un fumigène rouge."
ctld.i18n["fr"]["[%1] %2 — %3 troops, %4 kg"] = "[%1] %2 — %3 soldats, %4 kg"
ctld.i18n["fr"]["Crates within %1m:"] = "Caisses dans un rayon de %1 m :"
ctld.i18n["fr"]["dropped [%1] %2."] = "[%1] débarqué %2."
ctld.i18n["fr"]["fast-roped [%1] %2."] = "[%1] descendu à la corde %2."
ctld.i18n["fr"]["idle"] = "en attente"
ctld.i18n["fr"]["in transit"] = "en transport"
ctld.i18n["fr"]["No crates within %1m"] = "Aucune caisse à moins de %1 m"
ctld.i18n["fr"]["No crates within %1m to load!"] = "Aucune caisse à moins de %1 m pour charger !"
ctld.i18n["fr"]["No crates within %1m."] = "Aucune caisse dans un rayon de %1 m."
ctld.i18n["fr"]["No free radio frequency for a new beacon."] = "Aucune fréquence radio libre pour une nouvelle balise."
ctld.i18n["fr"]["orbiting"] = "en orbite"
ctld.i18n["fr"]["TOTAL: %1 troops, %2 kg"] = "TOTAL : %1 soldats, %2 kg"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["fr"]["The Fat Cow your flight released has not been taken over yet."] = "La Fat Cow que votre patrouille a libérée n'a pas encore été reprise."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["fr"]["Vehicle returned to base: %1."] = "Véhicule rendu à la base : %1."
