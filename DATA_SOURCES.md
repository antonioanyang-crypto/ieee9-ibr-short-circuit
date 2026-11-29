# Data sources

## Case inputs

- `IEEE9_IBR_frozen_parameters_v6.2.json` and `line_sequence_parameters_v6.1.csv` record the IEEE 9-bus network and the parameters adopted in this study. For the base system, see P. M. Anderson and A. A. Fouad, *Power System Control and Stability*, 2nd ed., 2003. The negative-sequence line parameters are set equal to the positive-sequence values. The zero-sequence line values are study approximations informed by OPAL-RT Technologies, *IEEE 9 Bus System Example*, version R0, 2017, Table 4.
- `prefault_scenarios_v6.1.csv` contains the pre-fault operating points used by the iterative solvers. `step5_model_parameters.json` contains the study's IBR and iteration settings.
- `lookup_table/data/kunwar_2025_table2.csv` transcribes the tabulated values in Table 2 of D. R. Kunwar and S. Brahma, “Comprehensive Phasor Domain Short Circuit Analysis of Bulk Power Transmission Systems in Presence of Inverter-Based Resources,” *IEEE Access*, 13, 45795–45808, 2025. [DOI 10.1109/ACCESS.2025.3550297](https://doi.org/10.1109/ACCESS.2025.3550297). The article is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The table values are represented as CSV with column names for voltage magnitude, current magnitude, and lag angle.
- `opendss/data/full16_reference.json` and the pre-fault injection snapshot in `opendss/data/matlab_v1_1_snapshot/` supply the saved MATLAB targets for the COM checks. `iec_2026/data/full_scenario_reference.csv` records the MATLAB currents used as the denominator in the relative IEC comparison. Its source and SHA-256 are recorded alongside it.

## Archived results

Each `expected/` directory contains selected outputs of the calculation version used to prepare the manuscript. The main model and IEC folders include independent reference CSVs in `validation/`. Reruns generate their own `outputs/`; the expected files document the values used for the manuscript.
