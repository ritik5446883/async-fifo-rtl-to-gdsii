# Asynchronous FIFO — RTL to GDSII

A parameterizable dual-clock FIFO, verified with SystemVerilog and implemented using a 90 nm ASIC flow. This project explores clock-domain crossing (CDC), randomized verification, timing constraints, physical implementation, and post-layout simulation.

**Implementation milestone:** December 2026 · **Author:** Ritik Choudhary

> **Portfolio status:** RTL, SystemVerilog verification sources, timing constraints and regression scripts are available in this repository. The recorded RTL-to-GDSII implementation and post-layout directed simulation are complete. UVM is a planned extension.

## Highlights

| Metric | Result |
|---|---:|
| Default data width × depth | 8 bits × 16 words |
| Directed asynchronous FIFO tests | 11/11 passed at RTL, post-synthesis and post-layout |
| Random clock/seed regression | 15/15 passed, 5,478 transferred words |
| Parameter regression | 14/14 passed |
| Defined write/read functional covergroups | 100% each in the coverage-enabled run |
| Final non-filler / total placed instances | 408 / 1,107 |
| Post-route setup / hold slack | +6.409 ns / +0.002 ns |
| Innovus DRC / connectivity violations | 0 / 0 |
| Post-layout SDF path-delay annotation | 896/896 (100%) |
| Exported GDSII | Independently opened in Calibre DESIGNrev |

## Architecture

```mermaid
flowchart LR
    W["Write controller"] --> M["FIFO storage"]
    M --> R["Read controller"]
    W -->|"Write Gray pointer"| S1["Two-stage read-domain synchronizer"]
    S1 --> R
    R -->|"Read Gray pointer"| S2["Two-stage write-domain synchronizer"]
    S2 --> W
    A["Active-low reset"] --> B["Write reset synchronizer"]
    A --> C["Read reset synchronizer"]
    B --> W
    C --> R
```

- Binary read/write pointers address memory; an extra wrap bit distinguishes empty from full.
- Gray-coded pointer representations cross the independent clock domains through two-stage synchronizers.
- Each clock domain uses asynchronous reset assertion and synchronized deassertion.
- Requests are accepted only when the appropriate ready signal is asserted.
- Synchronizer latency may cause conservative deassertion of full and empty. Functional CDC simulation does not replace structural/formal CDC signoff.

## Verification

The self-checking SystemVerilog environment uses a reference queue and scoreboarding, directed tests, randomized stimulus, assertions and covergroups. It exercises reset, overflow/underflow protection, FIFO ordering, pointer wraparound, concurrent transfers and varying clock relationships.

| Random configuration | Write half-period (ps) | Read half-period (ps) | Seed 101 | Seed 202 | Seed 303 |
|---|---:|---:|---:|---:|---:|
| Fast write | 5000 | 7000 | 457 | 479 | 485 |
| Fast read | 8000 | 4000 | 416 | 376 | 382 |
| Equal frequency | 5000 | 5000 | 657 | 665 | 650 |
| Extreme fast write | 2000 | 10000 | 134 | 142 | 144 |
| Extreme fast read | 10000 | 2000 | 174 | 155 | 162 |

All runs passed, with matched accepted write/read counts and no remaining words. The advanced corner test additionally verified reset with pending data and coincident clock edges. Parameter regressions covered depths from 2 to 64 words and data widths from 1 to 32 bits.

## ASIC implementation

`RTL → verification → synthesis → STA → floorplan → power planning → placement → CTS → routing → RC extraction → tie-cell ECO → GDSII → post-layout GLS`

- Technology: GPDK 90 nm
- Write/read clock periods: 10 ns / 14 ns
- Die: 98.89 × 93.96 µm (~9,291.7 µm²)
- Synthesized standard cells: 389
- Final instances: 408 non-filler, 699 filler, including 2 tie-high cells among non-filler cells
- Unique cell types: 38
- Tools: Cadence Xcelium, SimVision, Genus, Innovus (Stylus Common UI), Calibre DESIGNrev

## Repository organization

| Directory | Contents |
|---|---|
| `rtl/` | Original Verilog RTL, including synchronous baseline |
| `tb/` | Directed, randomized, corner, parameter and GLS testbenches |
| `assertions/` | SystemVerilog assertions |
| `verification/` | Functional coverage and verification source |
| `constraints/` | User-authored timing constraints |
| `scripts/` | Simulation and regression scripts |
| `docs/` | Sanitized design documentation and permitted illustrations, when added |

## Reproducing the RTL tests

Use a SystemVerilog-capable simulator. The recorded simulations used Cadence Xcelium 25.03; configure your own licensed environment and any necessary paths before running:

```sh
mkdir -p sim
xrun -sv -access +rwc \
  rtl/fifo_reset_sync.v rtl/fifo_ptr_sync.v \
  rtl/fifo_wr_ctrl.v rtl/fifo_rd_ctrl.v rtl/fifo_mem.v rtl/async_fifo.v \
  tb/tb_async_fifo.sv -top tb_async_fifo -l sim/async_fifo.log
```

Existing regression scripts use Xcelium and may need local simulator configuration. No proprietary PDK libraries or generated physical implementation databases are distributed here. The gate-level tests additionally require an independently generated compatible netlist, SDF and licensed cell simulation models.

## Scope and limitations

- The reported physical checks are Innovus checks, not independent foundry-level DRC/LVS. Compatible signoff rule decks were not available in the investigated installation.
- Timing analysis used the configured MMMC views with a shared RC corner, non-OCV analysis and SI disabled. The 2 ps hold margin is small.
- Post-layout directed simulation passed with zero SDF annotation errors and 662 warnings. The reported timing-check annotation was 100% (2,287/2,287), but some negative check limits were clipped to zero; interconnect annotation percentage was not established.
- Functional covergroup coverage is not code coverage or exhaustive verification.
- The completed verification environment is SystemVerilog-based; UVM is planned, not claimed as completed.

This is an educational design and verification project and not a tapeout-qualified design.
