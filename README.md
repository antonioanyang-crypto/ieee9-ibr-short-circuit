# IEEE 9-bus short-circuit analysis with inverter-based resources

Reproduction files for *A Simplified Parameterized Current Injection Model for Phasor-Domain Short-Circuit Analysis of Inverter-Based Resources* by Anyang Li and Miguel Martínez-Lozano. The study applies four bolted fault types at bus 8 under four generation scenarios.

## Requirements

- MATLAB R2025b was used for the reported runs.
- The OpenDSS checks require Windows and a registered 64-bit OpenDSS COM engine. The archived results were produced with OpenDSS 11.0.0.1.
- Python with NumPy is needed only to regenerate the independent reference CSVs. The two reference CSVs are included.

## Run the cases

In MATLAB, change the current folder to the module shown below and run its entry point. Each module contains its inputs and writes new results to its own `outputs/`. The `expected/` directories contain archived results for comparison. Run the entry points separately and keep each module's source folder on the MATLAB path only while using that module.

| Module | MATLAB entry point | Manuscript result |
| --- | --- | --- |
| `matlab/` | `run_full_scenarios` | Sixteen parameterized-model cases. Iteration counts, bus voltages, IBR currents, and maximum phase fault currents in Sections 5.1–5.3. |
| `opendss/` | `run_full16_opendss_com_validation` | Fixed-injection and closed-loop checks against the three-phase OpenDSS model in Section 5.1. |
| `lookup_table/` | `run_kunwar_comparison` | Explicit and lookup-table results for the line-to-line and single-line-to-ground faults in S2, Section 5.2. |
| `iec_2026/` | `run_iec60909_comparison` | Sixteen simplified engineering benchmark cases in Section 5.4 and the data for Figures 4 and 5. |

The modules use `P0`, `P26`, `P50`, and `P76` for manuscript scenarios S0, S1, S2, and S3, respectively. Fault codes `3PH`, `LL`, `SLG`, and `LLG` denote three-phase, line-to-line, single-line-to-ground, and line-to-line-to-ground faults.

For independent reference regeneration, run these commands from the repository root:

```text
python matlab/validation/reference_full_scenarios.py
python iec_2026/reference/run_iec60909_reference.py
```

## Data and comparison assumptions

Network impedances, control parameters, and pre-fault states are fixed inputs. The OpenDSS module uses a fault resistance of 1e-6 ohm as its approximation of a bolted fault. The IEC benchmark uses the maximum initial short-circuit current equations of IEC 60909-0:2026 under the network and source assumptions in Section 3.5. The IBR source magnitude is fixed at 1.10 p.u. on the device base in all IEC benchmark cases. The voltage factor at the 230 kV fault bus is 1.10. Both OpenDSS and IEC use archived MATLAB data; see [Data sources](DATA_SOURCES.md).
