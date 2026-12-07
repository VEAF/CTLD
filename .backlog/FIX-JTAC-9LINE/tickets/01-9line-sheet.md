# 01 — 9-line sheet, voice and frequency

Status: merged (PR #359)

- `CTLDJTACManager:request9Line(groupName, groupId)`: sheet on screen for the requesting group (`outTextForGroup`): frequency, target type (flagged when selected), laser code, position; no target → "searching"; standby → "laser off"; dead JTAC → short message; unknown JTAC → "JTAC not found.".
- Voice: `ctld.utils.speakCoalition` (STTS call wrapped in `protectedCall`, no on-screen text); `notifyCoalition` now uses it. The spoken text has no coordinates and is skipped when the JTAC has no radio or STTS is absent.
- `JTAC Status`: frequency and modulation back on each line.
- Tests: `tests/ci/functional/jtac_manager_spec.lua`, "9-line sheet and radio frequency".
- Not testable here: the voice itself (needs a server with SRS).
