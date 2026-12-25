import os as module_os
import re as module_regularexpression
import subprocess as module_subprocess

import matplotlib.pyplot as module_plotter
import numpy as module_numpy

trace_file_name = "trace.txt"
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



def main():

    opt_levels = ["O0", "O1", "O2", "O3"]
    for opt_level in opt_levels:
        # Compiles on gen5 every C file on the data/dynamic_analysis path
        list_files = module_os.listdir("./data/dynamic_analysis/")
        for file_name_with_ext in list_files:
            if (file_name_with_ext[-2:] == ".c"):
                file_name = file_name_with_ext[:-2]
                print(file_name, ":", sep="")
                generate_binary(file_name, opt_level)
                update_gem5_config_file(file_name)
                execute_gem5(file_name)
        print()
    
        # Analysis each trace.txt file produced by the compiler 
        list_gem5_folders = module_os.listdir("./out/dynamic_analysis/gem5/")
        files_analyzed, instructions_analyzed = count_registers(list_gem5_folders, opt_level)
    
        # Generates graph
        generate_graph(opt_level)














































def generate_binary(file_name, opt_level):
    path_to_source_code = "data/dynamic_analysis/" + file_name + ".c"
    path_to_assembly = "out/dynamic_analysis/binaries/" + file_name + ".o"
    path_to_riscv_gcc = "~/Desktop/enzo/riscv-gnu-toolchain-RV32IM/riscv/bin/riscv32-unknown-elf-gcc"

    # Constructs the toolchain command to generate the binary
    toolchain_command = path_to_riscv_gcc + " " + path_to_source_code + " -march=rv32im -mabi=ilp32 -lm -static -" + opt_level + " -o " + path_to_assembly

    # Executes the command
    retcode = module_subprocess.run(toolchain_command, stdout=module_subprocess.PIPE, stderr=module_subprocess.PIPE, shell=True)
    print("\tBinary: ", sep="", end="")
    if (retcode.returncode != 0):
        print("failed.")
        return
    print("generated!")



def update_gem5_config_file(file_name):

    # Get the content from file
    is_binary_file_updated = False
    file_path = "../out/dynamic_analysis/binaries/"
    binary_line = "binary = os.path.join(thispath,\"" + file_path + file_name + ".o\",)\n"
    lines = []
    with open("cfg/gem5_custom_config.py", 'r') as file:
        lines = file.readlines()
        for i in range(0, len(lines)-1):
            line = lines[i]
            if (line[:6] == "binary"):
                if (line != binary_line):
                    lines[i] = binary_line
                    is_binary_file_updated = True
                break

    # Updates the file with the next C binary
    if (is_binary_file_updated == True):
        f = open("cfg/gem5_custom_config.py", "w")
        for line in lines:
            f.write(line)
        f.close()



def execute_gem5(file_name):

    path_to_gem5 = "../enzo/gem5-24.1.0.3/build/RISCV/gem5.opt"

    # Define output directory option
    # outdir = without modification, the directory is created where the gem5 config is located (here)
    path_outdir = "out/dynamic_analysis/gem5/" + file_name + "/"
    outdir_option = "--outdir=" + path_outdir

    # Define trace file option
    # trace_file = without modification, generated inside outdir
    path_to_trace_file = "./" + trace_file_name
    trace_file_option = "--debug-file=" + path_to_trace_file

    # Define debug options
    debug_flags = ["ExecEnable", "ExecCPSeq", "ExecUser"]
    debug_flags_option = "--debug-flags="
    for i in range(0, len(debug_flags)):
        debug_flags_option = debug_flags_option + debug_flags[i]
        if (i != len(debug_flags)-1):
            debug_flags_option = debug_flags_option + ","

    # Full command
    gem5_command = path_to_gem5 + " " + outdir_option + " " + trace_file_option + " " + debug_flags_option + " " + "cfg/gem5_custom_config.py"

    # Executing the gem5
    print("\tTrace: ", sep="", end="")
    retcode = module_subprocess.run(gem5_command, stdout=module_subprocess.PIPE, stderr=module_subprocess.PIPE, shell=True)
    if (retcode.returncode != 0):
        print("failed.")
        return
    print("generated!")



def count_registers(list_gem5_folders, opt_level):

    # Analysis each trace.txt file produced by the compiler
    files_analyzed = 0
    instructions_analyzed = 0
    for entry in riscv_abi_arch:
        entry[1] = 0

    for folder in list_gem5_folders:
        if not module_os.path.exists("./out/dynamic_analysis/gem5/" + folder + "/trace.txt"):
                continue
        f = open("./out/dynamic_analysis/gem5/" + folder + "/trace.txt", "r")
        file_content = f.readlines()
        f.close()

        # Check if the file was compiled correctly (trace.txt has lines)
        if (len(file_content) > 0):
            for line in file_content:

                # Extract the instruction on every line
                pattern_instruction = module_regularexpression.compile(r":(.*?):")
                instruction = pattern_instruction.findall(line)[1].replace("  ", "")
                instructions_analyzed = instructions_analyzed + 1

                # Iterate through every register specified on the dict
                for i in range(0, len(riscv_abi_arch)):
                    register_tuple = riscv_abi_arch[i]

                    for alias in register_tuple[0]:

                        # Instruções sem registrador destino
                        NO_DEST_INSTRUCTIONS = {'sw', 'sh', 'sb', 'beq', 'bne', 'blt', 
                                                'bge', 'bltu', 'bgeu', 'sd'}
                        
                        parts = instruction.split()
                        opcode = parts[0]
                        
                        if opcode not in NO_DEST_INSTRUCTIONS:
                            dest_register = parts[1].strip(',')  # First operand = destination
                            # Counts only dest_register

                            # Updates this register count
                            if (alias == dest_register):
                                register_tuple[1] += 1

            files_analyzed = files_analyzed + 1
            print(folder, "analyzed!")

    with open("sd_" + opt_level + "_info.txt", "w") as f:
        for i in range(0, len(riscv_abi_arch)):
            register_tuple = riscv_abi_arch[i]
            f.write(str(register_tuple) + "\n")
        f.write(str(files_analyzed))
        f.write("files analyzed!\n")
        f.write(str(instructions_analyzed))
        f.write("instructions analyzed!")

    return (files_analyzed, instructions_analyzed)







def generate_graph(opt_level):

    # Separate the registers and values for plotting
    labels = [register_tuple[0][0] for register_tuple in riscv_abi_arch]
    values = [register_tuple[1] for register_tuple in riscv_abi_arch]


    # Define the positions of the bars on the x-axis with more spacing
    x_positions = module_numpy.arange(len(labels))

    # Create the bar plot
    fig = module_plotter.figure(figsize=(16, 9))
    pog = module_plotter.bar(labels, values, color='blue')

    # Add labels and title
    module_plotter.xlabel('Registers')
    module_plotter.ylabel('Values')
    module_plotter.title('Register Values Bar Graph')

    # Set custom x-axis tick positions and labels
    module_plotter.xticks(x_positions, labels, fontsize=8)

    # Adjust layout to make sure everything fits
    module_plotter.tight_layout()

    # Save the plot as .png and .pdf
    module_plotter.savefig("sd_" + opt_level + '_trace_register_values_graph.png', dpi=300, bbox_inches='tight')
    module_plotter.savefig("sd_" + opt_level + '_trace_register_values_graph.pdf', bbox_inches='tight')

    # Display the plot
    #module_plotter.show()









main()
