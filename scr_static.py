import fileinput
import os as module_os
import pathlib
import re as module_regularexpression
import shutil
import subprocess
import sys as module_sys
import time
import urllib.request
from pathlib import Path
from zipfile import ZipFile

import matplotlib.pyplot as plt
import numpy as np
import requests as module_requests
from bs4 import BeautifulSoup

class Static_Analyser:

    def __init__(self):
        self.set_compiler_variables()
        self.analyser()

    def set_compiler_variables(self):
        self.riscv_gcc_bin_path = "~/Desktop/enzo/riscv-gnu-toolchain-RV32IM/riscv/bin/riscv32-unknown-elf-gcc"

        # https://en.wikichip.org/wiki/risc-v/registers
        riscv_abi_arch = [
            [['zero'], 0], 
            [['ra'], 0], 
            [['sp'], 0], 
            [['gp'], 0],
            [['tp'], 0], 
            [['t0'], 0], [['t1'], 0], [['t2'], 0],
            [['s0', 'fp'], 0],
            [['s1'], 0],
            [['a0'], 0], [['a1'], 0], 
            [['a2'], 0], [['a3'], 0], [['a4'], 0], [['a5'], 0], [['a6'], 0], [['a7'], 0],
            [['s2'], 0], [['s3'], 0], [['s4'], 0], [['s5'], 0], [['s6'], 0], [['s7'], 0], [['s8'], 0], [['s9'], 0], [['s10'], 0], [['s11'], 0],
            [['t3'], 0], [['t4'], 0], [['t5'], 0], [['t6'], 0]
            #[['ft0'], 0], [['ft1'], 0], [['ft2'], 0], [['ft3'], 0], [['ft4'], 0], [['ft5'], 0], [['ft6'], 0], [['ft7'], 0],
            #[['fs0'], 0], [['fs1'], 0],
            #[['fa0'], 0], [['fa1'], 0],
            #[['fa2'], 0], [['fa3'], 0], [['fa4'], 0], [['fa5'], 0], [['fa6'], 0], [['fa7'], 0],
            #[['fs2'], 0], [['fs3'], 0], [['fs4'], 0], [['fs5'], 0], [['fs6'], 0], [['fs7'], 0], [['fs8'], 0], [['fs9'], 0], [['fs10'], 0], [['fs11'], 0], 
            #[['ft8'], 0], [['ft9'], 0], [['ft10'], 0], [['ft11'], 0]
        ]

        riscv_arch = [
            ['x0', 0], ['x1', 0], ['x2', 0], ['x3', 0],
            ['x4', 0], ['x5', 0], ['x6', 0], ['x7', 0],
            ['x8', 0], ['x9', 0], ['x10', 0], ['x11', 0],
            ['x12', 0], ['x13', 0], ['x14', 0], ['x15', 0],
            ['x16', 0], ['x17', 0], ['x18', 0], ['x19', 0],
            ['x20', 0], ['x21', 0], ['x22', 0], ['x23', 0],
            ['x24', 0], ['x25', 0], ['x26', 0], ['x27', 0],
            ['x28', 0], ['x29', 0], ['x30', 0], ['x31', 0]
        ]

        self.architectures_dict = [riscv_abi_arch]


    def analyser(self):
        self.num_files_analyzed = 0

        list_zipped_repos = [f for f in module_os.listdir('./data/static_analysis/') if module_regularexpression.match(r'[A-Za-z0-9\-]+\.zip', f)]
        list_repo_names = []
        for zipped_repo in list_zipped_repos:

            # Get the repository name
            repo_name = zipped_repo[:-4]
            list_repo_names.append(repo_name)

            # Creates project's assembly directory
            pathlib.Path('./out/static_analysis/assembly/' + repo_name).mkdir(parents=True, exist_ok=True)
            path_to_assembly = './out/static_analysis/assembly/' + repo_name + '/'

            # Extracts the project zip file if not already extracted
            print(module_os.path.exists('./out/static_analysis/repos/' + repo_name), " ", repo_name, " ", zipped_repo)
            if (module_os.path.exists('./out/static_analysis/repos/' + repo_name) == False):
                with ZipFile('./data/static_analysis/' + zipped_repo, 'r') as zip_ref:
                    zip_ref.extractall('./out/static_analysis/repos/')

        opt_levels = ["O0", "O1", "O2", "O3"]
        for opt_level in opt_levels:

            self.num_files_analyzed = 0
            for entry in self.architectures_dict[0]:
                entry[1] = 0

            for repo_name in list_repo_names:
                path_to_assembly = './out/static_analysis/assembly/' + repo_name + '/'
                print(repo_name, " ", path_to_assembly)
    
                # Finds all the C files on project directory
                # Creates tuple (path to C file, C file_name)
                list_source_code_files = []
                for path in Path('./out/static_analysis/repos/' + repo_name).rglob('*.c'):
                    list_source_code_files.append((str(path), path.name))
    
                for file_tuple_info in list_source_code_files:
                    path_to_source_code = './' + file_tuple_info[0]
                    self.num_files_analyzed = self.num_files_analyzed + 1
    
                    # PLACEHOLDER change to also get .h files
                    file_name = ""
                    file_extension = ""
                    if (file_tuple_info[1].find('.c') != -1):
                        file_name = file_tuple_info[1].split('.c')[0]
                        file_extension = ".c"
                    else:
                        continue
    
                    # Calls compiler to generate the asm file
                    compiler_command = self.riscv_gcc_bin_path + ' -march=rv32im -mabi=ilp32 -g -' + opt_level + ' -o ' + path_to_assembly + file_name + '.s -fno-verbose-asm -S -fdiagnostics-color=always ' + path_to_source_code
    
                    retcode = subprocess.run(compiler_command, stdout=subprocess.PIPE, shell=True)
                    if (retcode.returncode != 0):
                        continue
    
                    # Removes fluff weird things from the generated asm file
                    for line in fileinput.input(path_to_assembly + file_name + '.s', inplace = True):
                        if not module_regularexpression.search('^((\t)?\\.)', line):
                            print(line, end="")
    
                    # Counts the register utilized in each machine/assembly instruction
                    # Instructions without destination register (store, branch, jump with no dr)
                    NO_DEST_INSTRUCTIONS = {
                        'sw', 'sh', 'sb',           # stores
                        'beq', 'bne', 'blt', 'bge', # branches
                        'bltu', 'bgeu',
                        'bgt', 'ble', 'bgtu', 'bleu',
                        'j', 'jr',                   # jumps with no destination register
                    }
                    
                    for arch in self.architectures_dict:
                        for register_info in arch:
                            register_names = register_info[0]
    
                            for alias in register_names:
                                asm_file = open(path_to_assembly + file_name + '.s', 'r')
                                for line in asm_file:
                                    word_list = module_regularexpression.findall(r'\w+', line)
                                    if word_list and word_list[0] not in NO_DEST_INSTRUCTIONS:
                                        if len(word_list) > 1 and word_list[1] == alias:
                                            register_info[1] += 1
    
                                asm_file.close()
    
                # Erase project's asm directory
                time.sleep(3)
                #shutil.rmtree(path_to_assembly)
                #shutil.rmtree('./source-code/' + repo_name)
                #Path.unlink('./source-code/' + repo.get('repo_name') + '.zip')
    
    
            with open("sa_" + opt_level + "_info.txt", "w") as f:
                for arch in self.architectures_dict:
                    for register_info in arch:
                        f.write(f"{register_info}\n")
                f.write("\n")
                f.write("10 repositories analyzed\n")
                f.write(f"{self.num_files_analyzed} files analyzed\n")
                f.write("\n")
    
    
            # Sample data: list of registers and their values
            registers = self.architectures_dict[0]
    
            # Separate the registers and values for plotting
            labels = [reg[0][0] for reg in registers]
            values = [reg[1] for reg in registers]
    
    
            # Define the positions of the bars on the x-axis with more spacing
            x_positions = np.arange(len(labels))# * 2  # Multiply by 1.5 to increase spacing
    
            # Create the bar plot
            fig = plt.figure(figsize=(16, 9))
            pog = plt.bar(labels, values, color='blue')
    
            # Add labels and title
            plt.xlabel('Registers')
            plt.ylabel('Values')
            plt.title('Register Values Bar Graph')
    
            # Set custom x-axis tick positions and labels
            plt.xticks(x_positions, labels, fontsize=8)
    
            # Adjust layout to make sure everything fits
            plt.tight_layout()
    
            # Save the plot as .png and .pdf
            plt.savefig("sa_" + opt_level + '_register_values_graph.png', dpi=300, bbox_inches='tight')
            plt.savefig("sa_" + opt_level + '_register_values_graph.pdf', bbox_inches='tight')
    
            # Display the plot
            #plt.show()

























def main():
    analyser = Static_Analyser()

if __name__ == "__main__":
    main()
