LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE STD.TEXTIO.ALL;
USE work.RiscV_Package.ALL;

ENTITY TB_RegisterRenamingUnit IS
END ENTITY TB_RegisterRenamingUnit;


ARCHITECTURE testbench OF TB_RegisterRenamingUnit IS
    COMPONENT RegisterRenamingUnit IS
        PORT (
            Clock                           :  IN STD_LOGIC;
            Reset                           :  IN STD_LOGIC;
            RRU_Slices_Flags                : OUT INSTRUCTIONS_VALID_FLAGS;
    
            FU_Writing_Bus                  :  IN FU_COMMIT_BANK;        -- Upcoming writing results from Functional Units
            RBU_Commit_Bus                  :  IN RBU_COMMIT_BANK;      -- Upcoming commit operations from RBU

            Instructions_Ctrl_Vect_In    :  IN DCD_INST_CTRL_BANK;   -- Control info for every upcoming instruction
            Instructions_Info_Vect_In       :  IN DCD_INST_INFO_BANK;   -- Upcoming instructions
    
    
            -- Updated control info for every instruction
            Instructions_Control_Vect_Out   : OUT RRU_INST_CTRL_BANK;
    
            -- Updated field info for every instruction
            Instructions_Info_Vect_Out      : OUT RRU_INST_INFO_BANK                         -- RRF_TAG of RD(4 DOWNTO 0)
        );
    END COMPONENT RegisterRenamingUnit;

    SIGNAL CLOCK_PERIOD                         : TIME                                  := 5 ns;
    SIGNAL CYCLE_COUNT                          : INTEGER                               := 0;
    CONSTANT NUM_TESTS                          : INTEGER                               := 9;

    -- Testbench variables
    SIGNAL TB_CLOCK                             : STD_LOGIC                             := '0';
    SIGNAL TB_RESET                             : STD_LOGIC                             := '0';
    SIGNAL TB_RRU_SLICES_FLAGS                  : INSTRUCTIONS_VALID_FLAGS              := INSTRUCTIONS_VALID_FLAGS_INIT;
    SIGNAL TB_FU_WRITING_BUS                    : FU_COMMIT_BANK                        := (OTHERS => FU_EXECUTE_INIT);
    SIGNAL TB_RBU_COMMIT_BUS                    : RBU_COMMIT_BANK                       := (OTHERS => RBU_COMMIT_REC_INIT);
    SIGNAL TB_INSTRUCTIONS_CONTROL_VECT_IN      : DCD_INST_CTRL_BANK                    := (OTHERS => DCD_INST_CTRL_INIT);
    SIGNAL TB_INSTRUCTIONS_INFO_VECT_IN         : DCD_INST_INFO_BANK                    := (OTHERS => DCD_INST_INFO_INIT);
    SIGNAL TB_INSTRUCTIONS_CONTROL_VECT_OUT     : RRU_INST_CTRL_BANK                    := (OTHERS => RRU_INST_CTRL_INIT);
    SIGNAL TB_INSTRUCTIONS_INFO_VECT_OUT        : RRU_INST_INFO_BANK                    := (OTHERS => RRU_INST_INFO_INIT);

    -- Test file variables
    TYPE ENTRY_IN IS RECORD
        TF_CLOCK                                : STD_LOGIC;
        TF_RESET                                : STD_LOGIC;
        TF_FU_WRITING_BUS                       : FU_COMMIT_BANK;
        TF_RBU_COMMIT_BUS                       : RBU_COMMIT_BANK;
        TF_INSTRUCTIONS_CONTROL_VECT_IN         : DCD_INST_CTRL_BANK;
        TF_INSTRUCTIONS_INFO_VECT_IN            : DCD_INST_INFO_BANK;
    END RECORD ENTRY_IN;

    TYPE ENTRY_OUT IS RECORD
        TF_INSTRUCTIONS_CONTROL_VECT_OUT        : RRU_INST_CTRL_BANK;
        TF_INSTRUCTIONS_INFO_VECT_OUT           : RRU_INST_INFO_BANK;
    END RECORD ENTRY_OUT;

    TYPE MATRIX_IN IS ARRAY(0 TO NUM_TESTS-1) OF ENTRY_IN;
    TYPE MATRIX_OUT IS ARRAY(0 TO NUM_TESTS-1) OF ENTRY_OUT;

    SIGNAL DATA_IN                              : MATRIX_IN                             := (OTHERS => (
        TF_CLOCK                                => '0',
        TF_RESET                                => '0',
        TF_FU_WRITING_BUS                       => (OTHERS => FU_EXECUTE_INIT),
        TF_RBU_COMMIT_BUS                       => (OTHERS => RBU_COMMIT_REC_INIT),
        TF_INSTRUCTIONS_CONTROL_VECT_IN         => (OTHERS => DCD_INST_CTRL_INIT),
        TF_INSTRUCTIONS_INFO_VECT_IN            => (OTHERS => DCD_INST_INFO_INIT)
    ));
    SIGNAL DATA_OUT                             : MATRIX_OUT                            := (OTHERS => (
        TF_INSTRUCTIONS_CONTROL_VECT_OUT        => (OTHERS => RRU_INST_CTRL_INIT),
        TF_INSTRUCTIONS_INFO_VECT_OUT           => (OTHERS => RRU_INST_INFO_INIT)
    ));


    -- Testbench visualization signals
    TYPE RRF_FINDER_REC IS RECORD
        rrf_finder_tag : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
        rrf_finder_tag1 : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
        rrf_finder_tag2 : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
        rrf_finder_tag3 : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
    END RECORD RRF_FINDER_REC;

    SIGNAL Tag_Finder_Slice_1_Tags : RRF_FINDER_REC := (OTHERS => (OTHERS => '0'));
    SIGNAL Tag_Finder_Slice_2_Tags : RRF_FINDER_REC := (OTHERS => (OTHERS => '0'));
    SIGNAL Tag_Finder_Slice_3_Tags : RRF_FINDER_REC := (OTHERS => (OTHERS => '0'));
    SIGNAL Tag_Selector_Tags : RRF_FINDER_REC := (OTHERS => (OTHERS => '0'));

    TYPE INST_UTILIZED_REGS IS RECORD
        DestReg : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
        Src1Reg : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
        Src2Reg : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    END RECORD INST_UTILIZED_REGS;

    type INST_RRU_OUTPUTS is record
        RRFDest : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
        Src1 : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
        Src2 : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    end record INST_RRU_OUTPUTS;

    TYPE INST_RRU_INPUTS_REC IS ARRAY(0 TO 3) OF INST_UTILIZED_REGS;
    type INST_RRU_OUTPUTS_REC is array(0 to 3) of INST_RRU_OUTPUTS;
    type INST_DEST_REGS is array(0 to 3) of STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    SIGNAL Instruction_In : INST_RRU_INPUTS_REC := (others => ("00000", "00000", "00000"));
    SIGNAL Instruction_Out : INST_RRU_OUTPUTS_REC := (others => ("0000000", "00000000000000000000000000000000", "00000000000000000000000000000000"));
    SIGNAL Tag_Filter_Tags : RRF_FINDER_REC := (OTHERS => (OTHERS => '0'));
    SIGNAL Instructions_DestReg : INST_DEST_REGS := (others => (others => '0'));

BEGIN

    -- Controls the Clock signal
    Clock_Process : PROCESS
    BEGIN
    --    TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;
    --    TB_CLOCK <= '1';
        CYCLE_COUNT <= CYCLE_COUNT + 1;
        WAIT FOR CLOCK_PERIOD/2;

        IF (CYCLE_COUNT = NUM_TESTS) THEN
            REPORT "END OF TESTBENCH" SEVERITY FAILURE;
        END IF;
    END PROCESS Clock_Process;


    -- DUT Instantiation
    RRU : RegisterRenamingUnit
    PORT MAP(
        Clock                               => TB_CLOCK,
        Reset                               => TB_RESET,
        RRU_Slices_Flags                    => TB_RRU_SLICES_FLAGS,

        FU_Writing_Bus                      => TB_FU_WRITING_BUS,
        RBU_Commit_Bus                      => TB_RBU_COMMIT_BUS,

        Instructions_Ctrl_Vect_In           => TB_INSTRUCTIONS_CONTROL_VECT_IN,
        Instructions_Info_Vect_In           => TB_INSTRUCTIONS_INFO_VECT_IN,

        Instructions_Control_Vect_Out       => TB_INSTRUCTIONS_CONTROL_VECT_OUT,
        Instructions_Info_Vect_Out          => TB_INSTRUCTIONS_INFO_VECT_OUT
    );


    -- Storing file data


    -- Main testing process
    Stimulus_Process : PROCESS
    BEGIN

        -----------------------------------------------------
        -- Pre-operations (filling up ARF entries with real values to help visualize the experiments)
        tb_clock <= '1';
        TB_INSTRUCTIONS_INFO_VECT_IN(0).RD <= std_logic_vector(to_unsigned(16, SIZE_NUM_ENTRIES_ARF)); -- slice 2
        TB_INSTRUCTIONS_INFO_VECT_IN(1).RD <= std_logic_vector(to_unsigned(9, SIZE_NUM_ENTRIES_ARF)); -- slice 2
        TB_INSTRUCTIONS_INFO_VECT_IN(2).RD <= std_logic_vector(to_unsigned(26, SIZE_NUM_ENTRIES_ARF)); -- slice 3
        TB_INSTRUCTIONS_INFO_VECT_IN(3).RD <= std_logic_vector(to_unsigned(27, SIZE_NUM_ENTRIES_ARF)); -- slice 3
        TB_INSTRUCTIONS_CONTROL_VECT_IN(0).Is_RD_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(1).Is_RD_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(2).Is_RD_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(3).Is_RD_Used <= '1';
        WAIT FOR CLOCK_PERIOD/2;
        tb_clock <= '0';
        WAIT FOR CLOCK_PERIOD/2;

        tb_clock <= '1';
        TB_INSTRUCTIONS_INFO_VECT_IN(0).RD <= std_logic_vector(to_unsigned(31, SIZE_NUM_ENTRIES_ARF)); -- slice 3
        TB_INSTRUCTIONS_INFO_VECT_IN(1) <= DCD_INST_INFO_INIT;
        TB_INSTRUCTIONS_INFO_VECT_IN(2) <= DCD_INST_INFO_INIT;
        TB_INSTRUCTIONS_INFO_VECT_IN(3) <= DCD_INST_INFO_INIT;
        TB_INSTRUCTIONS_CONTROL_VECT_IN(0).Is_RD_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(1) <= DCD_INST_CTRL_INIT;
        TB_INSTRUCTIONS_CONTROL_VECT_IN(2) <= DCD_INST_CTRL_INIT;
        TB_INSTRUCTIONS_CONTROL_VECT_IN(3) <= DCD_INST_CTRL_INIT;

        TB_FU_WRITING_BUS(0).Is_Valid <= '1';
        TB_FU_WRITING_BUS(0).RRF_Tag <= std_logic_vector(to_unsigned(59, SIZE_NUM_ENTRIES_RRF));
        TB_FU_WRITING_BUS(0).Register_Data <= std_logic_vector(to_signed(1014, 32));
        TB_FU_WRITING_BUS(1).Is_Valid <= '1';
        TB_FU_WRITING_BUS(1).RRF_Tag <= std_logic_vector(to_unsigned(60, SIZE_NUM_ENTRIES_RRF));
        TB_FU_WRITING_BUS(1).Register_Data <= std_logic_vector(to_signed(2333, 32));
        TB_FU_WRITING_BUS(2).Is_Valid <= '1';
        TB_FU_WRITING_BUS(2).RRF_Tag <= std_logic_vector(to_unsigned(101, SIZE_NUM_ENTRIES_RRF));
        TB_FU_WRITING_BUS(2).Register_Data <= std_logic_vector(to_signed(7712, 32));
        TB_FU_WRITING_BUS(3).Is_Valid <= '1';
        TB_FU_WRITING_BUS(3).RRF_Tag <= std_logic_vector(to_unsigned(102, SIZE_NUM_ENTRIES_RRF));
        TB_FU_WRITING_BUS(3).Register_Data <= std_logic_vector(to_signed(4552, 32));
        WAIT FOR CLOCK_PERIOD/2;
        tb_clock <= '0';
        WAIT FOR CLOCK_PERIOD/2;

        tb_clock <= '1';
        TB_INSTRUCTIONS_INFO_VECT_IN    <= (OTHERS => DCD_INST_INFO_INIT);
        TB_INSTRUCTIONS_CONTROL_VECT_IN <= (OTHERS => DCD_INST_CTRL_INIT);
        
        TB_FU_WRITING_BUS(0).Is_Valid <= '1';
        TB_FU_WRITING_BUS(0).RRF_Tag <= std_logic_vector(to_unsigned(99, SIZE_NUM_ENTRIES_RRF));
        TB_FU_WRITING_BUS(0).Register_Data <= std_logic_vector(to_signed(5513, 32));
        TB_FU_WRITING_BUS(1) <= FU_EXECUTE_INIT;
        TB_FU_WRITING_BUS(2) <= FU_EXECUTE_INIT;
        TB_FU_WRITING_BUS(3) <= FU_EXECUTE_INIT;
        
        TB_RBU_COMMIT_BUS(0).Is_Valid <= '1';
        TB_RBU_COMMIT_BUS(0).RRF_Tag <= std_logic_vector(to_unsigned(59, SIZE_NUM_ENTRIES_RRF));
        TB_RBU_COMMIT_BUS(0).ARF_Tag <= std_logic_vector(to_unsigned(16, SIZE_NUM_ENTRIES_ARF));
        TB_RBU_COMMIT_BUS(1).Is_Valid <= '1';
        TB_RBU_COMMIT_BUS(1).RRF_Tag <= std_logic_vector(to_unsigned(60, SIZE_NUM_ENTRIES_RRF));
        TB_RBU_COMMIT_BUS(1).ARF_Tag <= std_logic_vector(to_unsigned(9, SIZE_NUM_ENTRIES_ARF));
        TB_RBU_COMMIT_BUS(2).Is_Valid <= '1';
        TB_RBU_COMMIT_BUS(2).RRF_Tag <= std_logic_vector(to_unsigned(101, SIZE_NUM_ENTRIES_RRF));
        TB_RBU_COMMIT_BUS(2).ARF_Tag <= std_logic_vector(to_unsigned(26, SIZE_NUM_ENTRIES_ARF));
        TB_RBU_COMMIT_BUS(3).Is_Valid <= '1';
        TB_RBU_COMMIT_BUS(3).RRF_Tag <= std_logic_vector(to_unsigned(102, SIZE_NUM_ENTRIES_RRF));
        TB_RBU_COMMIT_BUS(3).ARF_Tag <= std_logic_vector(to_unsigned(27, SIZE_NUM_ENTRIES_ARF));
        WAIT FOR CLOCK_PERIOD/2;
        tb_clock <= '0';
        WAIT FOR CLOCK_PERIOD/2;

        TB_CLOCK <= '1';
        TB_FU_WRITING_BUS <= (OTHERS => FU_EXECUTE_INIT);
        TB_RBU_COMMIT_BUS(0).Is_Valid <= '1';
        TB_RBU_COMMIT_BUS(0).RRF_Tag <= std_logic_vector(to_unsigned(99, SIZE_NUM_ENTRIES_RRF));
        TB_RBU_COMMIT_BUS(0).ARF_Tag <= std_logic_vector(to_unsigned(31, SIZE_NUM_ENTRIES_ARF));
        TB_RBU_COMMIT_BUS(1) <= RBU_COMMIT_REC_INIT;
        TB_RBU_COMMIT_BUS(2) <= RBU_COMMIT_REC_INIT;
        TB_RBU_COMMIT_BUS(3) <= RBU_COMMIT_REC_INIT;
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '1';
        TB_RBU_COMMIT_BUS <= (others => RBU_COMMIT_REC_INIT);
        WAIT FOR CLOCK_PERIOD/2;
        tb_clock <= '0';
        WAIT FOR CLOCK_PERIOD/2;
        -----------------------------------------------------




        -----------------------------------------------------
        -- Sends the instruction A and B
        TB_CLOCK <= '1';

        -- (real bus signals)
        TB_INSTRUCTIONS_INFO_VECT_IN(0).RD <= "10000";
        TB_INSTRUCTIONS_INFO_VECT_IN(0).RS1 <= std_logic_vector(to_unsigned(9, SIZE_NUM_ENTRIES_ARF));
        TB_INSTRUCTIONS_INFO_VECT_IN(0).RS2 <= std_logic_vector(to_unsigned(26, SIZE_NUM_ENTRIES_ARF));
        TB_INSTRUCTIONS_INFO_VECT_IN(1).RD <= "10000";
        TB_INSTRUCTIONS_INFO_VECT_IN(1).RS1 <= std_logic_vector(to_unsigned(27, SIZE_NUM_ENTRIES_ARF));
        TB_INSTRUCTIONS_INFO_VECT_IN(1).RS2 <= std_logic_vector(to_unsigned(31, SIZE_NUM_ENTRIES_ARF));
        TB_INSTRUCTIONS_INFO_VECT_IN(2).RD <= "01010";
        TB_INSTRUCTIONS_INFO_VECT_IN(3).RD <= "11011";
        TB_INSTRUCTIONS_CONTROL_VECT_IN(0).Is_RD_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(1).Is_RD_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(0).Is_RS1_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(1).Is_RS1_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(0).Is_RS2_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(1).Is_RS2_Used <= '1';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(2).Is_RD_Used <= '0';
        TB_INSTRUCTIONS_CONTROL_VECT_IN(3).Is_RD_Used <= '0';

        -- (testbench visualization signals)
        Instruction_In(0) <= ("10000", "01001", std_logic_vector(to_unsigned(26, SIZE_NUM_ENTRIES_ARF)));
        Instruction_In(1) <= ("10000", std_logic_vector(to_unsigned(27, SIZE_NUM_ENTRIES_ARF)), std_logic_vector(to_unsigned(31, SIZE_NUM_ENTRIES_ARF)));
        Instructions_DestReg <= ("10000", "10000", "01010", "11011");
        Tag_Finder_Slice_1_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 2, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Finder_Slice_2_Tags <= (
            std_logic_vector(to_unsigned(59, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned(60, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Finder_Slice_3_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned(102, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Selector_Tags <= (
            std_logic_vector(to_unsigned(59, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned(60, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned(2, SIZE_NUM_ENTRIES_RRF)),
            std_logic_vector(to_unsigned(102, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Filter_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned(60, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)),
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        WAIT FOR CLOCK_PERIOD/2;

        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;


        -----------------------------------------------------
        -- Cycle 2: Observe the experiment results inside the DUT signals
        TB_CLOCK <= '1';

        -- (real bus signals)

        -- (testbench visualization signals)
        TB_INSTRUCTIONS_CONTROL_VECT_IN <= (OTHERS => DCD_INST_CTRL_INIT);

        Instructions_DestReg <= ("00000", "00000", "00000", "00000");
        Instruction_In(0) <= ("00000", "00000", "00000");
        Instruction_In(1) <= ("00000", "00000", "00000");
        Instruction_Out(0) <= (std_logic_vector(to_unsigned(59, SIZE_NUM_ENTRIES_RRF)), std_logic_vector(to_signed(2333, 32)), std_logic_vector(to_signed(7712, 32)));
        Instruction_Out(1) <= (std_logic_vector(to_unsigned(60, SIZE_NUM_ENTRIES_RRF)), std_logic_vector(to_signed(4552, 32)), std_logic_vector(to_signed(5513, 32)));

        Tag_Finder_Slice_1_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Finder_Slice_2_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Finder_Slice_3_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Selector_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)),
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        Tag_Filter_Tags <= (
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)), 
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF)),
            std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_RRF))
        );
        WAIT FOR CLOCK_PERIOD/2;

        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;


        -------------------------------------------------------
        -- Extra timing to help visualize in the printscreen + finish off the testbench
        TB_CLOCK <= '1';

        -- (real bus signals)
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '1';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '1';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '1';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '1';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;

        TB_INSTRUCTIONS_INFO_VECT_IN    <= (OTHERS => DCD_INST_INFO_INIT);
        TB_CLOCK <= '1';
        WAIT FOR CLOCK_PERIOD/2;
        TB_CLOCK <= '0';
        WAIT FOR CLOCK_PERIOD/2;

        WAIT FOR CLOCK_PERIOD;
        WAIT FOR CLOCK_PERIOD;

        TB_FU_WRITING_BUS(1).Is_Valid <= '1';
        TB_FU_WRITING_BUS(1).RRF_Tag <= "1000000";
        TB_FU_WRITING_BUS(1).Register_Data <= "11111111111100000111111111111111";
        WAIT FOR CLOCK_PERIOD;

        WAIT FOR CLOCK_PERIOD;

        WAIT FOR CLOCK_PERIOD;

        WAIT;
    END PROCESS Stimulus_Process;


END ARCHITECTURE testbench;