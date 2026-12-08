# 01 — Turn the automatic capture of the Fat Cow FARP off

Status: ✅ done

- `CTLDFatCowManager:onSceneLaidOut` calls `Airbase:autoCapture(false)` on the FARP at every deployment (the FARP is added again at each new spot), and the deployment log line gives the FARP's coalition.
- Test: `fatcow_core_spec.lua`, capture turned off at the first and the second deployment.
- Pilot documentation (EN, FR): an enemy soldier near a Fat Cow's FARP does not stop it serving.

Flight check: on the campaign server, a Fat Cow FARP with an ejected red pilot nearby serves a helicopter.
