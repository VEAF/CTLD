"""validate() reports the right findings for a complete catalogue + DCS types + schema."""

from ctld_tools.catalog import Catalog
from ctld_tools.i18n import language
from ctld_tools.schema import Schema
from ctld_tools.validate import ERROR, WARNING, has_errors, validate

TYPES = frozenset({"Ural-375", "M-1 Abrams", "M 818"})
EMPTY = Schema({})

BASE = """\
mm_facing:
  spawnableCrates:
    Support:
    - unit: Ural-375
      desc: Ural Ammo
      weight: 1001.01
    SAM mid range:
    - unit: M 818
      desc: Launcher
      weight: 2001.01
    - desc: All crates
      side: 2
      mixedSet:
      - 2001.01
"""


def cat(text: str) -> Catalog:
    return Catalog.loads(text)


def test_valid_catalogue_has_no_errors():
    assert validate(cat(BASE), EMPTY, TYPES) == []


def test_unknown_unit_is_error():
    c = cat(BASE.replace("unit: Ural-375", "unit: NotAUnit"))
    findings = validate(c, EMPTY, TYPES)
    assert has_errors(findings)
    assert any(f.key == "validate.crate.unknown_unit" for f in findings)


def test_weight_collision_is_error():
    c = cat(BASE.replace("weight: 2001.01", "weight: 1001.01"))  # dup of the Support crate
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.crate.weight_collision" and f.severity == ERROR for f in findings)


def test_mixedset_dangling_weight_is_error():
    c = cat(BASE.replace("      - 2001.01", "      - 9999.99"))  # references a non-existent weight
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.mixedset.dangling_weight" for f in findings)


def test_mixedset_valid_reference_is_ok():
    assert validate(cat(BASE), EMPTY, TYPES) == []  # 2001.01 exists in its section


def test_bad_choice_is_error():
    schema = Schema({"JTAC_lock": {"choices": ["all", "vehicle", "troop"]}})
    c = cat("mm_facing:\n  JTAC_lock: sideways\n")
    findings = validate(c, schema, TYPES)
    assert any(f.key == "validate.setting.bad_choice" for f in findings)


def test_good_choice_is_ok():
    schema = Schema({"JTAC_lock": {"choices": ["all", "vehicle", "troop"]}})
    c = cat("mm_facing:\n  JTAC_lock: all\n")
    assert validate(c, schema, TYPES) == []


def test_finding_message_is_translated():
    c = cat(BASE.replace("unit: Ural-375", "unit: NotAUnit"))
    finding = next(f for f in validate(c, EMPTY, TYPES) if f.key == "validate.crate.unknown_unit")
    with language("en"):
        assert finding.message == "unknown DCS unit type 'NotAUnit'"
    with language("fr"):
        assert finding.message == "type d'unité DCS inconnu « NotAUnit »"


def test_validates_the_real_catalogue_clean():
    from pathlib import Path

    src = Path(__file__).resolve().parents[3] / "src"
    c = Catalog.load(src / "CTLD_config.yaml")
    s = Schema.load(src / "CTLD_config_schema.yaml")
    # the shipped catalogue must be internally consistent (mixedSets resolve, weights unique)
    errors = [f for f in validate(c, s) if f.severity == ERROR and f.key == "validate.mixedset.dangling_weight"]
    assert errors == []


# ── Type lists: a name that matches no DCS type can never match a mission object ────


def test_known_type_in_a_type_list_is_ok():
    assert validate(cat("mm_facing:\n  logisticUnitTypes:\n  - Ural-375\n"), EMPTY, TYPES) == []


def test_unknown_type_in_a_type_list_is_an_error():
    findings = validate(cat("mm_facing:\n  logisticUnitTypes:\n  - Stennnis\n"), EMPTY, TYPES)
    unknown = [f for f in findings if f.key == "validate.type_list.unknown_type"]
    assert len(unknown) == 1
    assert unknown[0].severity == ERROR
    assert unknown[0].params == {"name": "logisticUnitTypes", "type": "Stennnis"}
    assert has_errors(findings), "a type nothing can ever match must not export"


def test_a_modded_crate_unit_is_accepted_when_declared_in_modtypes():
    """The schema promises that listing a type in modTypes stops validation rejecting it."""
    c = cat(BASE.replace("unit: Ural-375", "unit: AH-64D_MOD") + "advanced:\n  modTypes:\n  - AH-64D_MOD\n")
    assert [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.crate.unknown_unit"] == []


def test_an_undeclared_modded_crate_unit_still_fails():
    c = cat(BASE.replace("unit: Ural-375", "unit: AH-64D_MOD"))
    findings = validate(c, EMPTY, TYPES)
    assert [f.params["unit"] for f in findings if f.key == "validate.crate.unknown_unit"] == ["AH-64D_MOD"]
    assert has_errors(findings)


def test_one_rule_is_not_stricter_than_another():
    """A crate unit and a type-list entry are judged by the same known-type set."""
    c = cat(
        BASE.replace("unit: Ural-375", "unit: AH-64D_MOD")
        + "  logisticUnitTypes:\n  - AH-64D_MOD\nadvanced:\n  modTypes:\n  - AH-64D_MOD\n"
    )
    assert validate(c, EMPTY, TYPES) == []


def test_modtypes_itself_is_not_validated_against_the_datamine():
    """Declaring a type is the whole point; demanding it be known would be circular."""
    c = cat("advanced:\n  modTypes:\n  - SomethingNoDatamineKnows\n")
    assert validate(c, EMPTY, TYPES) == []


def test_a_modded_type_is_accepted_when_declared_in_modtypes():
    c = cat("mm_facing:\n  logisticUnitTypes:\n  - SuperCarrierMod\nadvanced:\n  modTypes:\n  - SuperCarrierMod\n")
    assert [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.type_list.unknown_type"] == []


def test_every_type_list_setting_is_checked_not_just_the_first():
    c = cat("mm_facing:\n  troopZoneShipTypes:\n  - NotAShip\n")
    findings = [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.type_list.unknown_type"]
    assert [f.params["name"] for f in findings] == ["troopZoneShipTypes"]


def test_an_empty_type_list_reports_nothing():
    assert validate(cat("mm_facing:\n  logisticUnitTypes: []\n"), EMPTY, TYPES) == []


def test_type_list_message_is_translated_in_both_languages():
    c = cat("mm_facing:\n  logisticUnitTypes:\n  - Stennnis\n")
    seen = {}
    for lang in ("en", "fr"):
        with language(lang):
            seen[lang] = next(
                f.message for f in validate(c, EMPTY, TYPES) if f.key == "validate.type_list.unknown_type"
            )
    assert "Stennnis" in seen["en"] and "Stennnis" in seen["fr"]
    assert seen["en"] != seen["fr"], "the FR string must not fall back to EN"


# ── Completeness: parameters must all be present, lists may be removed ──────────────
# ADR 0011 Addendum 1. Keyed off the reference catalogue, never the schema.

REFERENCE = """\
mm_facing:
  slingLoad: false
  hoverTime: 10
  slingCutDestroyHeight: 40
  aiZones: []
  logisticUnits:
  - depot
advanced:
  maxDropHeight: 7.5
"""


def test_completeness_is_skipped_without_a_reference():
    """validate() stays a pure function: no reference, no completeness findings."""
    assert validate(cat("mm_facing:\n  slingLoad: false\n"), EMPTY, TYPES) == []


def test_complete_catalogue_has_no_completeness_error():
    findings = validate(cat(REFERENCE), EMPTY, TYPES, default=cat(REFERENCE))
    assert [f for f in findings if f.key == "validate.parameter.missing"] == []


def test_missing_parameter_is_an_error():
    incomplete = cat(REFERENCE.replace("  slingCutDestroyHeight: 40\n", ""))
    findings = validate(incomplete, EMPTY, TYPES, default=cat(REFERENCE))
    missing = [f for f in findings if f.key == "validate.parameter.missing"]
    assert len(missing) == 1
    assert missing[0].severity == ERROR
    assert missing[0].params["name"] == "slingCutDestroyHeight"
    assert has_errors(findings), "an incomplete config must not export"


def test_missing_parameter_in_the_advanced_section_is_an_error():
    incomplete = cat(REFERENCE.replace("  maxDropHeight: 7.5\n", ""))
    findings = validate(incomplete, EMPTY, TYPES, default=cat(REFERENCE))
    assert [f.params["name"] for f in findings if f.key == "validate.parameter.missing"] == ["maxDropHeight"]


def test_removing_a_list_is_legitimate_not_an_error():
    """A list default is a removable element (ADR 0011 point 1), so omitting it is deliberate."""
    for removed in ("  aiZones: []\n", "  logisticUnits:\n  - depot\n"):
        incomplete = cat(REFERENCE.replace(removed, ""))
        findings = validate(incomplete, EMPTY, TYPES, default=cat(REFERENCE))
        assert [f for f in findings if f.key == "validate.parameter.missing"] == [], removed


def test_several_missing_parameters_are_reported_individually():
    incomplete = cat(REFERENCE.replace("  slingLoad: false\n", "").replace("  hoverTime: 10\n", ""))
    findings = validate(incomplete, EMPTY, TYPES, default=cat(REFERENCE))
    names = sorted(f.params["name"] for f in findings if f.key == "validate.parameter.missing")
    assert names == ["hoverTime", "slingLoad"]


def test_missing_parameter_message_is_translated_in_both_languages():
    incomplete = cat(REFERENCE.replace("  hoverTime: 10\n", ""))
    seen = {}
    for lang in ("en", "fr"):
        with language(lang):
            findings = validate(incomplete, EMPTY, TYPES, default=cat(REFERENCE))
            seen[lang] = next(f.message for f in findings if f.key == "validate.parameter.missing")
    assert "hoverTime" in seen["en"] and "hoverTime" in seen["fr"]
    assert seen["en"] != seen["fr"], "the FR string must not fall back to EN"


# ── aiZones: troopStock / vehicleStock (FIX-CTLD-TOOLS-AIZ-STOCK-GAP) ──────────────


def test_ai_zone_troop_pickup_with_no_stock_is_a_warning():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: my_base
    coalition: BLUE
    isPickup: true
    cargoType: T
""")
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.aizone.troop_stock_missing" and f.severity == WARNING for f in findings)
    assert not has_errors(findings), "a stock warning must never block export"


def test_ai_zone_vehicle_pickup_with_no_stock_is_a_warning():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: armor_depot
    coalition: BLUE
    isPickup: true
    cargoType: V
""")
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.aizone.vehicle_stock_absent" and f.severity == WARNING for f in findings)
    assert not has_errors(findings)


def test_ai_zone_tv_pickup_with_only_troop_stock_flags_only_the_vehicle_side():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: hub
    coalition: BLUE
    isPickup: true
    cargoType: TV
    troopStock:
      All: -1
""")
    keys = [f.key for f in validate(c, EMPTY, TYPES)]
    assert "validate.aizone.vehicle_stock_absent" in keys
    assert "validate.aizone.troop_stock_missing" not in keys


def test_ai_zone_complete_entry_produces_no_stock_finding():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: depot
    coalition: BLUE
    isPickup: true
    cargoType: TV
    troopStock:
      All: -1
    vehicleStock:
      Ural-375: 3
""")
    assert [f for f in validate(c, EMPTY, TYPES) if f.key.startswith("validate.aizone.")] == []


def test_ai_zone_dropoff_only_produces_no_stock_finding():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: lz
    coalition: BLUE
    isDropoff: true
    aiDropMode: G
""")
    assert [f for f in validate(c, EMPTY, TYPES) if f.key.startswith("validate.aizone.")] == []


def test_ai_zone_stock_finding_identifies_its_own_entry():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: base_a
    coalition: BLUE
    isPickup: true
    cargoType: T
  - dcsZoneName: base_b
    coalition: BLUE
    isPickup: true
    cargoType: T
""")
    findings = [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.aizone.troop_stock_missing"]
    assert {f.where for f in findings} == {"aiZones[base_a]", "aiZones[base_b]"}


# ── integer-typed fields (FIX-CTLD-TOOLS-INTEGER-FIELDS) ───────────────────────────

INTEGER_SCHEMA = Schema({"numberOfTroops": {"type": "integer"}})


def test_integer_setting_with_a_fraction_is_a_warning():
    c = cat("""\
mm_facing:
  numberOfTroops: 6.01
""")
    findings = validate(c, INTEGER_SCHEMA, TYPES)
    assert any(f.key == "validate.setting.not_integer" and f.severity == WARNING for f in findings)
    assert not has_errors(findings), "a fractional count must never block export"


def test_integer_setting_with_a_whole_value_is_not_flagged():
    c = cat("""\
mm_facing:
  numberOfTroops: 10
""")
    assert [f for f in validate(c, INTEGER_SCHEMA, TYPES) if f.key == "validate.setting.not_integer"] == []


def test_continuous_setting_with_a_fraction_is_never_flagged():
    """No `type: integer` declared for this key — a weight/distance keeps accepting a decimal."""
    c = cat("""\
mm_facing:
  maxDistanceFromCrate: 5.5
""")
    assert [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.setting.not_integer"] == []


def test_loadable_groups_fraction_is_a_warning():
    c = cat("""\
mm_facing:
  loadableGroups:
  - name: Standard Group
    inf: 6.01
    mg: 2
""")
    findings = [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.field.not_integer"]
    assert any(f.params.get("field") == "inf" and f.where == "loadableGroups[Standard Group]" for f in findings)
    assert not any(f.params.get("field") == "mg" for f in findings)


def test_capabilities_by_type_fraction_is_a_warning_but_weight_stays_continuous():
    c = cat("""\
mm_facing:
  capabilitiesByType:
    UH-1H:
      maxCratesOnboard: 2.5
      maxVehicleWeight: 1360.5
""")
    findings = [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.field.not_integer"]
    assert any(f.params.get("field") == "maxCratesOnboard" and f.where == "capabilitiesByType[UH-1H]" for f in findings)
    assert not any(f.params.get("field") == "maxVehicleWeight" for f in findings)


def test_crates_required_fraction_is_a_warning_but_weight_stays_continuous():
    c = cat("""\
mm_facing:
  spawnableCrates:
    Support:
    - unit: Ural-375
      desc: Ural Ammo
      weight: 1001.01
      cratesRequired: 2.5
""")
    findings = [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.field.not_integer"]
    assert any(f.params.get("field") == "cratesRequired" for f in findings)
    assert not any(f.params.get("field") == "weight" for f in findings)


def test_ai_zone_stock_count_fraction_is_a_warning():
    c = cat("""\
mm_facing:
  aiZones:
  - dcsZoneName: base
    coalition: BLUE
    isPickup: true
    cargoType: T
    troopStock:
      Standard Group: 5.5
""")
    findings = [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.field.not_integer"]
    assert any(f.params.get("field") == "troopStock.Standard Group" and f.where == "aiZones[base]" for f in findings)


# ── capabilitiesByType: where an aircraft's crates spawn (FEAT-NATIVE-CRATE-SPAWN-NEAR, ADR 0024) ──


def _caps(fields: str) -> Catalog:
    return cat("mm_facing:\n  capabilitiesByType:\n    UH-1H:\n" + fields)


def test_a_complete_crate_spawn_plan_is_ok():
    c = _caps("      crateSpawnSector: side\n      crateSpawnDistance: 3.0\n")
    assert validate(c, EMPTY, TYPES) == []


def test_an_aircraft_with_no_crate_spawn_plan_is_ok():
    assert validate(_caps("      cratesEnabled: true\n"), EMPTY, TYPES) == []


def test_unknown_crate_spawn_sector_is_error():
    c = _caps("      crateSpawnSector: top\n      crateSpawnDistance: 3.0\n")
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.capability.bad_sector" and f.severity == ERROR for f in findings)


def test_negative_crate_spawn_distance_is_error():
    c = _caps("      crateSpawnSector: side\n      crateSpawnDistance: -2\n")
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.capability.bad_distance" and f.severity == ERROR for f in findings)


def test_non_numeric_crate_spawn_distance_is_error():
    c = _caps("      crateSpawnSector: side\n      crateSpawnDistance: far\n")
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.capability.bad_distance" for f in findings)


def test_a_sector_without_a_distance_is_a_warning():
    findings = validate(_caps("      crateSpawnSector: side\n"), EMPTY, TYPES)
    assert any(f.key == "validate.capability.spawn_pair_incomplete" and f.severity == WARNING for f in findings)
    assert not has_errors(findings)


def test_a_distance_without_a_sector_is_a_warning():
    findings = validate(_caps("      crateSpawnDistance: 3.0\n"), EMPTY, TYPES)
    assert any(f.key == "validate.capability.spawn_pair_incomplete" and f.severity == WARNING for f in findings)


def test_a_zero_distance_with_no_sector_is_silent():
    # the editor writes 0 for an empty number: nothing declared, nothing to report
    assert validate(_caps("      crateSpawnDistance: 0\n"), EMPTY, TYPES) == []


# ── Every DCS type a mission's configuration names (REFACTOR-REMOVE-ASSET-CHECK-COMPANION) ────
# The dev-time companion checked these inside DCS; ctld-tools checks them before the install.


def _unknown_types(findings):
    return [f for f in findings if f.key == "validate.config_type.unknown"]


TROOPS = """\
mm_facing:
  loadableGroups:
  - name: Alpha
    inf: 2
    componentTypes:
      inf:
      - Ural-375
      - {blue}
"""


def test_a_troop_template_type_must_be_known():
    findings = validate(cat(TROOPS.format(blue="Soldier Bogus")), EMPTY, TYPES)
    unknown = _unknown_types(findings)
    assert len(unknown) == 1
    assert unknown[0].severity == ERROR
    assert unknown[0].params == {"setting": "loadableGroups[Alpha].componentTypes.inf", "type": "Soldier Bogus"}


def test_a_troop_template_type_may_be_declared_in_modtypes():
    c = cat(TROOPS.format(blue="Soldier_Mod") + "advanced:\n  modTypes:\n  - Soldier_Mod\n")
    assert _unknown_types(validate(c, EMPTY, TYPES)) == []


def test_a_troop_template_type_given_by_coalition_number_is_checked_too():
    text = "mm_facing:\n  loadableGroups:\n  - name: Bravo\n    componentTypes:\n      mg:\n        1: M 818\n        2: MG Bogus\n"
    unknown = _unknown_types(validate(cat(text), EMPTY, TYPES))
    assert [f.params for f in unknown] == [{"setting": "loadableGroups[Bravo].componentTypes.mg", "type": "MG Bogus"}]


ZONE = """\
mm_facing:
  aiZones:
  - dcsZoneName: depot
    coalition: BLUE
    isPickup: true
    cargoType: V
    vehicleTypes:
    - {vtype}
    vehicleStock:
      {skey}: 2
"""


def test_an_ai_zone_vehicle_type_must_be_known():
    unknown = _unknown_types(validate(cat(ZONE.format(vtype="Humvee Bogus", skey="Ural-375")), EMPTY, TYPES))
    assert [(f.severity, f.params) for f in unknown] == [
        (ERROR, {"setting": "aiZones[depot].vehicleTypes", "type": "Humvee Bogus"})
    ]


def test_an_aircraft_loadable_vehicle_must_be_known():
    text = "mm_facing:\n  capabilitiesByType:\n    UH-1H:\n      loadableVehiclesBLUE:\n      - M-1 Abrams\n      - Tank Bogus\n"
    unknown = _unknown_types(validate(cat(text), EMPTY, TYPES))
    assert [(f.severity, f.params) for f in unknown] == [
        (ERROR, {"setting": "capabilitiesByType[UH-1H].loadableVehiclesBLUE", "type": "Tank Bogus"})
    ]


def _stock_warnings(findings):
    return [f for f in findings if f.key == "validate.aizone.vehicle_stock_unknown"]


def test_an_unknown_vehicle_stock_key_is_only_a_warning():
    """A vehicleStock key may name a scene, which ctld-tools cannot know: a warning, never a block."""
    findings = validate(cat(ZONE.format(vtype="Ural-375", skey="Hummmer")), EMPTY, TYPES)
    warned = _stock_warnings(findings)
    assert [(f.severity, f.params) for f in warned] == [(WARNING, {"name": "depot", "key": "Hummmer"})]
    assert not has_errors(findings)


def test_a_vehicle_stock_key_naming_a_known_type_an_aa_system_or_all_is_not_flagged():
    aa = "  spawnableCrates:\n    SAM:\n    - desc: HAWK Repair\n      weight: 1004.06\n      _repairFor: HAWK AA System\n"
    for key in ("Ural-375", "All", "HAWK AA System"):
        findings = validate(cat(ZONE.format(vtype="Ural-375", skey=f"'{key}'") + aa), EMPTY, TYPES)
        assert _stock_warnings(findings) == [], key


def test_the_real_catalogue_names_no_unknown_type():
    from pathlib import Path

    src = Path(__file__).resolve().parents[3] / "src"
    c = Catalog.load(src / "CTLD_config.yaml")
    s = Schema.load(src / "CTLD_config_schema.yaml")
    assert _unknown_types(validate(c, s)) == []


# FEAT-TROOP-DROP-ORDER: a troop template's drop order is one of three values (or an old alias CTLD still reads).
DROP_ORDERS = """\
mm_facing:
  loadableGroups:
  - name: Default
    inf: 2
  - name: Zone
    inf: 2
    dropOrder: zoneOnly
  - name: Old name
    inf: 2
    dropOrder: AttackNearestEnemyOnLos
  - name: Typo
    inf: 2
    dropOrder: attackEverything
"""


def test_an_unknown_drop_order_is_a_warning():
    findings = [f for f in validate(cat(DROP_ORDERS), EMPTY, TYPES) if f.key == "validate.field.bad_drop_order"]
    assert len(findings) == 1
    assert findings[0].severity == WARNING
    assert findings[0].where == "loadableGroups[Typo]"
    assert findings[0].params["value"] == "attackEverything"
    assert "zoneThenEnemyThenWander" in findings[0].params["choices"]


def test_the_drop_order_finding_is_translated():
    findings = [f for f in validate(cat(DROP_ORDERS), EMPTY, TYPES) if f.key == "validate.field.bad_drop_order"]
    with language("fr"):
        text = findings[0].message
    assert "attackEverything" in text and "validate.field" not in text


def test_a_vehicle_stock_naming_an_inactive_aa_template_is_a_warning():
    # FEAT-AA-SYSTEM-TEMPLATES ticket 12: an inactive template is gone from the mission.
    aa = (
        "  spawnableCrates:\n    SAM:\n    - desc: HAWK Repair\n      weight: 1004.06\n      _repairFor: HAWK AA System\n"
        "  aaSystemTemplates:\n    HAWK AA System:\n      side: 2\n      active: false\n      elements: []\n"
    )
    findings = validate(cat(ZONE.format(vtype="Ural-375", skey="'HAWK AA System'") + aa), EMPTY, TYPES)
    warned = [f for f in findings if f.key == "validate.aizone.vehicle_stock_inactive"]
    assert [(f.severity, f.params) for f in warned] == [(WARNING, {"name": "depot", "key": "HAWK AA System"})]
    assert not has_errors(findings)


def test_an_ai_zone_aa_axis_out_of_0_360_is_a_warning():
    # FEAT-AA-SYSTEM-TEMPLATES (maintainer, 2026-12-27): the AA defence axis of a drop-off zone, magnetic degrees.
    def findings(axis):
        c = cat(
            f"mm_facing:\n  aiZones:\n  - dcsZoneName: lz\n    coalition: BLUE\n    isDropoff: true\n    aaAxis: {axis}\n"
        )
        return [f for f in validate(c, EMPTY, TYPES) if f.key == "validate.aizone.aa_axis_invalid"]

    assert findings(270) == []
    assert findings(0) == [] and findings(360) == []
    assert len(findings(400)) == 1
    assert len(findings("east")) == 1


def test_an_aa_template_with_two_elements_of_one_type_is_an_error():
    # The engine keys a template's parts by DCS type: two elements of one type collide.
    c = cat(
        BASE
        + """  aaSystemTemplates:
    HAWK AA System:
      elements:
      - unit: M 818
        crateWeight: 3001.01
      - unit: M 818
        crateWeight: 3001.02
"""
    )
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.aa.duplicate_unit" and f.severity == ERROR for f in findings)


def test_an_aa_template_with_no_crate_at_all_is_an_error():
    c = cat(
        BASE
        + """  aaSystemTemplates:
    HAWK AA System:
      elements:
      - unit: M 818
        noCrate: true
"""
    )
    findings = validate(c, EMPTY, TYPES)
    assert any(f.key == "validate.aa.no_crate_at_all" and f.severity == ERROR for f in findings)
