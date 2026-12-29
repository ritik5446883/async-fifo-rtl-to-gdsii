# Recorded asynchronous FIFO ASIC implementation summary

Curated from the recorded implementation milestone and existing README; these are not new tool runs or independently reproduced measurements.

| Metric | Recorded result |
|---|---|
| Technology | GPDK 90 nm |
| Nominal write/read periods | 10 ns / 14 ns |
| Die area | 98.89 × 93.96 µm (approximately 9,292 µm²) |
| Synthesized standard cells | 389 |
| Non-filler / total placed instances | 408 / 1,107 |
| Post-route setup / hold slack | +6.409 ns / +0.002 ns |
| Innovus DRC / connectivity violations | 0 / 0 |
| Post-layout SDF path-delay annotation | 896/896 (100%) |
| Post-layout directed simulation | 11/11 cases passed |
| GDSII viewer check | Opened in Calibre DESIGNrev |

The 2 ps reported hold margin is small. Timing used the configured MMMC views with a shared RC corner, non-OCV analysis and SI disabled. Foundry signoff DRC/LVS, full CDC signoff and manufacturing readiness are not established. The post-layout simulation had SDF warnings; see the main README for qualifications.

Supporting evidence: [recorded UVM CSV](../../reports/verification/uvm_regression_summary.csv) and [archived screenshots](../../Images/).
