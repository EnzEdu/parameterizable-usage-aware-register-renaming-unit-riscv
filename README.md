# Parameterizable Register Renaming Unit for Out-of-Order RISC-V Cores with Usage-aware Optimization

**Submission ID**: 10833

**Authors**:
- Enzo Eduardo Cassiano Ibiapina (Federal University of Piauí)
- Ivan Saraiva Silva (Federal University of Piauí)

---

## Requirements

- Python >= 3.12.3
- RISC-V GCC toolchain (RV32IM only) [1]
- gem5 simulator [2]
- Quartus Prime >= 23.1 [3]
- ModelSim >= 20.1 [4]

[1]: https://github.com/riscv-collab/riscv-gnu-toolchain
[2]: https://github.com/gem5/gem5
[3]: https://www.altera.com/downloads/fpga-development-tools/quartus-prime-lite-edition-design-software-version-23-1-windows
[4]: https://www.altera.com/downloads/simulation-tools/modelsim-fpgas-standard-edition-software-version-20-1
---

## Installation

Create a virtual environment with `venv` and install the dependencies:

```
python3 -m venv .venv
source .venv/bin/activate
pip install -r dependencies.txt
```

---

## Repository Structure

| Resource | Related Figure(s) | Description |
|----------|-------------------|-------------|
| `data/` | Fig. 4 | Inputs for the empirical analysis with gem5: repositories (static analysis) and programs (dynamic analysis). |
| `cfg/` | Fig. 4 | gem5 system configuration used in the empirical analysis. |
| `out/` | Fig. 4 | Outputs of the empirical analysis: assembly files (static analysis) and register traces (dynamic analysis). |
| `vhdl/` | Fig. 5, 6, 7 | VHDL source code of the proposed component. |
| `syn/` | Fig. 8 | Synthesis results of the proposed component for each issue width. |
| `opt_scraper.py` | Fig. 4 | Fetches a given number of top GitHub C repositories to populate `data/static_analysis/`, if needed. |
| `scr_static.py` | Fig. 4 | Runs the static analysis on the (zipped) repositories in `data/static_analysis/` and generates a bar plot for each optimization flag. |
| `scr_dynamic.py` | Fig. 4 | Runs the dynamic analysis on the programs in `data/dynamic_analysis/` and generates a bar plot for each optimization flag. |

---

## Usage

### 1. Static Analysis

Before running the static analysis:

- Place the GitHub repositories (in zip format) in `data/static_analysis/`.
- Set the variable `self.riscv_gcc_bin_path` in `scr_static.py` (line 25) to the path of your RISC-V GCC binary.

Then run:

```
python3 scr_static.py
```

The script extracts the repositories and compiles their files with GCC, writing the resulting assembly files to `out/static_analysis/`. It then uses these assembly files to generate a bar plot for each optimization flag.

### 2. Dynamic Analysis

Before running the dynamic analysis:

- Place the C programs in `data/dynamic_analysis/`.
- Set the variable `path_to_riscv_gcc` in `scr_dynamic.py` (line 104) to the path of your RISC-V GCC binary.
- Set the variable `path_to_gem5` in `scr_dynamic.py` (line 147) to the path of your gem5 executable, i.e., the `(...)/build/RISCV/gem5.opt` file.

Then run:

```
python3 scr_dynamic.py
```

The script compiles the programs with GCC and updates `cfg/gem5_custom_config.py` to run each binary in gem5. The register traces are written to `out/dynamic_analysis/gem5/`, and the script uses them to generate a bar plot for each optimization flag.

### 3. Simulation

The waveform in Fig. 7 was produced with the testbench `vhdl/TB_RegisterRenamingUnit.vhd`. To reproduce it:

1. Import all the VHDL files into ModelSim.
2. Click **Compile Order** at the top to compile the files.
3. Select **Start Simulation > TB_RegisterRenamingUnit** to run the simulation.

### 4. Synthesis

The synthesis results for each issue width are in `syn/`. Quartus Prime reports logic utilization in ALMs on line 8 of `Macro.fit.summary` in each folder. To produce Fig. 8, each result was converted to logic elements (LEs) by multiplying it by 2.65, the ratio between the device's 301k LEs and its 113,560 ALMs.

To regenerate the synthesis results:

1. In `vhdl/RiscV_Package.vhd`, set `NUM_INSTRUCTIONS_OOP_` (line 10) to the desired number of issue slots, and/or `NUM_ENTRIES_RRF_` (line 18) to the desired number of RRF entries.
2. In Quartus Prime, create a project named `RegisterRenamingUnit`.
3. Import all the VHDL files except the testbench.
4. Select the Cyclone V `5CGTFD9E5F35C7` as the target device.
5. Click **Start Compilation** at the top to run compilation and synthesis.
