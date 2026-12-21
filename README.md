## Parameterizable Register Renaming Unit for Out-of-Order RISC-V Cores with Usage-aware Optimization - 10833

### Requirements
- Python >= 3.12.3
- RISC-V GCC toolchain (RV32IM only)
- gem5 simulator

### Component
The source code for the register-oriented parameterizable register renaming unit described in the paper, is inside ```vhdl```. 

### Analyses
The analyses are done by ```scr_static.py``` and ```scr_dynamic.py```. The paths to gcc and gem5 in each script needs to be updated by the user according to their system. The programs used for the results shown on paper are included in the repository, but ```opt_scraper.py``` can be used to fetch more Github repositories (specifically for the dynamic analysis). The scripts assume a venv environment with the dependencies list on ```dependencies.txt```, as well as the directory tree in the repo.