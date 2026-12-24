\# UART IP Core — Final Project Report



\## 1. Introduction



UART (Universal Asynchronous Receiver/Transmitter) is a serial communication protocol used to exchange data between digital devices.



This project implements a parameterized UART IP Core using Verilog HDL. It includes a baud-rate generator, transmitter, receiver and an integrated top-level UART module.



The project focuses on RTL design, modular hardware development, functional simulation, SystemVerilog verification, error detection and logic synthesis.



The design supports 8-bit data communication in three configurations: 8N1, 8E1 and 8O1.



\## 2. Project Objectives



The main objectives are:



1\. Design a UART transmitter using Verilog HDL.

2\. Design a UART receiver using Verilog HDL.

3\. Generate baud-rate timing from an input clock.

4\. Integrate the transmitter and receiver into a UART IP Core.

5\. Support no-parity, even-parity and odd-parity configurations.

6\. Detect parity and framing errors.

7\. Verify the design using simulation and testbenches.

8\. Perform exhaustive data testing and randomized verification.

9\. Evaluate whether the RTL can be synthesized using Yosys.



\## 3. Design Specifications



| Parameter | Specification |

|---|---|

| Communication protocol | UART |

| Data width | 8 bits |

| Transmission order | Least Significant Bit First |

| Default clock frequency | 50 MHz |

| Default baud rate | 9600 |

| Supported parity modes | None, Even, Odd |

| No-parity format | 8N1 |

| Even-parity format | 8E1 |

| Odd-parity format | 8O1 |

| RTL language | Verilog HDL |

| Verification language | Verilog and SystemVerilog |



\### Parity Configuration



| PARITY\_MODE | Configuration | Description |

|---:|---|---|

| 0 | 8N1 | 8 data bits, no parity, 1 stop bit |

| 1 | 8E1 | 8 data bits, even parity, 1 stop bit |

| 2 | 8O1 | 8 data bits, odd parity, 1 stop bit |



\## 4. System Architecture



The UART IP Core consists of four major RTL modules:



1\. Baud Generator

2\. UART Transmitter

3\. UART Receiver

4\. UART Core



\### 4.1 Baud Generator



File: `rtl/baud\_generator.v`



The baud generator produces periodic timing pulses using the input clock.



These pulses provide the timing reference for UART transmission.



The clock frequency and baud rate are configurable through module parameters.



\### 4.2 UART Transmitter



File: `rtl/uart\_tx.v`



The transmitter converts parallel 8-bit data into serial UART data.



The transmission includes:



\- Start bit

\- Eight data bits

\- Optional parity bit

\- Stop bit



The data bits are transmitted least-significant bit first.



The transmitter also provides status signals such as:



\- `tx\_serial`: Serial output.

\- `tx\_busy`: Indicates an active transmission.

\- `tx\_done`: Indicates completion of a transmission.



A new transmission request received while the transmitter is busy is not queued.



\### 4.3 UART Receiver



File: `rtl/uart\_rx.v`



The receiver converts incoming serial data into parallel 8-bit data.



Its operation includes:



1\. Synchronizing the incoming serial signal.

2\. Detecting the start bit.

3\. Validating the start bit near its midpoint.

4\. Sampling the eight data bits.

5\. Checking the parity bit when parity is enabled.

6\. Checking the stop bit.

7\. Providing the received data and error status.



Important receiver outputs include:



\- `rx\_data`: Received parallel data.

\- `rx\_valid`: Indicates received data is available.

\- `parity\_error`: Indicates a parity mismatch.

\- `framing\_error`: Indicates an invalid stop bit.

\- `rx\_busy`: Indicates receiver activity.



Parity and framing status are reported separately. The current receiver implementation can present received data with `rx\_valid` asserted and `parity\_error` asserted when the stop bit is valid but parity is incorrect.



\### 4.4 UART Core



File: `rtl/uart\_core.v`



The UART core integrates the baud generator, transmitter and receiver.



It provides a top-level interface for UART transmission and reception.



The internal modules communicate through their signals, allowing the complete UART system to operate as one integrated design.



\## 5. Project Folder Organization



The project is organized into separate folders for RTL, testbenches, simulation files, reports, documentation and backups.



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



\## 6. Simulation and Verification Methodology



The project uses Icarus Verilog for compilation and simulation.



A total of 17 testbench files cover individual RTL modules, integration, parity operation, error conditions, corner cases and exhaustive testing.



The verification process includes:



\- Basic functional testing.

\- Directed test cases.

\- Randomized data testing.

\- Exhaustive data testing.

\- TX-to-RX loopback testing.

\- Error detection and recovery testing.

\- Deliberate RTL bug-injection testing.

\- Waveform inspection.



SystemVerilog immediate assertions are used in the directed and randomized verification testbench to check important results.



\## 7. Verification Results



\### 7.1 Basic Module Testing



| Test | Result |

|---|---|

| Baud generator timing | PASS |

| UART TX basic test | PASS |

| UART TX regression | PASS |

| UART RX basic test | PASS |

| UART TX corner-case test | PASS |

| UART RX corner-case test | PASS |



The basic receiver test successfully received:



`0x00`, `0xFF`, `0x55`, `0x3C`



The transmitter corner-case test verified busy-request handling, transmission completion, reset interruption and recovery.



\### 7.2 Integration Testing



The TX-to-RX loopback test connects the transmitter serial output to the receiver serial input.



| Transmitted Data | Received Data | Result |

|---|---|---|

| 0x00 | 0x00 | PASS |

| 0xFF | 0xFF | PASS |

| 0x55 | 0x55 | PASS |

| 0x3C | 0x3C | PASS |

| 0xA5 | 0xA5 | PASS |



All five loopback transactions passed.



\### 7.3 Parity Testing



The design was tested in all three supported configurations:



\- 8N1

\- 8E1

\- 8O1



Both even and odd parity operation were tested, including incorrect parity detection.



The parity loopback and integrated UART parity tests passed.



\### 7.4 Exhaustive Data Testing



All possible 8-bit data values were tested.



| Configuration | Successful Transactions |

|---|---:|

| 8N1 | 256/256 |

| 8E1 | 256/256 |

| 8O1 | 256/256 |

| \*\*Total\*\* | \*\*768/768\*\* |



The exhaustive tests passed in all three configurations.



\### 7.5 SystemVerilog Directed and Randomized Testing



The SystemVerilog verification testbench performed:



\- 5 directed transactions.

\- 20 randomized transactions.



Total successful transactions: \*\*25/25\*\*.



Immediate assertions checked received data and error signals. Manually maintained counters tracked tested data patterns.



\### 7.6 Error Detection and Recovery



The receiver was tested for:



\- Incorrect parity.

\- Invalid stop bit.

\- Invalid frame.

\- Recovery after an error.



The error-detection and recovery tests passed.



\## 8. Deliberate RTL Bug-Injection Testing



Three faulty copies of RTL modules were created to check whether the testbenches could detect design mistakes.



| Injected Fault | Verification Result |

|---|---|

| Incorrect transmitter data shifting | Detected |

| Incorrect even-parity checking | Detected |

| Incorrect stop-bit validation | Detected |



All three injected faults were detected by their corresponding testbenches.



The faulty RTL copies were kept separate from the original design files.



\## 9. Waveform Analysis



Simulation waveforms were generated in VCD format.



The waveform files are stored in:



`sim/waves/`



They can be opened using GTKWave.



Waveform inspection helps analyze:



\- Clock and reset signals.

\- Baud-rate tick pulses.

\- Transmitter serial output.

\- Receiver serial input.

\- Data transmission and reception.

\- Error and status signals.



\## 10. RTL Synthesis Using Yosys



The complete UART core was synthesized using Yosys.



The synthesis command used was:



```cmd

yosys -l reports\\uart\_synthesis.log -p "read\_verilog -D SYNTHESIS rtl/baud\_generator.v rtl/uart\_tx.v rtl/uart\_rx.v rtl/uart\_core.v; hierarchy -check -top uart\_core; synth -top uart\_core; check; stat"

```



\### Synthesis Results



| Parameter | Result |

|---|---:|

| Top module | uart\_core |

| Synthesis tool | Yosys 0.72+34 |

| Baud generator cells | 56 |

| UART TX cells | 74 |

| UART RX cells | 313 |

| Total generic cells | 443 |

| Structural problems reported | 0 |



The synthesis check reported zero structural problems.



The complete synthesis log is saved at:



`reports/uart\_synthesis.log`



The cell count represents generic synthesis cells. It does not represent final ASIC area, FPGA resource utilization or physical implementation results.



\## 11. Design Limitations



The project is designed as an undergraduate-level RTL design and verification project.



Its current limitations are:



1\. Data width is fixed at 8 bits.

2\. FIFO buffering is not implemented.

3\. Transmission requests received while TX is busy are not queued.

4\. APB, AXI and DMA interfaces are not included.

5\. No FPGA development board demonstration has been performed.

6\. No ASIC physical design or place-and-route implementation has been performed.

7\. Baud timing uses integer clock division, so the actual generated baud rate may differ slightly from the requested value.

8\. UVM, concurrent SystemVerilog Assertions and covergroups are not implemented.



These features are outside the defined scope of this project.



\## 12. Conclusion



The project successfully implements a modular UART IP Core using Verilog HDL.



It demonstrates the design of a baud generator, serial transmitter, serial receiver and integrated UART core.



The design was verified through functional simulation, parity testing, corner-case testing, exhaustive data testing, randomized SystemVerilog testing, error detection and deliberate bug-injection testing.



The project was also synthesized using Yosys, which reported 443 generic cells and zero structural problems.



This project provides practical experience in RTL design, digital communication interfaces, simulation-based verification, debugging and logic synthesis. It establishes a foundation for further learning in RTL design and hardware design verification.



\## 13. Tools and Technologies Used



| Tool / Technology | Purpose |

|---|---|

| Verilog HDL | RTL hardware design |

| SystemVerilog | Verification |

| Icarus Verilog | Compilation and simulation |

| Yosys | RTL synthesis and structural checks |

| GTKWave | Waveform inspection |

| OSS CAD Suite | Development tool environment |

| Visual Studio Code / Notepad | Source-code editing |



\---



\*\*Project:\*\* UART IP Core — Verilog RTL Design and SystemVerilog Verification  

\*\*Project Level:\*\* Undergraduate ECE / Entry-Level Hardware and VLSI Portfolio Project

