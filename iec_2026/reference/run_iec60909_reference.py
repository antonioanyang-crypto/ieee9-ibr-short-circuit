#!/usr/bin/env python3
"""Independent IEC 60909-0:2026 fixed-current-source comparison.

This is a controlled thesis comparison, not a declaration of full IEC
compliance.  The available IEEE 9-bus generator Xd' values are used as
documented proxies for the missing saturated Xd'' data and IEC correction
factors are not applied.
"""
from __future__ import annotations

import csv
import json
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
VALIDATION = ROOT / "validation"
PARAMETRIC = DATA / "full_scenario_reference.csv"
P = json.loads((DATA / "IEEE9_IBR_frozen_parameters_v6.2.json").read_text(encoding="utf-8"))
with (DATA / "line_sequence_parameters_v6.1.csv").open(encoding="utf-8-sig") as f:
    LINES = list(csv.DictReader(f))

SBASE_MVA = float(P["base"]["Sbase_MVA"])
IBASE_KA = float(P["base"]["Ibase_HV_kA"])
NBUS = len(P["buses"])
FAULT_BUS = int(P["fault_study"]["main_fault_bus"]) - 1
CMAX = 1.10
ASSUMED_SOURCE_CURRENT_DEVICE_PU = 1.10
A = np.exp(2j * np.pi / 3)


def add_series_branch(ybus: np.ndarray, fbus: int, tbus: int, r: float, x: float) -> None:
    """Add only the series branch; Line shunts are omitted in this benchmark."""
    i, j = fbus - 1, tbus - 1
    y = 1 / complex(r, x)
    ybus[i, i] += y
    ybus[j, j] += y
    ybus[i, j] -= y
    ybus[j, i] -= y


def scenario(sid: str) -> dict:
    return next(s for s in P["scenarios"] if s["id"] == sid)


def build_iec_networks(sid: str) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Build the documented IEC-style sequence network.

    Non-rotating loads and all line shunt admittances are excluded.  Active
    synchronous sources use the available Xd' and assumed X2 as proxies.
    """
    y1 = np.zeros((NBUS, NBUS), complex)
    y2 = np.zeros_like(y1)
    y0 = np.zeros_like(y1)

    for tr in P["transformers"]:
        add_series_branch(y1, tr["lv_bus"], tr["hv_bus"], tr["r1_pu"], tr["x1_pu"])
        add_series_branch(y2, tr["lv_bus"], tr["hv_bus"], tr["r2_pu"], tr["x2_pu"])
        h = tr["hv_bus"] - 1
        y0[h, h] += 1 / complex(tr["r0_pu"], tr["x0_pu"])

    for row in LINES:
        fbus, tbus = int(row["from_bus"]), int(row["to_bus"])
        add_series_branch(y1, fbus, tbus, float(row["r1_pu"]), float(row["x1_pu"]))
        add_series_branch(y2, fbus, tbus, float(row["r2_pu"]), float(row["x2_pu"]))
        add_series_branch(y0, fbus, tbus, float(row["r0_pu"]), float(row["x0_pu"]))

    active = set(scenario(sid)["synchronous_generators"])
    for gen in P["generators"]:
        if gen["id"] not in active:
            continue
        b = gen["bus"] - 1
        y1[b, b] += 1 / (1j * float(gen["xdp_pu"]))
        y2[b, b] += 1 / (1j * float(gen["x2_assumed_pu"]))

    active0 = np.where(np.max(np.abs(y0), axis=1) > 1e-14)[0]
    z0 = np.zeros_like(y0)
    z0[np.ix_(active0, active0)] = np.linalg.inv(y0[np.ix_(active0, active0)])
    return np.linalg.inv(y1), np.linalg.inv(y2), z0


def converter_transfer(z1: np.ndarray, sid: str) -> tuple[float, dict[str, tuple[int, float]]]:
    """Return sum(|Zij| I_kPC,j) in per unit and each unit's contribution."""
    details: dict[str, tuple[int, float]] = {}
    total = 0.0
    active_ibrs = set(scenario(sid)["ibrs"])
    for dev in P["ibr_devices"]:
        if dev["id"] not in active_ibrs:
            continue
        isource = ASSUMED_SOURCE_CURRENT_DEVICE_PU * float(dev["Srated_MVA"]) / SBASE_MVA
        hv_buses = [tr["hv_bus"] for tr in P["transformers"] if tr["lv_bus"] == dev["bus"]]
        if len(hv_buses) != 1:
            raise ValueError(f"Expected one step-up transformer for {dev['id']} at bus {dev['bus']}")
        hv_bus = hv_buses[0]
        term = abs(z1[FAULT_BUS, hv_bus - 1]) * isource
        details[dev["id"]] = (hv_bus, term)
        total += term
    return total, details


def calculate_case(sid: str, fault: str) -> dict:
    z1m, z2m, z0m = build_iec_networks(sid)
    z1 = z1m[FAULT_BUS, FAULT_BUS]
    z2 = z2m[FAULT_BUS, FAULT_BUS]
    z0 = z0m[FAULT_BUS, FAULT_BUS]
    transfer, detail = converter_transfer(z1m, sid)
    drive = CMAX + transfer

    earth = float("nan")
    l2 = float("nan")
    l3 = float("nan")
    if fault == "3PH":
        factor = 1 / abs(z1)
        equation = "IEC 60909-0:2026 (51)"
    elif fault == "LL":
        factor = np.sqrt(3) / abs(z1 + z2)
        equation = "IEC 60909-0:2026 (52)"
    elif fault == "SLG":
        factor = 3 / abs(z1 + z2 + z0)
        equation = "IEC 60909-0:2026 (57)"
    elif fault == "LLG":
        den = z1 * z2 + z1 * z0 + z2 * z0
        factor_l2 = abs(np.sqrt(3) * (z0 - A * z2) / den)
        factor_l3 = abs(np.sqrt(3) * (z0 - A**2 * z2) / den)
        factor_e = abs(3 * z2 / den)
        l2, l3, earth = factor_l2 * drive, factor_l3 * drive, factor_e * drive
        factor = max(factor_l2, factor_l3)
        equation = "IEC 60909-0:2026 (54)-(56)"
    else:
        raise ValueError(f"Unsupported fault: {fault}")

    pfo = factor * CMAX
    pf = factor * transfer
    total = pfo + pf
    penetration = int(scenario(sid)["nominal_ibr_penetration_percent"])
    return {
        "scenario": sid,
        "penetration_percent": penetration,
        "fault": fault,
        "equation": equation,
        "cmax": CMAX,
        "I_PFO_pu": pfo,
        "I_PF_pu": pf,
        "I_total_pu": total,
        "I_total_kA_at_230kV": total * IBASE_KA,
        "I_L2_pu": l2,
        "I_L3_pu": l3,
        "I_earth_pu": earth,
        "Z1ii_mag_pu": abs(z1),
        "Z2ii_mag_pu": abs(z2),
        "Z0ii_mag_pu": abs(z0),
        "source_bus_IBR2": detail.get("IBR2", (float("nan"), 0.0))[0],
        "source_bus_IBR3": detail.get("IBR3", (float("nan"), 0.0))[0],
        "transfer_IBR2_pu_voltage": detail.get("IBR2", (float("nan"), 0.0))[1],
        "transfer_IBR3_pu_voltage": detail.get("IBR3", (float("nan"), 0.0))[1],
    }


def add_parametric_comparison(rows: list[dict]) -> None:
    with PARAMETRIC.open(encoding="utf-8-sig") as f:
        source = list(csv.DictReader(f))
    main = {(r["scenario"], r["fault"]): r for r in source}
    assert len(source) == len(main) == 16, "Expected 16 unique main-model cases"
    for row in rows:
        value = float(main[(row["scenario"], row["fault"])]["I_fault_phase_max_pu"])
        assert np.isfinite(value) and value > 0, "Invalid main-model current"
        delta = row["I_total_pu"] - value
        row["parametric_model_pu"] = value
        row["IEC_minus_parametric_pu"] = delta
        row["IEC_minus_parametric_percent"] = 100 * delta / value


def validate(rows: list[dict]) -> None:
    assert len(rows) == 16
    assert all(np.isfinite(r["I_total_pu"]) and r["I_total_pu"] > 0 for r in rows)
    assert all(abs(r["I_total_pu"] - r["I_PFO_pu"] - r["I_PF_pu"]) < 1e-12 for r in rows)
    for fault in ("3PH", "LL", "SLG", "LLG"):
        p0 = next(r for r in rows if r["scenario"] == "P0" and r["fault"] == fault)
        assert p0["I_PF_pu"] == 0.0
    for row in rows:
        active = scenario(row["scenario"])["ibrs"]
        for dev, bus in (("IBR2", 7), ("IBR3", 9)):
            actual = row[f"source_bus_{dev}"]
            assert actual == bus if dev in active else np.isnan(actual)
        if row["fault"] == "LLG":
            assert np.isfinite(row["I_earth_pu"])
            assert abs(row["I_total_pu"] - max(row["I_L2_pu"], row["I_L3_pu"])) < 1e-12
    # With the same source composition and cmax, formula (53) must hold for P0.
    p03 = next(r for r in rows if r["scenario"] == "P0" and r["fault"] == "3PH")
    p0ll = next(r for r in rows if r["scenario"] == "P0" and r["fault"] == "LL")
    assert abs(p0ll["I_total_pu"] - np.sqrt(3) * p03["I_total_pu"] / 2) < 1e-10


def main() -> None:
    rows = [calculate_case(s, f) for s in ("P0", "P26", "P50", "P76") for f in ("3PH", "LL", "SLG", "LLG")]
    add_parametric_comparison(rows)
    validate(rows)
    VALIDATION.mkdir(parents=True, exist_ok=True)
    with (VALIDATION / "iec60909_reference.csv").open("w", newline="", encoding="utf-8-sig") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    manifest = {
        "status": "PASS",
        "cases": 16,
        "standard": "IEC 60909-0:2026",
        "version": "1.1",
        "producer": "Python",
        "main_model_reference": json.loads((DATA / "parametric_reference_provenance.json").read_text(encoding="utf-8")),
        "source_bus_high_voltage": {"IBR2": 7, "IBR3": 9},
        "clauses": ["5.2.1–5.2.4", "6.11.5", "7.1.2", "7.2", "7.3", "7.4", "7.5"],
        "cmax": CMAX,
        "IBR_current_device_pu_assumption": ASSUMED_SOURCE_CURRENT_DEVICE_PU,
        "scope": "controlled comparison; not full IEC compliance",
        "limitations": [
            "available Xd-prime used as proxy for missing saturated Xd-double-prime",
            "IEC generator and transformer correction factors not applied",
            "manufacturer fault-type-specific IBR currents unavailable; 1.1 pu used for all four faults",
            "line shunt admittances omitted in all sequences for this benchmark",
            "frozen line resistance used without a separate 20 C conversion",
        ],
    }
    (VALIDATION / "iec60909_reference_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print("IEC 60909-0:2026 PYTHON REFERENCE: PASS")
    for r in rows:
        print(f"{r['scenario']:>3s}/{r['fault']:<3s}  IEC={r['I_total_pu']:.9f} pu  "
              f"PFO={r['I_PFO_pu']:.9f}  PF={r['I_PF_pu']:.9f}  "
              f"main={r['parametric_model_pu']:.9f}  diff={r['IEC_minus_parametric_percent']:+.3f}%")


if __name__ == "__main__":
    main()
