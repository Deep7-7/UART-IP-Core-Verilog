\# UART IP Core — Verilog RTL Design and SystemVerilog Verification



\## Project Overview



This project implements a parameterized UART (Universal Asynchronous Receiver/Transmitter) IP Core using Verilog HDL.



The design includes a baud-rate generator, UART transmitter, UART receiver, and an integrated top-level UART core. It supports standard 8-bit UART communication with configurable parity modes.



The project also includes Verilog testbenches, SystemVerilog directed and randomized verification, exhaustive data testing, error-detection testing, waveform generation, deliberate RTL bug-injection tests, and generic logic synthesis using Yosys.



\*\*Project type:\*\* Undergraduate ECE Hardware / VLSI project  

\*\*Design language:\*\* Verilog HDL  

\*\*Verification language:\*\* Verilog and SystemVerilog  

\*\*Simulation:\*\* Icarus Verilog  

\*\*Synthesis:\*\* Yosys  

\*\*Development environment:\*\* Windows with OSS CAD Suite



\## Main Features



\- 8-bit UART data transmission and reception.

\- Configurable clock frequency and baud rate.

\- LSB-first serial data transmission.

\- UART transmitter with IDLE, START, DATA, PARITY and STOP-related states.

\- UART receiver with serial-input synchronization and data sampling.

\- Two-flop synchronization of the asynchronous RX input.

\- Midpoint validation of the start bit.

\- Even parity and odd parity support.

\- Detection of parity errors.

\- Detection of invalid stop bits and framing errors.

\- TX busy and transmission-done status signals.

\- RX valid and receiver status signals.

\- Reset handling and recovery.

\- Integrated TX-to-RX loopback testing.



\## UART Configuration



The design supports three parity configurations:



| Configuration | PARITY\_MODE | Description |

|---|---:|---|

| 8N1 | 0 | 8 data bits, no parity, 1 stop bit |

| 8E1 | 1 | 8 data bits, even parity, 1 stop bit |

| 8O1 | 2 | 8 data bits, odd parity, 1 stop bit |



Default parameters:



\- CLOCK\_FREQ = 50,000,000 Hz

\- BAUD\_RATE = 9,600

\- PARITY\_MODE = 0



The clock frequency, baud rate and parity mode are configurable through module parameters.



\## Design Architecture



The project consists of four main RTL modules.



\### 1. Baud Generator — `baud\_generator.v`



Generates periodic baud-rate tick pulses from the input clock.



These pulses control the timing of UART transmission.



\### 2. UART Transmitter — `uart\_tx.v`



Converts parallel 8-bit data into serial UART format.



It transmits the start bit, eight data bits, optional parity bit and stop bit. Data is transmitted least-significant bit first.



It also provides transmitter status signals, including busy and transmission-done indications.



\### 3. UART Receiver — `uart\_rx.v`



Receives serial UART data and reconstructs the original 8-bit parallel data.



The receiver synchronizes its serial input, detects the start bit, samples the incoming data, checks parity when enabled, and checks the stop bit.



It provides received data, valid status, parity-error status and framing-error status.



\### 4. UART Core — `uart\_core.v`



Integrates the baud generator, transmitter and receiver into one top-level module.



It provides the main UART interface and connects the internal modules.



\## Project Folder Structure



```text

UART\_IP\_CORE/

│

├── rtl/

│   ├── baud\_generator.v

│   ├── uart\_tx.v

│   ├── uart\_rx.v

│   └── uart\_core.v

│

├── tb/

│   ├── baud\_generator\_tb.v

│   ├── uart\_core\_all\_modes\_exhaustive\_tb.sv

│   ├── uart\_core\_error\_tb.v

│   ├── uart\_core\_exhaustive\_tb.v

│   ├── uart\_core\_parity\_tb.v

│   ├── uart\_core\_sv\_tb.sv

│   ├── uart\_core\_tb.v

│   ├── uart\_loopback\_tb.v

│   ├── uart\_parity\_loopback\_tb.v

│   ├── uart\_rx\_cornercase\_tb.v

│   ├── uart\_rx\_parity\_tb.v

│   ├── uart\_rx\_tb.v

│   ├── uart\_tx\_cornercase\_tb.v

│   ├── uart\_tx\_integration\_tb.v

│   ├── uart\_tx\_parity\_tb.v

│   ├── uart\_tx\_regression\_tb.v

│   └── uart\_tx\_tb.v

│

├── sim/

│   ├── waves/

│   └── bug\_tests/

│

├── reports/

│   └── uart\_synthesis.log

│

├── docs/

│

├── backup/

│

└── README.md

```



\## Simulation and Verification



The project contains 17 testbench files covering individual modules, integration, parity, corner cases, error handling, and exhaustive verification.



\### Important Verification Results



| Verification | Result |

|---|---|

| Baud generator timing | PASS |

| UART TX basic transmission | PASS |

| UART TX regression | PASS |

| UART TX busy and reset corner cases | PASS |

| UART RX basic reception | PASS |

| UART RX corner cases | PASS |

| TX-RX loopback | PASS |

| Even and odd parity testing | PASS |

| UART core integration | PASS |

| Error detection and recovery | PASS |

| Exhaustive 8N1 data testing | 256/256 PASS |

| Exhaustive testing across all parity modes | 768/768 PASS |

| SystemVerilog directed and randomized testing | 25/25 PASS |

| Deliberate RTL bug-injection tests | All three injected faults detected |



\### Loopback Test



The loopback test connects the transmitter's serial output to the receiver's serial input.



The following data patterns were transmitted and received correctly:



\- 0x00

\- 0xFF

\- 0x55

\- 0x3C

\- 0xA5



All five loopback transactions passed.



\### SystemVerilog Verification



A SystemVerilog testbench performs directed and randomized testing.



It includes immediate assertions to check received data and error signals, along with manually maintained coverage counters for different data patterns.



The test completed 5 directed and 20 randomized transactions successfully.



\### Deliberate Bug-Injection Testing



Three separate faulty RTL copies were created to evaluate whether the verification environment could detect design errors.



The injected faults involved:



1\. Incorrect transmitter data shifting.

2\. Incorrect even-parity checking.

3\. Incorrect stop-bit validation.



All three injected faults were detected by their corresponding testbenches. The original RTL files were kept separate from the faulty copies.



\## Waveform Inspection



Simulation waveforms are generated in VCD format and stored in:



```text

sim/waves/

```



These waveforms can be inspected using GTKWave to examine clock signals, reset behavior, serial data, baud ticks, transmitter states and receiver outputs.



\## Synthesis



The design was synthesized using Yosys.



Command used:



```cmd

yosys -l reports\\uart\_synthesis.log -p "read\_verilog -D SYNTHESIS rtl/baud\_generator.v rtl/uart\_tx.v rtl/uart\_rx.v rtl/uart\_core.v; hierarchy -check -top uart\_core; synth -top uart\_core; check; stat"

```



\### Synthesis Results



| Parameter | Result |

|---|---:|

| Top module | uart\_core |

| Synthesis tool | Yosys 0.72+34 |

| Generic cell count | 443 |

| Structural problems reported | 0 |



The synthesis log is available at:



```text

reports/uart\_synthesis.log

```



The reported cell count represents generic synthesis cells. It is not an ASIC standard-cell area result or a physical implementation result.



\## Tools Required



\- Windows operating system.

\- OSS CAD Suite.

\- Icarus Verilog (`iverilog` and `vvp`).

\- Yosys.

\- GTKWave for waveform inspection.

\- Visual Studio Code or another source-code editor.



\## Example: Run the UART Loopback Test



Open the OSS CAD Suite terminal in the project directory.



Compile:



```cmd

iverilog -g2012 -o sim\\uart\_loopback\_tb.vvp rtl\\baud\_generator.v rtl\\uart\_tx.v rtl\\uart\_rx.v rtl\\uart\_core.v tb\\uart\_loopback\_tb.v

```



Run:



```cmd

vvp sim\\uart\_loopback\_tb.vvp

```



The expected result is:



```text

ALL LOOPBACK TESTS PASSED

Total bytes transferred: 5

```



\## Current Design Limitations



This project focuses on a practical undergraduate RTL design and verification scope.



\- The data width is fixed at 8 bits.

\- No FIFO buffering is implemented.

\- Requests received while the transmitter is busy are not queued.

\- APB, AXI and DMA interfaces are not implemented.

\- No FPGA board demonstration or ASIC physical implementation is included.

\- Baud-rate timing uses integer clock division, so the generated baud rate may differ slightly from the requested rate when the clock frequency is not an exact multiple of the baud rate.

\- Verification uses simulation-based testbenches and immediate SystemVerilog assertions; it does not implement UVM, concurrent SVA-based verification or covergroups.



These features are outside the current project scope.



\## Conclusion



The UART IP Core demonstrates the design and integration of a basic serial communication interface using Verilog HDL.



The project covers RTL development, modular design, simulation, directed and randomized verification, exhaustive data testing, error detection, deliberate bug-injection testing, waveform inspection and generic logic synthesis.



It provides a practical foundation for understanding entry-level RTL design and digital verification concepts used in Hardware and VLSI engineering.

