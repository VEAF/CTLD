--[[
    CTLD — Korean dictionary
    Translation version: 1.8

    Translator: rising_star (original), Claude AI (RECON + new entries 2026-04-28)
    Note: weapon system proper nouns (BTR-D, BRDM-2, MLRS, etc.) are kept in their original form.
    To update: run tools/build/generate_i18n_dicts.ps1 after any ctld.tr() change.
]]
if not ctld then ctld = {} end
if not ctld.i18n then ctld.i18n = {} end

ctld.i18n["ko"] = {}
ctld.i18n["ko"].translation_version = "1.55"

--- groups names
ctld.i18n["ko"]["%1 has landed: assemble it from the Unpack menu."] = "%1 착지 완료: Unpack 메뉴에서 조립하십시오."
ctld.i18n["ko"]["Standard Group"] = "표준 그룹"
ctld.i18n["ko"]["Anti Air"] = "방공"
ctld.i18n["ko"]["Anti Tank"] = "대기갑"
ctld.i18n["ko"]["Mortar Squad"] = "박격포 분대"
ctld.i18n["ko"]["JTAC Group"] = "JTAC 그룹"
ctld.i18n["ko"]["Single JTAC"] = "싱글 JTAC"
ctld.i18n["ko"]["2x - Standard Groups"] = "표준 그룹 2x"
ctld.i18n["ko"]["2x - Anti Air"] = "방공 2x"
ctld.i18n["ko"]["2x - Anti Tank"] = "대기갑 2x"
ctld.i18n["ko"]["2x - Standard Groups + 2x Mortar"] = "표준 그룹 2x + 박격포 분대 2x"
ctld.i18n["ko"]["3x - Standard Groups"] = "표준 그룹 3x"
ctld.i18n["ko"]["3x - Anti Air"] = "방공 3x"
ctld.i18n["ko"]["3x - Anti Tank"] = "대기갑 3x"
ctld.i18n["ko"]["3x - Mortar Squad"] = "박격포 분대 3x"
ctld.i18n["ko"]["5x - Mortar Squad"] = "박격포 분대 5x"
-- STALE: ctld.i18n["ko"]["Mortar Squad Red"] = "레드 박격포 분대"

--- crates names
ctld.i18n["ko"]["Humvee - MG"] = "험비 - MG"
ctld.i18n["ko"]["Humvee - TOW"] = "험비 - TOW"
ctld.i18n["ko"]["Light Tank - MRAP"] = "경전차 - MRAP"
ctld.i18n["ko"]["Med Tank - LAV-25"] = "중형 전차 - LAV-25"
ctld.i18n["ko"]["Heavy Tank - Abrams"] = "M1 에이브럼스"
ctld.i18n["ko"]["BTR-D"] = "BTR-D"
ctld.i18n["ko"]["BRDM-2"] = "BRDM-2"
ctld.i18n["ko"]["Hummer - JTAC"] = "험머 - JTAC"
ctld.i18n["ko"]["M-818 Ammo Truck"] = "M-818 탄약 차량"
ctld.i18n["ko"]["M-978 Tanker"] = "M-978 연료 차량"
ctld.i18n["ko"]["SKP-11 - JTAC"] = "SKP-11 - JTAC"
ctld.i18n["ko"]["These troops cannot be disembarked."] = "이 병력은 하차할 수 없습니다."
ctld.i18n["ko"]["Ural-375 Ammo Truck"] = "Ural-375 탄약 차량"
ctld.i18n["ko"]["KAMAZ Ammo Truck"] = "KAMAZ 탄약 차량"
-- STALE: ctld.i18n["ko"]["KAMAZ Ammo Truck - All crates"] = "KAMAZ 탄약 차량 - 전체 화물"
ctld.i18n["ko"]["EWR Radar"] = "조기경보 레이더"
-- FOB Crate, FARP Alpha Crate, Countryside FARP Crate: declared in their respective scene files.
ctld.i18n["ko"]["You must be on the ground to deploy a FOB."] = "FOB를 배치하려면 착륙해야 합니다."
ctld.i18n["ko"]["FOB needs %1 crate(s) within %2 m - only %3 found."] = "FOB에는 %2m 이내에 %1개의 화물이 필요합니다 - %3개만 발견되었습니다."
ctld.i18n["ko"]["You can't deploy a FOB inside a logistic zone. Move out of it, at least %1 m away."] = "군수 구역 안에는 FOB를 배치할 수 없습니다. 구역을 벗어나 최소 %1m 이상 이동하세요."
ctld.i18n["ko"]["FOB deployment blocked: move at least %1 m away from any logistic zone or FOB under construction."] = "FOB 배치 차단: 모든 군수 구역 및 건설 중인 FOB에서 최소 %1m 이상 이동하세요."
ctld.i18n["ko"]["%1 started building a FOB (%2 crate(s)). Construction in progress."] = "%1이(가) FOB 건설을 시작했습니다 (%2개 화물). 건설 진행 중."
-- FOB established...: declared in CTLD_fobScene.lua.
ctld.i18n["ko"]["MQ-9 Repear - JTAC"] = "MQ-9 리퍼 - JTAC"
ctld.i18n["ko"]["RQ-1A Predator - JTAC"] = "RQ-1A 프레데터 - JTAC"
ctld.i18n["ko"]["MLRS"] = "MLRS"
ctld.i18n["ko"]["SpGH DANA"] = "DANA 자주곡사포"
ctld.i18n["ko"]["T155 Firtina"] = "T-155 프르트나"
ctld.i18n["ko"]["Howitzer"] = "곡사포"
ctld.i18n["ko"]["SPH 2S19 Msta"] = "2S19 므스타 자주곡사포"
ctld.i18n["ko"]["M1097 Avenger"] = "M1097 어벤저"
ctld.i18n["ko"]["M48 Chaparral"] = "M48 채퍼럴"
ctld.i18n["ko"]["Roland ADS"] = "롤랑 ADS"
ctld.i18n["ko"]["Gepard AAA"] = "게파트 자주대공포"
ctld.i18n["ko"]["LPWS C-RAM"] = "LPWS C-RAM"
ctld.i18n["ko"]["9K33 Osa"] = "9K33 오사"
ctld.i18n["ko"]["9P31 Strela-1"] = "9P31 스트렐라-1"
ctld.i18n["ko"]["9K35M Strela-10"] = "9K35M 스트렐라-10"
ctld.i18n["ko"]["9K331 Tor"] = "9K331 토르"
ctld.i18n["ko"]["2K22 Tunguska"] = "2K22 퉁구스카"
-- STALE: ctld.i18n["ko"]["Patriot ICC"] = "패트리어트 ICC"
-- STALE: ctld.i18n["ko"]["Patriot EPP"] = "패트리어트 EPP"

--- Radio Beacon messages
ctld.i18n["ko"]["No Radio Beacons within %1m."] = "%1m 내에 라디오 비콘 없음."
ctld.i18n["ko"]["Navigation beacon deployed - %1"] = "항법 비콘 배치됨 - %1"
ctld.i18n["ko"]["Radio beacon removed - %1"] = "라디오 비콘 제거됨 - %1"
ctld.i18n["ko"]["Radio Beacons:"] = "라디오 비콘:"
ctld.i18n["ko"]["No Active Radio Beacons"] = "활성화된 라디오 비콘 없음."
-- STALE: ctld.i18n["ko"]["Beacon layer enabled. %1 beacon(s)."] = "비콘 레이어 활성화. %1 개."
-- STALE: ctld.i18n["ko"]["Beacon layer disabled."] = "비콘 레이어 비활성화."
ctld.i18n["ko"]["CTLD"] = "CTLD"
ctld.i18n["ko"]["Radio Beacons"] = "라디오 비콘"
ctld.i18n["ko"]["Drop Beacon"] = "비콘 투하"
ctld.i18n["ko"]["Remove Closest Beacon"] = "가까운 비콘 제거"
ctld.i18n["ko"]["List Beacons"] = "비콘 목록"

--- F10 RECON menus
-- STALE: ctld.i18n["ko"]["activate"] = "활성화"
-- STALE: ctld.i18n["ko"]["deactivate"] = "비활성화"
ctld.i18n["ko"]["RECON"] = "정찰"
ctld.i18n["ko"]["RECON [Start]"] = "정찰 [시작]"
ctld.i18n["ko"]["RECON [Stop]"] = "정찰 [정지]"
-- STALE: ctld.i18n["ko"]["Scan Area"] = "구역 스캔"
-- STALE: ctld.i18n["ko"]["Hide All Targets"] = "모든 목표 숨기기"
-- STALE: ctld.i18n["ko"]["Toggle %s"] = "%s 전환"
-- STALE: ctld.i18n["ko"]["Auto-Refresh: [OFF]"] = "자동 갱신: [꺼짐]"
-- STALE: ctld.i18n["ko"]["Auto-Refresh: [ON]"] = "자동 갱신: [켜짐]"
ctld.i18n["ko"]["Altitude too low for recon scan (min %1 m)"] = "정찰 스캔 고도 부족 (최소 %1 m)"
-- STALE: ctld.i18n["ko"]["No recon layers enabled. Activate layers first."] = "활성화된 정찰 레이어 없음. 먼저 레이어를 활성화하세요."
ctld.i18n["ko"]["RECON started. Activate layers to see targets."]  = "정찰 시작됨. 목표물을 보려면 레이어를 활성화하세요."
ctld.i18n["ko"]["Recon stopped. %1 targets hidden."] = "정찰 중지. %1 목표 숨김."
-- STALE: ctld.i18n["ko"]["No active recon scan to hide."] = "숨길 활성 정찰 스캔 없음."
ctld.i18n["ko"]["No active recon scan. Use 'Scan Area' first."] = "활성 정찰 스캔 없음."
-- STALE: ctld.i18n["ko"]["Auto-refresh enabled. Targets update every %1 s."] = "자동 갱신 활성화. %1 초마다 목표 업데이트."
ctld.i18n["ko"]["Auto-refresh disabled. Current targets frozen on map."] = "자동 갱신 비활성화. 현재 목표 지도에 고정."
ctld.i18n["ko"]["Recon layer '%1': %2"] = "정찰 레이어 '%1': %2"
-- STALE: ctld.i18n["ko"]["Layers"] = "레이어"
-- STALE: ctld.i18n["ko"]["Show targets in LOS (refresh)"] = "시야 내 목표 표시 (갱신)"
-- STALE: ctld.i18n["ko"]["Hide targets in LOS"] = "시야 내 목표 숨기기"
-- STALE: ctld.i18n["ko"]["Scan targets in LOS"] = "시야 내 목표 스캔"
-- STALE: ctld.i18n["ko"]["START autoRefresh"] = "자동 갱신 시작"
-- STALE: ctld.i18n["ko"]["STOP autoRefresh"] = "자동 갱신 정지"
-- STALE: ctld.i18n["ko"]["START autoRefresh targets in LOS"] = "시야 내 목표 자동 갱신 시작"
-- STALE: ctld.i18n["ko"]["STOP autoRefresh targets in LOS"] = "시야 내 목표 자동 갱신 정지"

--- FOBs List menu
ctld.i18n["ko"]["FOBs List"] = "FOB 목록"
ctld.i18n["ko"]["List active FOBs"] = "활성 FOB 나열"
ctld.i18n["ko"]["No active FOBs."] = "활성 FOB 없음."
ctld.i18n["ko"]["FOB Positions:"] = "FOB 위치:"

--- "All crates" shortcuts
ctld.i18n["ko"]["→ Next Page"] = "→ 다음 페이지"
-- STALE: ctld.i18n["ko"]["2K22 Tunguska - All crates"] = "2K22 퉁구스카 - 전체 화물"
-- STALE: ctld.i18n["ko"]["9K33 Osa - All crates"] = "9K33 오사 - 전체 화물"
-- STALE: ctld.i18n["ko"]["9K331 Tor - All crates"] = "9K331 토르 - 전체 화물"
-- STALE: ctld.i18n["ko"]["9K35M Strela-10 - All crates"] = "9K35M 스트렐라-10 - 전체 화물"
-- STALE: ctld.i18n["ko"]["9P31 Strela-1 - All crates"] = "9P31 스트렐라-1 - 전체 화물"
-- STALE: ctld.i18n["ko"]["EWR Radar - All crates"] = "조기경보 레이더 - 전체 화물"
-- STALE: ctld.i18n["ko"]["Gepard AAA - All crates"] = "게파트 자주대공포 - 전체 화물"
-- STALE: ctld.i18n["ko"]["Heavy Tank - Abrams - All crates"] = "M1 에이브럼스 - 전체 화물"
-- STALE: ctld.i18n["ko"]["Howitzer - All crates"] = "곡사포 - 전체 화물"
-- STALE: ctld.i18n["ko"]["Hummer - JTAC - All crates"] = "험머 - JTAC - 전체 화물"
-- STALE: ctld.i18n["ko"]["Humvee - TOW - All crates"] = "험비 - TOW - 전체 화물"
-- STALE: ctld.i18n["ko"]["Light Tank - MRAP - All crates"] = "경전차 - MRAP - 전체 화물"
-- STALE: ctld.i18n["ko"]["LPWS C-RAM - All crates"] = "LPWS C-RAM - 전체 화물"
-- STALE: ctld.i18n["ko"]["M1097 Avenger - All crates"] = "M1097 어벤저 - 전체 화물"
-- STALE: ctld.i18n["ko"]["M48 Chaparral - All crates"] = "M48 채퍼럴 - 전체 화물"
-- STALE: ctld.i18n["ko"]["M-818 Ammo Truck - All crates"] = "M-818 탄약 차량 - 전체 화물"
-- STALE: ctld.i18n["ko"]["M-978 Tanker - All crates"] = "M-978 연료 차량 - 전체 화물"
-- STALE: ctld.i18n["ko"]["Med Tank - LAV-25 - All crates"] = "중형 전차 - LAV-25 - 전체 화물"
-- STALE: ctld.i18n["ko"]["MLRS - All crates"] = "MLRS - 전체 화물"
-- STALE: ctld.i18n["ko"]["Roland ADS - All crates"] = "롤랑 ADS - 전체 화물"
-- STALE: ctld.i18n["ko"]["SpGH DANA - All crates"] = "DANA 자주곡사포 - 전체 화물"
-- STALE: ctld.i18n["ko"]["SPH 2S19 Msta - All crates"] = "2S19 므스타 - 전체 화물"
-- STALE: ctld.i18n["ko"]["T155 Firtina - All crates"] = "T-155 프르트나 - 전체 화물"
-- STALE: ctld.i18n["ko"]["Ural-375 Ammo Truck - All crates"] = "Ural-375 탄약 차량 - 전체 화물"

--- Load Crate submenu
ctld.i18n["ko"]["Load Crate"] = "화물 적재"
ctld.i18n["ko"]["Land to load crates"] = "착륙 후 화물 적재 가능"
-- STALE: ctld.i18n["ko"]["No crates within 50m"] = "50m 내 화물 없음"
ctld.i18n["ko"]["You must land before you can load a crate!"] = "화물을 싣기 전에 먼저 착륙해야 합니다!"
ctld.i18n["ko"]["Maximum number of crates are on board!"] = "화물 적재 한도 초과! (%1/%2)"
-- STALE: ctld.i18n["ko"]["No crates within 50m to load!"] = "50m 내에 실을 화물이 없습니다!"
ctld.i18n["ko"]["Loaded %1 crate!"] = "%1 화물 적재 완료!"

--- Drop Crate(s)
ctld.i18n["ko"]["No crates on board to drop."] = "내릴 화물이 없습니다."
ctld.i18n["ko"]["You must land before dropping crates!"] = "화물을 내리기 전에 먼저 착륙해야 합니다!"
ctld.i18n["ko"]["%1 crate(s) dropped at your %2 o'clock"] = "%1개 화물이 %2시 방향에 내려졌습니다"

--- Unpack Crate submenu
ctld.i18n["ko"]["Unpack Crate"] = "화물 풀기"
ctld.i18n["ko"]["Land to unpack crates"] = "화물을 풀려면 착륙하세요"
ctld.i18n["ko"]["No complete crate sets nearby"] = "근처에 완전한 화물 세트 없음"
-- Build FOB: declared in CTLD_fobScene.lua.
-- Deploy FARP Alpha, --- FARP Dynamic Deployment...: declared in CTLD_farpAlphaScene.lua.
-- Deploy Countryside FARP, --- Countryside FARP Deployment...: declared in CTLD_countrysideFarpScene.lua.
-- STALE: ctld.i18n["ko"]["You must be on the ground to deploy a FARP."] = "FARP를 배치하려면 착륙해야 합니다."
ctld.i18n["ko"]["You must land before unpacking crates!"] = "화물을 풀기 전에 먼저 착륙해야 합니다!"
ctld.i18n["ko"]["Not enough crates nearby to unpack!"] = "풀기에 충분한 화물이 근처에 없습니다!"
ctld.i18n["ko"]["%1 unpacked successfully!"] = "%1 풀기 완료!"

--- Pack Vehicle submenu
-- STALE: ctld.i18n["ko"]["Land to pack vehicles"] = "차량을 포장하려면 착륙하세요"
-- STALE: ctld.i18n["ko"]["No packable vehicles nearby"] = "근처에 포장 가능한 차량 없음"
ctld.i18n["ko"]["Vehicle no longer exists."] = "차량이 더 이상 존재하지 않습니다."
ctld.i18n["ko"]["Cannot pack this vehicle type."] = "이 유형의 차량은 포장할 수 없습니다."

--- Load / Unload Vehicle submenu (GAP-1)
ctld.i18n["ko"]["Land to load vehicles"] = "차량을 탑재하려면 착륙하세요"
ctld.i18n["ko"]["No vehicles nearby"] = "근처에 차량 없음"
ctld.i18n["ko"]["Vehicle no longer available."] = "차량을 더 이상 사용할 수 없습니다."
ctld.i18n["ko"]["Land to unload vehicles"] = "차량을 하역하려면 착륙하세요"
ctld.i18n["ko"]["No vehicle loaded."] = "탑재된 차량이 없습니다."
ctld.i18n["ko"]["Vehicle loaded: %1."] = "차량 탑재 완료: %1."
ctld.i18n["ko"]["Vehicle unloaded: %1."] = "차량 하역 완료: %1."
ctld.i18n["ko"]["Vehicle no longer loaded."] = "차량이 더 이상 탑재되어 있지 않습니다."
ctld.i18n["ko"]["Cannot load more vehicles (%1/%2)."] = "차량을 더 이상 탑재할 수 없습니다 (%1/%2)."

--- List Nearby Crates
ctld.i18n["ko"]["List Nearby Crates"] = "근처 화물 목록"
-- STALE: ctld.i18n["ko"]["No crates within 300m."] = "300m 이내에 화물 없음."
-- STALE: ctld.i18n["ko"]["Crates within 300m:"] = "300m 이내 화물:"
ctld.i18n["ko"]["  %1: %2/%3 — READY"] = "  %1: %2/%3 — 준비됨"
ctld.i18n["ko"]["  %1: %2/%3 — incomplete"] = "  %1: %2/%3 — 불완전"

--- Check Cargo summary
ctld.i18n["ko"]["No cargo on board."] = "탑재 화물 없음."
ctld.i18n["ko"]["%1: %2 crate(s) onboard (%3 kg)"] = "%1: %2개 크레이트 탑재 중 (%3 kg)"
ctld.i18n["ko"]["%1 troop(s) onboard (%2 kg)"] = "%1명 병사 탑재 중 (%2 kg)"
ctld.i18n["ko"]["%1: %2 vehicle(s) onboard"] = "%1: %2대 차량 탑재 중"
ctld.i18n["ko"]["Total cargo weight: %1 kg"] = "총 화물 무게: %1 kg"

--- Request JTAC Equipment menu
ctld.i18n["ko"]["Request JTAC Equipment"] = "JTAC 장비 요청"
-- STALE: ctld.i18n["ko"]["You must be landed to request JTAC equipment."] = "JTAC 장비를 요청하려면 착륙해야 합니다."
ctld.i18n["ko"]["You are not close enough to friendly logistics."] = "아군 군수 시설에서 충분히 가깝지 않습니다."
ctld.i18n["ko"]["%1 is ready for pickup."] = "%1 픽업 준비 완료."
ctld.i18n["ko"]["JTAC limit reached for your coalition."] = "연합 JTAC 한도에 도달했습니다."

--- Request Equipment spawn messages
ctld.i18n["ko"]["Land near logistics to request equipment"] = "장비 요청을 위해 군수 근처에 착륙하세요"
ctld.i18n["ko"]["No logistics in range"] = "범위 내 군수 없음"
ctld.i18n["ko"]["All crates"] = "전체 화물"
ctld.i18n["ko"]["You must be landed to request a crate."] = "화물을 요청하기 전에 먼저 착륙해야 합니다!"
ctld.i18n["ko"]["You are not close enough to friendly logistics to get a crate!"] = "아군 보급계가 화물을 싣기에 충분한 거리에 있지 않습니다!"
ctld.i18n["ko"]["A %1 crate weighing %2 kg has been brought out and is at your %3 o'clock "] = "%2 KG의 %1 화물이 %3 시 방향에 있습니다."
ctld.i18n["ko"]["%1 crates have been brought out at your %2 o'clock"] = "%1개의 화물이 %2시 방향에 배치되었습니다"

--- Feature H — Smoke auto-resume toggle
ctld.i18n["ko"]["Smoke Auto-Resume [activate]"]   = "연막 자동재개 [활성화]"
ctld.i18n["ko"]["Smoke Auto-Resume [deactivate]"] = "연막 자동재개 [비활성화]"
-- STALE: ctld.i18n["ko"]["Smoke auto-resume ON (%1s interval)"]  = "연막 자동재개 ON (%1초 간격)"
-- STALE: ctld.i18n["ko"]["Smoke auto-resume OFF"]                = "연막 자동재개 OFF"

--- JTAC toggles
ctld.i18n["ko"]["Lasing [activate]"]                          = "레이저 [활성화]"
ctld.i18n["ko"]["Lasing [deactivate]"]                        = "레이저 [비활성화]"
ctld.i18n["ko"]["Spot Corrections [activate]"]                = "스팟 보정 [활성화]"
ctld.i18n["ko"]["Spot Corrections [deactivate]"]              = "스팟 보정 [비활성화]"
ctld.i18n["ko"]["Lasing activated: %1"]                       = "레이저 활성화: %1"
ctld.i18n["ko"]["Lasing deactivated (standby): %1"]           = "레이저 비활성화 (대기): %1"
ctld.i18n["ko"]["Spot corrections activated: %1"]             = "스팟 보정 활성화: %1"
ctld.i18n["ko"]["Spot corrections deactivated: %1"]           = "스팟 보정 비활성화: %1"
ctld.i18n["ko"]["JTAC not found."]                            = "JTAC를 찾을 수 없습니다."

--- Troop parachute
ctld.i18n["ko"]["Altitude too low for parachute drop. Minimum: %1m AGL (current: %2m AGL)"] = "낙하산 투하 고도 부족. 최소: %1m AGL (현재: %2m AGL)"
ctld.i18n["ko"]["Parachuting %1 (%2 troops) — landing in ~%3s"] = "%1 낙하산 강하 (%2명) — 약 %3초 후 착지"
ctld.i18n["ko"]["Parachuting vehicle %1 — landing in ~%2s"]    = "차량 %1 낙하산 투하 — 약 %2초 후 착지"
ctld.i18n["ko"]["Parachuting %1 crate(s) — landing in ~%2s"]  = "박스 %1개 낙하산 투하 — 약 %2초 후 착지"

--- Multi-group transport menus
-- STALE: ctld.i18n["ko"]["Unload Troops"]                              = "병력 하차"
-- STALE: ctld.i18n["ko"]["Unload All"]                                 = "전체 하차"
ctld.i18n["ko"]["Parachute All"]                              = "전체 낙하산 투하"
ctld.i18n["ko"]["Check Cargo"]                                = "화물 확인"
ctld.i18n["ko"]["Disembark Troops"]                           = "병력 하차"
ctld.i18n["ko"]["Disembark All"]                              = "전체 하차"
ctld.i18n["ko"]["Embark / Extract Troops"]                    = "병력 탑승 / 추출"
ctld.i18n["ko"]["Extract from field"]                         = "현장에서 추출"
-- STALE: ctld.i18n["ko"]["Extract: %1"]                                = "추출: %1"
ctld.i18n["ko"]["No troops onboard."]                         = "탑승 병력 없음."
ctld.i18n["ko"]["Transport weight limit exceeded (%1 kg max)."] = "수송 중량 한계 초과 (최대 %1 kg)."
ctld.i18n["ko"]["Vehicle ready for loading"]                    = "%1이(가) 적재 준비되었습니다."
ctld.i18n["ko"]["AI %1 picked up troops: %2 (%3)"]             = "AI %1이(가) 병력을 탑승시켰습니다: %2 (%3명)"
ctld.i18n["ko"]["AI %1 dropped troops: %2 (%3)"]               = "AI %1이(가) 병력을 하차시켰습니다: %2 (%3명)"
ctld.i18n["ko"]["AI %1 loaded: %2"]                    = "AI %1이(가) 차량을 적재했습니다: %2"
ctld.i18n["ko"]["AI %1 unloaded: %2"]                  = "AI %1이(가) 차량을 하역했습니다: %2"
ctld.i18n["ko"]["AI %1 delivered: %2"]                 = "AI %1이(가) 차량을 인도했습니다: %2"

--- Pack Equipt submenu (통합 — Pack FARP + Pack Vehicle 대체)
ctld.i18n["ko"]["Pack Equipt"]                                 = "장비 포장"
ctld.i18n["ko"]["Pack %1"]                                     = "%1 재포장"
ctld.i18n["ko"]["You must be on the ground to pack a FARP."]   = "FARP를 재포장하려면 지상에 있어야 합니다."
ctld.i18n["ko"]["FARP no longer deployed."]                    = "FARP가 더 이상 배치되어 있지 않습니다."
ctld.i18n["ko"]["FARP packed successfully!"]                   = "FARP가 성공적으로 재포장되었습니다!"

--- AIZ zone validation (_validateZoneNames)
ctld.i18n["ko"]["  AIZ[%1] ERROR: missing dcsZoneName"]                                    = "  AIZ[%1] 오류: dcsZoneName 누락"
ctld.i18n["ko"]["  AIZ[%1] ERROR '%2': duplicate dcsZoneName — entry ignored"]             = "  AIZ[%1] 오류 '%2': dcsZoneName 중복 — 항목 무시됨"
ctld.i18n["ko"]["  AIZ[%1] ERROR '%2': not found in Mission Editor — entry ignored"]       = "  AIZ[%1] 오류 '%2': 임무 편집기에서 찾을 수 없음 — 항목 무시됨"
ctld.i18n["ko"]["  AIZ[%1] ERROR '%2': missing or invalid coalition (expected RED/BLUE/NEUTRAL) — entry ignored"] = "  AIZ[%1] 오류 '%2': 연합 누락 또는 잘못됨 (RED/BLUE/NEUTRAL 필요) — 항목 무시됨"
ctld.i18n["ko"]["  AIZ[%1] ERROR '%2': neither isPickup nor isDropoff — zone does nothing, entry ignored"]        = "  AIZ[%1] 오류 '%2': isPickup도 isDropoff도 없음 — 구역이 아무것도 하지 않음, 항목 무시됨"
ctld.i18n["ko"]["  AIZ[%1] ERROR '%2': cargoType '%3' requires whole-vehicle transport but no aircraft has canTransportWholeVehicle=true — entry ignored"] = "  AIZ[%1] 오류 '%2': cargoType '%3'은(는) 차량 전체 수송이 필요하지만 canTransportWholeVehicle=true인 항공기가 없음 — 항목 무시됨"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': invalid cargoType '%3' — defaulting to T"]           = "  AIZ[%1] 경고 '%2': cargoType '%3' 잘못됨 — 기본값 T"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': invalid aiDropMode '%3' — defaulting to GP"]         = "  AIZ[%1] 경고 '%2': aiDropMode '%3' 잘못됨 — 기본값 GP"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': isPickup=true with troop cargo but troopStock nil/invalid — use a {[templateName]=N} table"] = "  AIZ[%1] 경고 '%2': isPickup=true이고 병력 화물이지만 troopStock nil/무효 — {[templateName]=N} 테이블 사용"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': isPickup=true with vehicle cargo but vehicleStock not defined — vehicle pickup disabled"] = "  AIZ[%1] 경고 '%2': isPickup=true이고 차량 화물이지만 vehicleStock 미정의 — 차량 픽업 비활성화"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': troopTemplates['%3'] not found in loadableGroups"]   = "  AIZ[%1] 경고 '%2': troopTemplates['%3']을(를) loadableGroups에서 찾을 수 없음"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': all troopTemplates are unknown — troop pickup will always be skipped"]      = "  AIZ[%1] 경고 '%2': 모든 troopTemplates를 알 수 없음 — 병력 픽업이 항상 건너뜀"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': all vehicleTypes entries are unknown in loadable vehicle lists — vehicle pickup will always be skipped"] = "  AIZ[%1] 경고 '%2': 모든 vehicleTypes 항목이 탑재 가능 차량 목록에 없음 — 차량 픽업이 항상 건너뜀"
ctld.i18n["ko"]["  AIZ WARN: '%1' (P) overlaps '%2' (D) same coalition — risk of instant pickup+dropoff loop"]    = "  AIZ 경고: '%1' (P)이(가) '%2' (D)와 동일 연합에서 겹침 — 즉시 pickup+dropoff 루프 위험"
ctld.i18n["ko"]["[CTLD] Zone validation — %1 error(s), %2 warning(s):"]                    = "[CTLD] 구역 유효성 검사 — 오류 %1개, 경고 %2개:"
ctld.i18n["ko"]["CTLDZoneManager: zone config valid"]                                       = "CTLDZoneManager: 구역 구성이 유효합니다"
ctld.i18n["ko"]["INIT-E: extractableGroup '%1' not found in mission — skipped"]            = "INIT-E: extractableGroup '%1'을(를) 임무에서 찾을 수 없음 — 건너뜀"
ctld.i18n["ko"]["[CTLD] Config errors detected — search CTLD_STARTUP_REPORT in DCS.log"]  = "[CTLD] 설정 오류 발견 — DCS.log에서 CTLD_STARTUP_REPORT 검색"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-22
ctld.i18n["ko"]["--- Countryside FARP Deployment by %1 : Complete! ---"] = "--- %1의 야외 FARP 배치 : 완료! ---"
ctld.i18n["ko"]["--- FARP Dynamic Deployment by %1 : Complete! ---"] = "--- %1의 동적 FARP 배치 : 완료! ---"
ctld.i18n["ko"]["--- mineField Deployed by %1 ---"] = "--- %1이(가) 배치한 지뢰밭 ---"
-- STALE: ctld.i18n["ko"]["%1 [%2] %3."] = "%1 [%2] %3."
ctld.i18n["ko"]["%1 crate dropped below you."] = "%1 화물이 당신 아래로 투하되었습니다."
ctld.i18n["ko"]["%1 crate safely released."] = "%1 화물이 안전하게 분리되었습니다."
ctld.i18n["ko"]["%1 packed into %2 crate(s)."] = "%1이(가) %2개의 화물로 포장되었습니다."
ctld.i18n["ko"]["[activate]"] = "[활성화]"
ctld.i18n["ko"]["[deactivate]"] = "[비활성화]"
ctld.i18n["ko"]["Cannot build %1\n%2\n\nOr the crates are not close enough together"] = "%1을(를) 건설할 수 없습니다\n%2\n\n또는 화물들이 충분히 가깝게 모여 있지 않습니다"
ctld.i18n["ko"]["Cargo: [%1] — %2 troops, %3 kg"] = "화물: [%1] — 병력 %2명, %3 kg"
ctld.i18n["ko"]["Clear Mine Field (%1 mines, ~%2 m)"] = "지뢰밭 제거 (지뢰 %1개, ~%2 m)"
ctld.i18n["ko"]["Crate Commands"] = "화물 명령"
ctld.i18n["ko"]["Cut Slingload"] = "슬링로드 절단"
ctld.i18n["ko"]["Drop Blue Smoke"] = "청색 연막 투하"
ctld.i18n["ko"]["Drop Crate(s)"] = "화물 투하"
ctld.i18n["ko"]["Drop Green Smoke"] = "녹색 연막 투하"
ctld.i18n["ko"]["Drop Orange Smoke"] = "주황색 연막 투하"
ctld.i18n["ko"]["Drop Red Smoke"] = "적색 연막 투하"
ctld.i18n["ko"]["Extracted [%1] (%2 troops)."] = "추출됨 [%1] (%2명)."
ctld.i18n["ko"]["FOB 90% complete - final installation in progress..."] = "FOB 90% 완료 - 최종 설치 진행 중..."
ctld.i18n["ko"]["FOB established by %1 - logistics hub now active."] = "%1이(가) FOB를 설립했습니다 - 군수 거점 활성화됨."
ctld.i18n["ko"]["Group too large for this aircraft (%1/%2 troops)."] = "그룹이 이 항공기에 비해 너무 큽니다 (%1/%2명)."
ctld.i18n["ko"]["Hovering above %s crate.\n\nHold hover for %d seconds!\n\nIf the countdown stops you're too far away!"] = "%s 화물 위에서 정지 비행 중.\n\n%d초 동안 정지 비행을 유지하세요!\n\n카운트다운이 멈추면 너무 멀리 떨어진 것입니다!"
ctld.i18n["ko"]["Infantry coalition limit reached, cannot load more troops."] = "보병 연합 한도에 도달하여 더 이상 병력을 태울 수 없습니다."
ctld.i18n["ko"]["into %1"] = "%1(으)로"
ctld.i18n["ko"]["into combat"] = "전투로"
ctld.i18n["ko"]["JTAC"] = "JTAC"
ctld.i18n["ko"]["JTAC Group 2"] = "JTAC 그룹 2"
ctld.i18n["ko"]["JTAC Status"] = "JTAC 상태"
ctld.i18n["ko"]["Land near troops to extract them (%1m away)."] = "병력 근처에 착륙하여 추출하세요 (%1m 거리)."
ctld.i18n["ko"]["Load "] = "적재 "
ctld.i18n["ko"]["Load / Extract Vehicles"] = "차량 적재 / 추출"
ctld.i18n["ko"]["Load from %1"] = "%1에서 적재"
ctld.i18n["ko"]["Loaded: %1 (%2 troops)."] = "적재됨: %1 (%2명)."
ctld.i18n["ko"]["Mine Field"] = "지뢰밭"
ctld.i18n["ko"]["Mine Field cleared by %1."] = "%1이(가) 지뢰밭을 제거했습니다."
ctld.i18n["ko"]["Missing %1\n"] = "누락: %1\n"
ctld.i18n["ko"]["No active JTACs."] = "활성화된 JTAC 없음."
ctld.i18n["ko"]["No crates loaded."] = "적재된 화물 없음."
ctld.i18n["ko"]["No extractable troops nearby!"] = "근처에 추출 가능한 병력이 없습니다!"
ctld.i18n["ko"]["No slingloaded crate on board."] = "탑재된 슬링로드 화물 없음."
ctld.i18n["ko"]["no target"] = "목표 없음"
ctld.i18n["ko"]["No troops onboard and no extractable troops nearby."] = "탑승 병력 없음, 근처에 추출 가능한 병력도 없음."
ctld.i18n["ko"]["Out of parts for AA Systems. Current limit is %1\n"] = "AA 시스템 부품 부족. 현재 한도는 %1\n"
ctld.i18n["ko"]["Parachute Crates"] = "화물 낙하산 투하"
ctld.i18n["ko"]["Parachute Troops"] = "병력 낙하산 투하"
ctld.i18n["ko"]["Parachute Vehicle"] = "차량 낙하산 투하"
ctld.i18n["ko"]["RECON is disabled (set reconF10Menu=true in config)."] = "정찰이 비활성화되어 있습니다 (설정에서 reconF10Menu=true로 지정하세요)."
ctld.i18n["ko"]["Release Slingload"] = "슬링로드 해제"
ctld.i18n["ko"]["Request 9-Line"] = "9-Line 요청"
ctld.i18n["ko"]["Request Equipment"] = "장비 요청"
ctld.i18n["ko"]["Request Smoke on Target"] = "목표에 연막 요청"
ctld.i18n["ko"]["Slingloaded %1 crate!"] = "%1 화물을 슬링로드했습니다!"
ctld.i18n["ko"]["Smoke"] = "연막"
ctld.i18n["ko"]["This pickup zone is empty."] = "이 픽업 구역은 비어 있습니다."
ctld.i18n["ko"]["This pickup zone is not active."] = "이 픽업 구역은 활성화되어 있지 않습니다."
ctld.i18n["ko"]["This pickup zone is not available to your coalition."] = "이 픽업 구역은 당신의 연합이 사용할 수 없습니다."
ctld.i18n["ko"]["Too fast! Slingloaded crate lost: %1"] = "너무 빠릅니다! 슬링로드 화물 손실: %1"
-- STALE: ctld.i18n["ko"]["Too high or too fast to drop troops! Hover below %1 ft or land."] = ""
ctld.i18n["ko"]["Too high to fast-rope! Descend below %1 ft."] = "너무 높아서 패스트로프를 할 수 없습니다! %1피트 이하로 하강하세요."
ctld.i18n["ko"]["Too fast to fast-rope! Slow down and hover."] = "너무 빨라서 패스트로프를 할 수 없습니다! 속도를 줄이고 정지비행하세요."
ctld.i18n["ko"]["Too high to hook crate.\n\nHold hover for %1 seconds"] = "너무 높아서 화물을 걸 수 없습니다.\n\n%1초 동안 정지비행을 유지하세요"
ctld.i18n["ko"]["Too high to release slingload. Descend below %1m AGL (current: %2m AGL)."] = "너무 높아서 슬링로드를 해제할 수 없습니다. %1m AGL 이하로 하강하세요 (현재: %2m AGL)."
ctld.i18n["ko"]["Too high! %1 crate destroyed on impact."] = "너무 높습니다! %1 화물이 충돌로 파괴되었습니다."
ctld.i18n["ko"]["Too low to hook crate.\n\nHold hover for %1 seconds"] = "너무 낮아서 화물을 걸 수 없습니다.\n\n%1초 동안 정지비행을 유지하세요"
ctld.i18n["ko"]["Troop Commands"] = "병력 명령"
ctld.i18n["ko"]["Troops returned to base."] = "병력이 기지로 복귀했습니다."
ctld.i18n["ko"]["Unload Vehicles"] = "차량 하역"
ctld.i18n["ko"]["Vehicle Commands"] = "차량 명령"
ctld.i18n["ko"]["You must land inside the pickup zone to load troops."] = "병력을 태우려면 픽업 구역 안에 착륙해야 합니다."
ctld.i18n["ko"]["You must land to extract troops."] = "병력을 추출하려면 착륙해야 합니다."
ctld.i18n["ko"]["Zone not found."] = "구역을 찾을 수 없습니다."

-- Keys intentionally kept in English: DCS equipment designations, military acronyms, proper nouns.
ctld.i18n["ko"].__keep_en = {
    ["%1 [%2] %3."]   = true,
    ["BRDM-2"]        = true,
    ["BTR-D"]         = true,
    ["CTLD"]          = true,
    ["FARP / FOB"]    = true,
    ["JTAC"]          = true,
    ["LPWS C-RAM"]    = true,
    ["MLRS"]          = true,
    ["SKP-11 - JTAC"] = true,
}

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-22
ctld.i18n["ko"]["%1 successfully deployed a full %2 in the field.\n\nAA Active System limit: %3\nActive: %4"] = "%1이(가) %2을(를) 현장에 성공적으로 배치했습니다.\n\nAA 활성 시스템 한도: %3\n활성: %4"
ctld.i18n["ko"]["%1 successfully rearmed a full %2 in the field"] = "%1이(가) 현장에서 %2을(를) 완전히 재무장했습니다"
ctld.i18n["ko"]["%1 successfully repaired a full %2 in the field."] = "%1이(가) 현장에서 %2을(를) 완전히 수리했습니다."
ctld.i18n["ko"]["AI deployed a full %1.\n\nAA Active System limit: %2\nActive: %3"] = "AI가 %1을(를) 완전히 배치했습니다.\n\nAA 활성 시스템 한도: %2\n활성: %3"
ctld.i18n["ko"]["Cannot deploy %1: AA system limit reached (%2/%3)"] = "%1을(를) 배치할 수 없습니다: AA 시스템 한도 도달 (%2/%3)"
ctld.i18n["ko"]["Cannot repair %1. No damaged %1 within %2m"] = "%1을(를) 수리할 수 없습니다. %2m 이내에 손상된 %1 없음"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-22
ctld.i18n["ko"]["Air Defense (AA)"] = "방공 (AA)"
ctld.i18n["ko"]["Aircraft"] = "항공기"
ctld.i18n["ko"]["FARP / FOB"] = "FARP / FOB"
ctld.i18n["ko"]["Ground Vehicles"] = "지상 차량"
ctld.i18n["ko"]["Helicopters"] = "헬리콥터"
ctld.i18n["ko"]["Infantry"] = "보병"
ctld.i18n["ko"]["Ships"] = "함선"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-30
-- STALE: ctld.i18n["ko"]["%1 setting(s) absent from the mission config — CTLD default used: %2"] = "미션 설정에 %1 항목이 없음 — CTLD 기본값 사용: %2"

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-30

--- Keys added by generate_i18n_dicts.ps1 on 2026-07-30
ctld.i18n["ko"]["specificParams is ignored on crates (%1) — drone orbit altitude, radii and speed now come from the JTAC_drone* settings"] = "specificParams는 화물(%1)에서 무시됩니다 — 드론 궤도 고도, 반경, 속도는 이제 JTAC_drone* 설정에서 가져옵니다"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-01
ctld.i18n["ko"]["dropOffZones is not read by CTLD 2 — declare each AI drop-off point as an aiZones entry with isDropoff: true"] = "dropOffZones는 CTLD 2에서 읽지 않습니다 — 각 AI 하차 지점을 isDropoff: true로 aiZones 항목으로 선언하세요"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-01
ctld.i18n["ko"]["  AIZ[%1] ERROR '%2': name already taken by zone '%3' — entry ignored"] = "  AIZ[%1] 오류 '%2': 이름이 이미 구역 '%3'에서 사용 중 — 항목 무시됨"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-09
ctld.i18n["ko"]["%1 (%2 troops, %3m)"] = "%1 (%2명, %3 m)"
ctld.i18n["ko"]["Extract: %1 (%2 troops)"] = "추출: %1 (%2명)"

--- Keys added by generate_i18n_dicts.ps1 on 2026-08-10
ctld.i18n["ko"]["BUK - All crates"] = "SA-11 - 전체 화물"
ctld.i18n["ko"]["BUK CC Radar"] = "SA-11 CC"
ctld.i18n["ko"]["BUK Launcher"] = "SA-11 포대"
ctld.i18n["ko"]["BUK Repair"] = "SA-11 수리킷"
ctld.i18n["ko"]["BUK Search Radar"] = "SA-11 탐지 레이더"
ctld.i18n["ko"]["HAWK - All crates"] = "호크 - 전체 화물"
ctld.i18n["ko"]["HAWK CWAR"] = "호크 CWAR"
ctld.i18n["ko"]["HAWK Launcher"] = "호크 포대"
ctld.i18n["ko"]["HAWK PCP"] = "호크 PCP"
ctld.i18n["ko"]["HAWK Repair"] = "호크 수리킷"
ctld.i18n["ko"]["HAWK Search Radar"] = "호크 탐지 레이더"
ctld.i18n["ko"]["HAWK Track Radar"] = "호크 추적 레이더"
ctld.i18n["ko"]["KUB - All crates"] = "SA-6 - 전체 화물"
ctld.i18n["ko"]["KUB Launcher"] = "SA-6 포대"
ctld.i18n["ko"]["KUB Radar"] = "SA-6 레이더"
ctld.i18n["ko"]["KUB Repair"] = "SA-6 수리킷"
ctld.i18n["ko"]["NASAMS - All crates"] = "NASAMS - 전체 화물"
ctld.i18n["ko"]["NASAMS Command Post"] = "NASAMS 관제소"
ctld.i18n["ko"]["NASAMS Launcher 120C"] = "NASAMS 포대 120C"
ctld.i18n["ko"]["NASAMS Repair"] = "NASAMS 수리킷"
ctld.i18n["ko"]["NASAMS Search/Track Radar"] = "NASAMS 레이더"
ctld.i18n["ko"]["Patriot - All crates"] = "패트리어트 - 전체 화물"
ctld.i18n["ko"]["Patriot AMG (optional)"] = "패트리어트 AMG (선택 사항)"
ctld.i18n["ko"]["Patriot ECS"] = "패트리어트 ECS"
ctld.i18n["ko"]["Patriot Launcher"] = "패트리어트 포대"
ctld.i18n["ko"]["Patriot Radar"] = "패트리어트 탐지 레이더"
ctld.i18n["ko"]["Patriot Repair"] = "패트리어트 수리킷"
ctld.i18n["ko"]["S-300 - All crates"] = "S-300 - 전체 화물"
ctld.i18n["ko"]["S-300 Grumble Big Bird SR"] = "S-300 Big Bird 탐지 레이더"
ctld.i18n["ko"]["S-300 Grumble C2"] = "S-300 관제소"
ctld.i18n["ko"]["S-300 Grumble Clam Shell SR"] = "S-300 Clam Shell 탐지 레이더"
ctld.i18n["ko"]["S-300 Grumble Flap Lid-A TR"] = "S-300 5N63 추적 레이더"
ctld.i18n["ko"]["S-300 Grumble TEL C"] = "S-300 C 포대"
ctld.i18n["ko"]["S-300 Repair"] = "S-300 수리킷"

--- Keys added by generate_i18n_dicts.ps1 on 2026-09-23
ctld.i18n["ko"]["  EXZ '%1': %2 — entry ignored"] = "  EXZ '%1': %2 — 항목 무시됨"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-01
ctld.i18n["ko"]["%1 setting(s) absent from the mission config (version %2, CTLD catalogue %3) — CTLD default used: %4"] = "미션 설정에 %1 항목이 없음 (버전 %2, CTLD 카탈로그 %3) — CTLD 기본값 사용: %4"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["ko"]["Parachute drop failed: troops lost."] = "낙하산 투하 실패: 병력 손실."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["ko"]["[CTLD] Crate falling (DCS native parachute): %1"] = "[CTLD] 화물 낙하 중 (DCS 기본 낙하산): %1"
ctld.i18n["ko"]["[CTLD] Crate loaded (DCS native): %1"] = "[CTLD] 화물 적재됨 (DCS 기본): %1"
ctld.i18n["ko"]["[CTLD] Crate loaded (parachute-ready): %1"] = "[CTLD] 화물 적재됨 (낙하산 투하 가능): %1"
ctld.i18n["ko"]["[CTLD] Crate unloaded (DCS native): %1"] = "[CTLD] 화물 하역됨 (DCS 기본): %1"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["ko"]["Request failed: the equipment could not be brought out."] = "요청 실패: 장비를 꺼낼 수 없습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
-- STALE: ctld.i18n["ko"]["Crate loaded. Open the doors before takeoff to fit it with a parachute."] = "화물 적재됨. 이륙 전에 문을 열어 낙하산을 장착하세요."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-03
ctld.i18n["ko"]["Crate loaded. To fit it with a parachute: open the doors, then use F10 > CTLD > %1 > %2."] = "화물 적재됨. 낙하산을 장착하려면 문을 연 다음 F10 > CTLD > %1 > %2 를 사용하세요."
ctld.i18n["ko"]["Fit parachute"] = "낙하산 장착"
ctld.i18n["ko"]["The cargo bay doors are closed: open them, then use Fit parachute again."] = "화물칸 문이 닫혀 있습니다. 문을 연 다음 낙하산 장착을 다시 사용하세요."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-09
ctld.i18n["ko"]["Unpack failed: the equipment could not be created."] = "풀기 실패: 장비를 생성할 수 없습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-20
-- STALE: ctld.i18n["ko"]["FARP packed: %1 of %2 crates created."] = "FARP 포장됨: 상자 %2개 중 %1개 생성됨."
ctld.i18n["ko"]["Pack failed: the crates could not be created."] = "포장 실패: 상자를 생성할 수 없습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-20
ctld.i18n["ko"]["%1, %2 new target, %3"] = "%1, 새 표적, %2 %3"
ctld.i18n["ko"]["%1, laser code changed to %2, now on %3 %4."] = "%1, 레이저 코드가 %2(으)로 변경됨, 현재 %3 %4."
ctld.i18n["ko"]["%1, laser code changed to %2."] = "%1, 레이저 코드가 %2(으)로 변경됨."
ctld.i18n["ko"]["%1, no targets in range."] = "%1, 사거리 내 표적 없음."
ctld.i18n["ko"]["%1, selected %2 %3"] = "%1, %2 %3, 선택된 표적"
ctld.i18n["ko"]["%1, selected target destroyed."] = "%1, 선택된 표적 파괴."
ctld.i18n["ko"]["%1, selected target lost, temporarily lasing %2"] = "%1, 선택된 표적 소실, 임시 레이저 지시: %2"
ctld.i18n["ko"]["%1, selected target reacquired, %2"] = "%1, 선택된 표적 재획득, %2"
ctld.i18n["ko"]["%1, target destroyed."] = "%1, 표적 파괴."
ctld.i18n["ko"]["%1, target lost."] = "%1, 표적 소실."
ctld.i18n["ko"][". CODE: %1. POSITION: %2"] = ". 코드: %1. 위치: %2"
ctld.i18n["ko"]["JTAC %1 KIA!"] = "JTAC %1 전사!"
ctld.i18n["ko"]["lasing"] = "레이저 지시:"
ctld.i18n["ko"]["standing by on"] = "대기:"
ctld.i18n["ko"]["unknown"] = "알 수 없음"
ctld.i18n["ko"]["UNKNOWN"] = "알 수 없음"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["ko"]["%1 is next to you: load it into your hold."] = "%1이(가) 옆에 있습니다: 화물칸에 적재하세요."
ctld.i18n["ko"]["%1 kg of fuel"] = "연료 %1 kg"
ctld.i18n["ko"]["Deploy the Fat Cow FARP"] = "Fat Cow FARP 전개"
ctld.i18n["ko"]["Deploying the Fat Cow FARP..."] = "Fat Cow FARP 전개 중..."
ctld.i18n["ko"]["Fat Cow"] = "Fat Cow"
ctld.i18n["ko"]["Fat Cow FARP open: %1"] = "Fat Cow FARP 개방: %1"
-- STALE: ctld.i18n["ko"]["Fat Cow FARP packed: %1 left."] = "Fat Cow FARP 철수: %1 남음."
ctld.i18n["ko"]["Fat Cow fuel tank (800 gal)"] = "Fat Cow 연료 탱크 (800 gal)"
ctld.i18n["ko"]["Fat Cow stock"] = "Fat Cow 재고"
ctld.i18n["ko"]["Fat Cow stock: %1"] = "Fat Cow 재고: %1"
ctld.i18n["ko"]["Land to deploy the Fat Cow FARP."] = "Fat Cow FARP를 전개하려면 착륙하세요."
ctld.i18n["ko"]["No Fat Cow crate on board: load a fuel tank or an ammo crate first."] = "탑재된 Fat Cow 화물 없음: 먼저 연료 탱크나 탄약 상자를 적재하세요."
-- STALE: ctld.i18n["ko"]["No Fat Cow FARP deployed."] = "전개된 Fat Cow FARP 없음."
ctld.i18n["ko"]["Pack the Fat Cow FARP"] = "Fat Cow FARP 철수"
ctld.i18n["ko"]["Request a Fat Cow"] = "Fat Cow 요청"
ctld.i18n["ko"]["The Fat Cow could not be brought in."] = "Fat Cow를 불러올 수 없습니다."
ctld.i18n["ko"]["The Fat Cow crates on board are empty."] = "탑재된 Fat Cow 화물이 비어 있습니다."
ctld.i18n["ko"]["The Fat Cow FARP could not be deployed."] = "Fat Cow FARP를 전개할 수 없습니다."
ctld.i18n["ko"]["The Fat Cow FARP is already deployed."] = "Fat Cow FARP가 이미 전개되어 있습니다."
ctld.i18n["ko"]["Your flight already has a Fat Cow."] = "편대에 이미 Fat Cow가 있습니다."
ctld.i18n["ko"]["Your flight has no Fat Cow."] = "편대에 Fat Cow가 없습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["ko"]["%1 Fat Cow crate(s) unloaded."] = "Fat Cow 화물 %1개 하역."
ctld.i18n["ko"]["FARP status"] = "FARP 상태"
ctld.i18n["ko"]["Fat Cow FARP %1 m away: %2"] = "%1 m 거리의 Fat Cow FARP: %2"
ctld.i18n["ko"]["Fat Cow holding over your position."] = "Fat Cow가 당신 위치 상공에서 대기합니다."
ctld.i18n["ko"]["Fat Cow joining your flight."] = "Fat Cow가 편대에 합류합니다."
ctld.i18n["ko"]["Fat Cow landing next to you: FARP open %1 s after touchdown."] = "Fat Cow가 옆에 착륙합니다: 착륙 %1초 후 FARP 개방."
ctld.i18n["ko"]["Fat Cow on its way from %1: %2 km, joining in about %3 min. Land here, Take off, Hold here and Join us command it."] = "Fat Cow가 %1에서 출발: %2 km, 약 %3분 후 합류. 여기 착륙, 이륙, 여기서 대기, 합류 명령으로 지휘합니다."
ctld.i18n["ko"]["Fat Cow status"] = "Fat Cow 상태"
ctld.i18n["ko"]["Fat Cow taking off: it orbits where it stands."] = "Fat Cow 이륙: 현재 위치에서 선회합니다."
ctld.i18n["ko"]["Fat Cow: %1, %2 km at %3°."] = "Fat Cow: %1, %3° 방향 %2 km."
ctld.i18n["ko"]["Hold here"] = "여기서 선회 대기"
ctld.i18n["ko"]["Join us"] = "합류하라"
ctld.i18n["ko"]["Joining in about %1 min."] = "약 %1분 후 합류."
ctld.i18n["ko"]["Land here"] = "여기 착륙"
-- STALE: ctld.i18n["ko"]["Loaded into your hold: %1"] = "화물칸 적재 완료: %1"
ctld.i18n["ko"]["No Fat Cow FARP within %1 km."] = "%1 km 이내에 Fat Cow FARP 없음."
ctld.i18n["ko"]["No friendly logistic zone to send a Fat Cow from."] = "Fat Cow를 보낼 아군 보급 구역이 없습니다."
-- STALE: ctld.i18n["ko"]["Not enough room: %1 crate(s) on board, %2 more needed, %3 at most."] = "공간 부족: 탑재 %1개, 추가 %2개 필요, 최대 %3개."
ctld.i18n["ko"]["Stock: %1"] = "재고: %1"
ctld.i18n["ko"]["Take off"] = "이륙"
ctld.i18n["ko"]["The Fat Cow is already on the ground."] = "Fat Cow가 이미 지상에 있습니다."
ctld.i18n["ko"]["This loadout cannot be loaded."] = "이 적재 구성은 적재할 수 없습니다."
ctld.i18n["ko"]["Unload the Fat Cow crates"] = "Fat Cow 화물 하역"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["ko"]["FARP open"] = "FARP 개방"
ctld.i18n["ko"]["following your flight"] = "편대를 따라가는 중"
ctld.i18n["ko"]["going home"] = "귀환 중"
ctld.i18n["ko"]["holding"] = "선회 대기 중"
ctld.i18n["ko"]["landing"] = "착륙 중"
ctld.i18n["ko"]["on the ground"] = "지상"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-26
ctld.i18n["ko"]["Fat Cow RTB."] = "Fat Cow 기지로 귀환합니다."
ctld.i18n["ko"]["RTB"] = "기지로 귀환"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-27
ctld.i18n["ko"]["30 mm rounds"] = "30mm 탄"
ctld.i18n["ko"]["40 Hellfires (25 laser, 15 radar), 2400 rounds"] = "헬파이어 40발 (레이저 25, 레이더 15), 2400발"
ctld.i18n["ko"]["40 laser Hellfires, 2400 rounds"] = "레이저 헬파이어 40발, 2400발"
ctld.i18n["ko"]["60 Hellfires (38 laser, 22 radar), 1200 rounds"] = "헬파이어 60발 (레이저 38, 레이더 22), 1200발"
ctld.i18n["ko"]["60 laser Hellfires, 1200 rounds"] = "레이저 헬파이어 60발, 1200발"
ctld.i18n["ko"]["Fat Cow 30 mm (x1200)"] = "Fat Cow 30mm (x1200)"
ctld.i18n["ko"]["Fat Cow laser Hellfires (x20)"] = "Fat Cow 레이저 헬파이어 (x20)"
ctld.i18n["ko"]["Fat Cow radar Hellfires (x20)"] = "Fat Cow 레이더 헬파이어 (x20)"
ctld.i18n["ko"]["laser Hellfire"] = "레이저 헬파이어"
ctld.i18n["ko"]["Load"] = "적재"
ctld.i18n["ko"]["radar Hellfire"] = "레이더 헬파이어"
ctld.i18n["ko"]["Request a crate"] = "상자 요청"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-27
ctld.i18n["ko"]["20 Hellfires (12 laser, 8 radar), 20 Vikhr, 1200 + 460 rounds"] = "헬파이어 20발 (레이저 12, 레이더 8), 비흐르 20발, 1200 + 460발"
ctld.i18n["ko"]["20 laser Hellfires, 16 Ataka, 1200 + 500 rounds"] = "레이저 헬파이어 20발, 아타카 16발, 1200 + 500발"
ctld.i18n["ko"]["2A42 AP rounds"] = "2A42 철갑탄"
ctld.i18n["ko"]["2A42 HE rounds"] = "2A42 고폭탄"
ctld.i18n["ko"]["32 Ataka, 500 rounds (Mi-24P)"] = "아타카 32발, 500발 (Mi-24P)"
ctld.i18n["ko"]["32 Shturm, 500 rounds (Mi-24P)"] = "슈투름 32발, 500발 (Mi-24P)"
ctld.i18n["ko"]["40 Vikhr, 920 rounds (Ka-50)"] = "비흐르 40발, 920발 (Ka-50)"
ctld.i18n["ko"]["60 Vikhr, 460 rounds (Ka-50)"] = "비흐르 60발, 460발 (Ka-50)"
ctld.i18n["ko"]["Ataka"] = "아타카"
ctld.i18n["ko"]["Fat Cow 2A42 AP (x460)"] = "Fat Cow 2A42 철갑탄 (x460)"
ctld.i18n["ko"]["Fat Cow 2A42 HE (x460)"] = "Fat Cow 2A42 고폭탄 (x460)"
ctld.i18n["ko"]["Fat Cow Ataka (x16)"] = "Fat Cow 아타카 (x16)"
ctld.i18n["ko"]["Fat Cow GSh-30 (x500)"] = "Fat Cow GSh-30 (x500)"
ctld.i18n["ko"]["Fat Cow Shturm (x16)"] = "Fat Cow 슈투름 (x16)"
ctld.i18n["ko"]["Fat Cow Vikhr (x20)"] = "Fat Cow 비흐르 (x20)"
ctld.i18n["ko"]["GSh-30 rounds"] = "GSh-30 탄"
ctld.i18n["ko"]["Mixed"] = "혼합"
ctld.i18n["ko"]["Russian"] = "러시아"
ctld.i18n["ko"]["Shturm"] = "슈투름"
ctld.i18n["ko"]["Vikhr"] = "비흐르"

--- Keys added by generate_i18n_dicts.ps1 on 2026-10-30
-- STALE: ctld.i18n["ko"]["A Fat Cow lost its flight and is going home to %1: %2 km at %3° from you, with %4. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Fat Cow가 편대를 잃고 %1(으)로 귀환합니다: 귀하로부터 %2 km, %3°, %4 보유. F10 CTLD > Fat Cow > Fat Cow 인수 로 합류시킬 수 있습니다."
-- STALE: ctld.i18n["ko"]["A Fat Cow lost its flight and is going home: %1 km at %2° from you, with %3. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Fat Cow가 편대를 잃고 기지로 귀환합니다: 귀하로부터 %1 km, %2°, %3 보유. F10 CTLD > Fat Cow > Fat Cow 인수 로 합류시킬 수 있습니다."
ctld.i18n["ko"]["Fat Cow joining your flight: %1 km, in about %2 min, with %3."] = "Fat Cow가 편대에 합류합니다: %1 km, 약 %2분, %3 보유."
ctld.i18n["ko"]["Take over a Fat Cow"] = "Fat Cow 인수"
-- STALE: ctld.i18n["ko"]["Fat Cow %1 km away, going home"] = "Fat Cow %1 km, 기지로 귀환 중"
-- STALE: ctld.i18n["ko"]["Fat Cow %1 km away, going home to %2"] = "Fat Cow %1 km, %2(으)로 귀환 중"
ctld.i18n["ko"]["This Fat Cow is no longer available."] = "이 Fat Cow는 더 이상 이용할 수 없습니다."
-- STALE: ctld.i18n["ko"]["A Fat Cow was released and waits for a flight: %1 km at %2° from you, with %3. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Fat Cow가 해제되어 편대를 기다립니다: 귀하로부터 %1 km, %2°, %3 보유. F10 CTLD > Fat Cow > Fat Cow 인수 로 합류시킬 수 있습니다."
-- STALE: ctld.i18n["ko"]["Fat Cow %1 km away, waiting"] = "Fat Cow %1 km, 대기 중"
ctld.i18n["ko"]["Fat Cow released: it stays where it is, for another flight to take over."] = "Fat Cow 해제: 현재 위치에 머물며 다른 편대가 인수할 수 있습니다."
ctld.i18n["ko"]["Release the Fat Cow"] = "Fat Cow 해제"

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-04
ctld.i18n["ko"]["Fat Cow FARP packed, set down next to you: %1"] = "Fat Cow FARP 철수, 옆에 내려놓음: %1"
ctld.i18n["ko"]["Land to pack the Fat Cow FARP."] = "Fat Cow FARP를 철수하려면 착륙하십시오."
ctld.i18n["ko"]["No Fat Cow FARP within %1 m."] = "%1 m 이내에 Fat Cow FARP 없음."
ctld.i18n["ko"]["Set down next to you, to load into your hold: %1"] = "옆에 내려놓음, 화물칸에 적재하십시오: %1"
ctld.i18n["ko"]["The Fat Cow FARP stays open (%1 on the F10 map): %2. Land within %3 m of it to pack it."] = "Fat Cow FARP 계속 운영 중 (F10 지도의 %1): %2. 철수하려면 %3 m 이내에 착륙하십시오."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-04
ctld.i18n["ko"]["Hand the Fat Cow crates over to CTLD first: open the doors, then F10 > CTLD > %1 > %2."] = "먼저 Fat Cow 화물을 CTLD에 넘기십시오: 문을 연 다음 F10 > CTLD > %1 > %2."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["ko"]["minimumDeployDistance is not read by CTLD 2 — set forbidUnpackInLogisticZone: true to refuse unpacking crates inside a logistic zone"] = "CTLD 2는 minimumDeployDistance를 읽지 않습니다 — 보급 구역 안에서 상자 개봉을 막으려면 forbidUnpackInLogisticZone: true 로 설정하세요"
ctld.i18n["ko"]["You can't unpack that here! Take it to where it's needed!"] = "여기서는 개봉할 수 없습니다! 필요한 곳으로 가져가세요!"

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["ko"]["Fat Cow #%1 lost its flight and is going home to %2: %3 km at %4° from you, with %5. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Fat Cow #%1이(가) 편대를 잃고 %2(으)로 귀환합니다: 귀하로부터 %3 km, %4°, %5 보유. F10 CTLD > Fat Cow > Fat Cow 인수 로 합류시킬 수 있습니다."
ctld.i18n["ko"]["Fat Cow #%1 lost its flight and is going home: %2 km at %3° from you, with %4. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Fat Cow #%1이(가) 편대를 잃고 기지로 귀환합니다: 귀하로부터 %2 km, %3°, %4 보유. F10 CTLD > Fat Cow > Fat Cow 인수 로 합류시킬 수 있습니다."
ctld.i18n["ko"]["Fat Cow #%1 was released and waits for a flight: %2 km at %3° from you, with %4. F10 CTLD > Fat Cow > Take over a Fat Cow makes it yours."] = "Fat Cow #%1이(가) 해제되어 편대를 기다립니다: 귀하로부터 %2 km, %3°, %4 보유. F10 CTLD > Fat Cow > Fat Cow 인수 로 합류시킬 수 있습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["ko"]["Fat Cow #%1 — going home"] = "Fat Cow #%1 — 기지로 귀환 중"
ctld.i18n["ko"]["Fat Cow #%1 — going home to %2"] = "Fat Cow #%1 — %2(으)로 귀환 중"
ctld.i18n["ko"]["Fat Cow #%1 — waiting"] = "Fat Cow #%1 — 대기 중"

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-18
ctld.i18n["ko"]["The Fat Cow is empty: send it home with RTB."] = "Fat Cow가 비었습니다. « 기지로 귀환 »으로 돌려보내세요."

--- Keys added by generate_i18n_dicts.ps1 on 2026-11-24
ctld.i18n["ko"]["The Fat Cow is low on fuel and returns home."] = "Fat Cow의 연료가 부족하여 기지로 귀환합니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-01
ctld.i18n["ko"]["The FARP is still being laid out: try again in %1 s."] = "FARP 설치가 아직 진행 중입니다: %1초 후에 다시 시도하세요."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-07
ctld.i18n["ko"]["%1, target selected: %2."] = "%1, 표적 선택됨: %2."
ctld.i18n["ko"]["%1, target selection reset."] = "%1, 표적 선택 초기화됨."
ctld.i18n["ko"]["Refresh Target List"] = "표적 목록 새로고침"
ctld.i18n["ko"]["Reset TGT Selection"] = "TGT 선택 초기화"
ctld.i18n["ko"]["Target Selection"] = "표적 선택"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-07
ctld.i18n["ko"]["%1 is down."] = "%1 작동 불능."
ctld.i18n["ko"]["%1, available on %2 %3."] = "%1, %2 %3에서 사용 가능."
ctld.i18n["ko"]["CODE: %1"] = "코드: %1"
ctld.i18n["ko"]["Laser code %1."] = "레이저 코드 %1."
ctld.i18n["ko"]["Laser off (standby)."] = "레이저 꺼짐 (대기)."
ctld.i18n["ko"]["No target, searching."] = "표적 없음, 탐색 중."
ctld.i18n["ko"]["POSITION: %1"] = "위치: %1"
ctld.i18n["ko"]["Target: %1 (selected)."] = "표적: %1 (선택됨)."
ctld.i18n["ko"]["Target: %1."] = "표적: %1."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-26
ctld.i18n["ko"]["Main defence axis: %1° magnetic"] = "주 방어 축: 자북 기준 %1°"
ctld.i18n["ko"]["Main defence axis: %1° (map north)"] = "주 방어 축: %1° (지도 북쪽 기준)"
ctld.i18n["ko"]["  AIZ[%1] WARN '%2': invalid aaAxis '%3' (expected 0-360) — the transport's heading is used"] = "  AIZ[%1] WARN '%2': 잘못된 aaAxis '%3' (0-360 필요) — 수송기의 방위를 사용합니다"
ctld.i18n["ko"]["S-300 Grumble TEL D"] = "S-300 D 포대"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-26
ctld.i18n["ko"]["%1 is not available in this mission."] = "%1은(는) 이 임무에서 사용할 수 없습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-29
ctld.i18n["ko"]["%1 Fat Cow crate(s) stay in your hold: DCS still holds them. Open the doors, then F10 > CTLD > %2 > %3."] = "Fat Cow 화물 %1개가 화물칸에 남습니다: DCS가 아직 보유 중입니다. 문을 연 다음 F10 > CTLD > %2 > %3."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-29
ctld.i18n["ko"]["AI %1 could not deliver %2: %3"] = "AI %1이(가) %2을(를) 인도하지 못했습니다: %3"
ctld.i18n["ko"]["DCS refused to create it"] = "DCS가 생성을 거부했습니다"
ctld.i18n["ko"]["unknown vehicle type"] = "알 수 없는 차량 유형"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-29
ctld.i18n["ko"]["AA system limit reached"] = "AA 시스템 한도에 도달했습니다"
ctld.i18n["ko"]["system not active"] = "비활성 시스템"
ctld.i18n["ko"]["unknown scene"] = "알 수 없는 장면"
ctld.i18n["ko"]["unknown system"] = "알 수 없는 시스템"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["ko"]["FOB construction started."] = "FOB 건설이 시작되었습니다."
ctld.i18n["ko"]["FOB established - logistics hub now active."] = "FOB가 설립되었습니다 - 군수 거점 활성화됨."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["ko"]["%1 [%2] → %3 (code %4)%5"] = "%1 [%2] → %3 (코드 %4)%5"
ctld.i18n["ko"]["%1 dropped blue smoke."] = "%1 파란색 연막 투하."
ctld.i18n["ko"]["%1 dropped green smoke."] = "%1 녹색 연막 투하."
ctld.i18n["ko"]["%1 dropped orange smoke."] = "%1 주황색 연막 투하."
ctld.i18n["ko"]["%1 dropped red smoke."] = "%1 빨간색 연막 투하."
ctld.i18n["ko"]["[%1] %2 — %3 troops, %4 kg"] = "[%1] %2 — 병력 %3명, %4 kg"
ctld.i18n["ko"]["Crates within %1m:"] = "%1m 이내 상자:"
ctld.i18n["ko"]["dropped [%1] %2."] = "[%1] %2 하차."
ctld.i18n["ko"]["fast-roped [%1] %2."] = "[%1] %2 패스트로프 강하."
ctld.i18n["ko"]["idle"] = "대기"
ctld.i18n["ko"]["in transit"] = "수송 중"
ctld.i18n["ko"]["No crates within %1m"] = "%1m 이내에 상자 없음"
ctld.i18n["ko"]["No crates within %1m to load!"] = "%1m 이내에 실을 상자가 없습니다!"
ctld.i18n["ko"]["No crates within %1m."] = "%1m 이내에 상자가 없습니다."
ctld.i18n["ko"]["No free radio frequency for a new beacon."] = "새 비컨에 사용할 빈 주파수가 없습니다."
ctld.i18n["ko"]["orbiting"] = "선회 중"
ctld.i18n["ko"]["TOTAL: %1 troops, %2 kg"] = "합계: 병력 %1명, %2 kg"

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["ko"]["The Fat Cow your flight released has not been taken over yet."] = "편대가 해제한 Fat Cow를 아직 아무도 인수하지 않았습니다."

--- Keys added by generate_i18n_dicts.ps1 on 2026-12-30
ctld.i18n["ko"]["Vehicle returned to base: %1."] = "차량을 기지로 반환했습니다: %1."
