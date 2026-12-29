# FIX-FOB-AND-ZONES - FOB construction and pickup zone stock

Status: implemented

Five defects found by the first full review of the mission script (#449, #450, #451, #458, #459).

Choices: a FOB under construction counts in the minimum distance, per side, until it is registered or 180 s have
passed; the start and the end of a construction are announced once, with the player's name; a FOB started from the menu
keeps its beacon when the aircraft is gone; the sixth field of a `troopZones` entry is the stock flag, `<name>_count`
otherwise. #458 (limit 0) is already fixed on develop (PR #443): only its documentation is left.

Out of scope: a beacon for the FOB built from parachuted crates (absent on purpose).
