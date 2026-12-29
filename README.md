# Asynchronous FIFO — RTL to GDSII

A parameterizable dual-clock FIFO, verified with SystemVerilog, assertions and a reusable UVM environment, and implemented using a 90 nm ASIC flow. This project explores clock-domain crossing (CDC), randomized verification, timing constraints, physical implementation, and post-layout simulation.

**Implementation milestone:** December 2026 · **Author:** Ritik Choudhary

> **Portfolio status:** RTL, SystemVerilog and UVM verification sources, timing constraints and regression scripts are available in this repository. The recorded RTL-to-GDSII implementation and post-layout directed simulation are complete; the UVM directed, reset and 25-run random regression tests have passed.

## Highlights

| Metric | Result |
|---|---:|
| Default data width × depth | 8 bits × 16 words |
| Directed asynchronous FIFO tests | 11/11 passed at RTL, post-synthesis and post-layout |
| Random clock/seed regression | 15/15 passed, 5,478 transferred words |
| Parameter regression | 14/14 passed |
| UVM multi-clock / multi-seed regression | 25/25 passed; 5 clock pairs × 5 seeds |
| UVM regression data integrity | 10,016 accepted writes, reads and matched reads |
| UVM directed functional coverage | 100% of defined write and read bins |
| Defined write/read functional covergroups | 100% each in the coverage-enabled run |
| Final non-filler / total placed instances | 408 / 1,107 |
| Post-route setup / hold slack | +6.409 ns / +0.002 ns |
| Innovus DRC / connectivity violations | 0 / 0 |
| Post-layout SDF path-delay annotation | 896/896 (100%) |
| Exported GDSII | Independently opened in Calibre DESIGNrev |

## Learning objectives

- Design a dual-clock RTL block with safe pointer synchronization and independent reset release.
- Verify data ordering, reset recovery, wraparound and clock-ratio corner cases using self-checking SystemVerilog and UVM.
- Practice timing constraints, synthesis, physical implementation and gate-level simulation.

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

### UVM verification

The reusable UVM environment uses separate write/read agents, transaction classes, sequences, sequencers, drivers, monitors, analysis ports, a reference-queue scoreboard and functional coverage subscribers. A virtual sequencer coordinates the independent clock domains. The UVM testbench uses the default 16-word × 8-bit FIFO configuration; the separate SystemVerilog parameter regression exercises other widths and depths.

```mermaid
flowchart TD
    T[UVM test] --> V[Virtual sequence / sequencer]
    V --> WS[Write sequencer]
    V --> RS[Read sequencer]
    WS --> WD[Write driver]
    RS --> RD[Read driver]
    WD --> DUT[Async FIFO]
    RD --> DUT
    DUT --> WM[Write monitor]
    DUT --> RM[Read monitor]
    WM --> SB[Scoreboard]
    RM --> SB
    WM --> WC[Write coverage]
    RM --> RC[Read coverage]
```

#### Randomized regression

Each run requested 1,000 randomized write sequence items and 1,000 randomized read sequence items, followed by 32 read requests to drain the FIFO. Five clock pairs were exercised with seeds 101, 202, 303, 404 and 505, using Xcelium 25.03 and CDNS-UVM 1.1d.

| Configuration | Runs passed | Accepted writes / matched reads |
|---|---:|---:|
| Fast write | 5/5 | 2,734 |
| Fast read | 5/5 | 1,961 |
| Equal frequency (coincident clock edges) | 5/5 | 3,679 |
| Extreme fast write | 5/5 | 812 |
| Extreme fast read | 5/5 | 830 |
| **Total** | **25/25** | **10,016** |

All random runs had zero remaining words and zero UVM errors/fatal errors. The full results, including coverage for each run, are available in [the regression CSV](reports/verification/uvm_regression_summary.csv).

#### Regression visualizations

The charts are generated from the recorded CSV; these are measured simulation results rather than illustrative waveforms.

![UVM regression: matched reads by clock configuration and random seed](docs/images/uvm-regression-matched-reads.svg)

![UVM regression: write and read functional coverage by clock configuration and random seed](docs/images/uvm-regression-functional-coverage.svg)

#### Directed and reset tests

| Test | Recorded result |
|---|---|
| Virtual sequence integration | PASS; 60 accepted writes and 60 matched reads |
| Directed fill/drain and pointer wraparound | PASS; 32 accepted writes and 32 matched reads; 8 blocked writes and 12 blocked reads |
| Directed functional coverage | 100% of defined write and read covergroup bins |
| Reset with pending data and recovery | PASS; 16 accepted writes = 8 matched reads + 8 reset-discarded words |
| UVM errors/fatal errors in these tests | 0 |

The 100% figure refers to the defined functional bins in the directed test, not code coverage, exhaustive verification, or 100% coverage in every randomized run.

#### Running UVM regression

Configure a licensed Xcelium environment with UVM support, then run from the repository root:

```sh
bash scripts/run_uvm_regression.sh
```

The script produces logs and a CSV summary under `sim/uvm/regression/`. See [UVM sources](verification/uvm/) and [regression file list](scripts/uvm_regression.f).

## ASIC implementation

`RTL → verification → synthesis → STA → floorplan → power planning → placement → CTS → routing → RC extraction → tie-cell ECO → GDSII → post-layout GLS`

- Technology: GPDK 90 nm
- Write/read clock periods: 10 ns / 14 ns
- Die: 98.89 × 93.96 µm (~9,291.7 µm²)
- Synthesized standard cells: 389
- Final instances: 408 non-filler, 699 filler, including 2 tie-high cells among non-filler cells
- Unique cell types: 38
- Tools: Cadence Xcelium, SimVision, Genus, Innovus (Stylus Common UI), Calibre DESIGNrev

## Evidence and design review

- [Recorded physical-design and simulation screenshots](Images/) (archived original captures; filenames reflect capture time).
- [Recorded UVM regression data](reports/verification/uvm_regression_summary.csv).
- [Implementation and timing summary](docs/results/implementation_summary.md) (curated from the recorded project metrics, not a replacement for raw tool reports).

## Repository organization

| Directory | Contents |
|---|---|
| `rtl/` | Original Verilog RTL, including synchronous baseline |
| `tb/` | Directed, randomized, corner, parameter and GLS testbenches |
| `assertions/` | SystemVerilog assertions |
| `verification/` | Functional coverage and verification source |
| `verification/uvm/` | UVM interface, package, agents, scoreboard, coverage, virtual sequencer and tests |
| `reports/verification/` | Recorded UVM regression summary CSV |
| `constraints/` | User-authored timing constraints |
| `scripts/` | Simulation and regression scripts |
| `docs/` | Curated implementation summary and measured-regression charts |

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
- The UVM results exercise the default FIFO configuration with active agents; passive-only operation, arbitrary short reset pulses, and reset interrupting an in-flight transaction are not established by the reported runs.

This is an educational design and verification project and not a tapeout-qualified design.
