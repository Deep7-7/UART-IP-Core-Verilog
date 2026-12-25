# UART IP Core - Verilog RTL Design and SystemVerilog Verification

A modular 8-bit UART design implemented in Verilog HDL, with simulation-based verification using Verilog and SystemVerilog testbenches and generic logic synthesis using Yosys.

**Repository:** [Deep7-7/UART-IP-Core-Verilog](https://github.com/Deep7-7/UART-IP-Core-Verilog)

## Project overview

The design integrates four RTL modules:

- `baud_generator.v` - generates baud-rate timing ticks from the system clock.
- `uart_tx.v` - converts parallel 8-bit data into an LSB-first UART serial frame.
- `uart_rx.v` - synchronizes and samples the incoming serial stream, reconstructs the byte, and checks parity and stop-bit status.
- `uart_core.v` - top-level module that integrates the baud generator, transmitter, and receiver.

The project is intended as an undergraduate RTL design and verification portfolio project. It demonstrates module-level RTL development, integration, simulation, debugging, and generic synthesis.

## Features

- 8-bit UART data path; data is transmitted least-significant bit first.
- Parameterized clock frequency and baud rate.
- Three parity configurations:
  - **8N1** - 8 data bits, no parity, 1 stop bit (`PARITY_MODE=0`).
  - **8E1** - 8 data bits, even parity, 1 stop bit (`PARITY_MODE=1`).
  - **8O1** - 8 data bits, odd parity, 1 stop bit (`PARITY_MODE=2`).
- Two-flop synchronizer on the asynchronous RX input.
- Start-bit midpoint validation.
- TX status outputs including `tx_busy` and `tx_done`.
- RX status outputs including `rx_valid`, `rx_busy`, `parity_error`, and `framing_error`.
- Simulation testbenches for unit-level, integration, corner-case, parity, and error-recovery checks.

## Default configuration

| Parameter | Default value |
|---|---:|
| `CLOCK_FREQ` | 50,000,000 Hz |
| `BAUD_RATE` | 9,600 baud |
| `PARITY_MODE` | 0 (8N1) |

The baud generator uses integer clock division. When the input clock frequency is not an exact multiple of the requested baud rate, the generated baud rate can differ slightly from the requested value.

## Verification summary

The repository contains 17 testbench files for the RTL modules and integrated UART core.

| Verification activity | Recorded result |
|---|---:|
| Exhaustive 8N1 data test | 256 / 256 passed |
| Exhaustive test across 8N1, 8E1, and 8O1 | 768 / 768 passed |
| Directed and randomized SystemVerilog test | 25 / 25 transactions passed |
| TX-to-RX loopback test | 5 / 5 bytes passed |
| Deliberate RTL bug-injection tests | All 3 injected faults detected |
| Yosys structural check | 0 problems reported |

The SystemVerilog testbench uses immediate assertions and manually maintained counters for selected data-pattern categories. It does not use UVM, concurrent SVA, or covergroups.

### Error and corner-case tests

The testbenches exercise transmitter busy handling, reset interruption and recovery, receiver false-start handling, invalid stop-bit detection, parity mismatch detection, and recovery after error conditions.

### Bug-injection tests

Three separate faulty RTL copies were used to check whether the testbenches detect selected design faults:

1. Incorrect transmitter data shifting.
2. Incorrect even-parity comparison.
3. Incorrect stop-bit validation.

All three injected faults were detected. The faulty copies are kept under `sim/bug_tests/`; the normal design sources remain under `rtl/`.

## Run a loopback simulation

Run these commands from the project root in the OSS CAD Suite terminal. The example uses Icarus Verilog (`iverilog` and `vvp`).

Compile:

```cmd
iverilog -g2012 -o sim\uart_loopback_tb.vvp rtl\baud_generator.v rtl\uart_tx.v rtl\uart_rx.v rtl\uart_core.v tb\uart_loopback_tb.v
```

Run:

```cmd
vvp sim\uart_loopback_tb.vvp
```

Expected final messages include:

```text
ALL LOOPBACK TESTS PASSED
Total bytes transferred: 5
```

Simulation `.vvp` outputs and `.vcd` waveform files are local build artifacts and are excluded from version control by `.gitignore`. Open locally generated VCD files with GTKWave to inspect signal timing.

## Synthesis

The top-level module is `uart_core`. The design was synthesized using Yosys with the following command from the project root:

```cmd
yosys -l reports\uart_synthesis.log -p "read_verilog -D SYNTHESIS rtl/baud_generator.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_core.v; hierarchy -check -top uart_core; synth -top uart_core; check; stat"
```

Recorded synthesis summary:

| Item | Result |
|---|---:|
| Yosys version | 0.72+34 |
| Top module | `uart_core` |
| Generic synthesis cells | 443 |
| Structural problems reported by `check` | 0 |

The 443-cell figure is a generic synthesis statistic. It is not an ASIC standard-cell area result, FPGA resource utilization report, timing sign-off, or physical implementation result. The synthesis log is stored in `reports/uart_synthesis.log`.

## Repository structure

```text
UART-IP-Core-Verilog/
├── rtl/
│   ├── baud_generator.v
│   ├── uart_tx.v
│   ├── uart_rx.v
│   └── uart_core.v
├── tb/
│   └── 17 Verilog and SystemVerilog testbench files
├── sim/
│   ├── bug_tests/
│   └── uart_core_synth.json
├── reports/
│   └── uart_synthesis.log
├── docs/
│   └── UART_Project_Report.md
├── .gitignore
└── README.md
```

## Tools used

- Verilog HDL
- SystemVerilog
- Icarus Verilog
- Yosys
- GTKWave
- OSS CAD Suite
- Git and GitHub

## Current scope and limitations

- The data width is fixed at 8 bits.
- There is no FIFO buffering; a transmit request received while TX is busy is not queued.
- APB, AXI, and DMA interfaces are not implemented.
- No FPGA-board demonstration has been performed.
- No ASIC physical design, place-and-route, or silicon implementation has been performed.
- Baud-rate generation uses integer division, so a small baud-rate deviation is possible for some clock/baud combinations.
- Verification is simulation-based; UVM, concurrent SVA, and covergroups are not part of this project.

## Detailed report

See [`docs/UART_Project_Report.md`](docs/UART_Project_Report.md) for the project objectives, architecture, verification methodology, results, synthesis summary, and limitations.
