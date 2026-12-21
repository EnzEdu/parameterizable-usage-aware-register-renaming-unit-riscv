LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_RRF_TagFinder IS
    GENERIC(
        NUM_RRF_REGS_SLICE      : INTEGER := 20;
        NUM_ARF_REGS_ASSOCIATED : INTEGER := 4;
        OFFSET_RRF_ENTRY        : INTEGER := 0
    );
    PORT(
        RD_Inst_Vect                :  IN STD_LOGIC_VECTOR((SIZE_NUM_ENTRIES_ARF*NUM_INSTRUCTIONS_OOP)-1 DOWNTO 0);
        ARF_Slice_Regs_Vect         :  IN STD_LOGIC_VECTOR((SIZE_NUM_ENTRIES_ARF*NUM_ARF_REGS_ASSOCIATED)-1 DOWNTO 0);
        RRF_Slice_Busy_Vect         :  IN STD_LOGIC_VECTOR(NUM_RRF_REGS_SLICE-1 DOWNTO 0);

        RRF_Free_Tags_Valid         : OUT INSTRUCTIONS_VALID_FLAGS;
        RRF_Free_Tags_Vect          : OUT RRF_TAGS_VECT
    );
END ENTITY RegisterRenamingUnit_RRF_TagFinder;

ARCHITECTURE behavioral of RegisterRenamingUnit_RRF_TagFinder IS

    TYPE RD_INST_DETECTION_HIST_ARR IS ARRAY(0 TO NUM_ARF_REGS_ASSOCIATED-1) OF STD_LOGIC;
    TYPE RD_INST_DETECTION_VECT_HIST_ARR IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RD_INST_DETECTION_HIST_ARR;
    SIGNAL RD_Inst_Detection_Vect_Hist : RD_INST_DETECTION_VECT_HIST_ARR := (OTHERS => (OTHERS => '0'));

    SIGNAL Is_Inst_RD_On_Slice_Vect : INSTRUCTIONS_VALID_FLAGS := (OTHERS => '0');


    TYPE RD_INST_FREE_TAG_HIST_ARR IS ARRAY(0 TO NUM_RRF_REGS_SLICE-1) OF STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
    TYPE RD_INST_FREE_TAG_VECT_HIST_ARR IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RD_INST_FREE_TAG_HIST_ARR;
    SIGNAL Inst_RD_Free_Tag_Hist : RD_INST_FREE_TAG_VECT_HIST_ARR := (OTHERS => (OTHERS => (OTHERS => '0')));
    
    TYPE RD_INST_FREE_TAG_VALID_HIST_ARR IS ARRAY(0 TO NUM_RRF_REGS_SLICE-1) OF STD_LOGIC;
    TYPE RD_INST_FREE_TAG_VALID_VECT_HIST_ARR IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RD_INST_FREE_TAG_VALID_HIST_ARR;
    SIGNAL Inst_RD_Free_Tag_Valid_Hist : RD_INST_FREE_TAG_VALID_VECT_HIST_ARR := (OTHERS => (OTHERS => '0'));


BEGIN

    ------------------------------------------------------------------------------------------------
    -- CHECK WHICH RD REGISTERS, FROM EVERY UPCOMING INSTRUCTION, IS ON THIS SLICE
    genin : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RD_Inst_Detection_Vect_Hist(i)(0) <= 
            '1' WHEN (
                RD_Inst_Vect((SIZE_NUM_ENTRIES_ARF*(i+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*i)) 
                = 
                ARF_Slice_Regs_Vect(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0) 
            ) ELSE

            '0';
    END GENERATE genin;

    hist1 : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        hist2 : FOR j IN 1 TO NUM_ARF_REGS_ASSOCIATED-1 GENERATE
            RD_Inst_Detection_Vect_Hist(i)(j) <= 
                '1' WHEN 
                    (
                        RD_Inst_Vect((SIZE_NUM_ENTRIES_ARF*(i+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*i)) 
                        = 
                        ARF_Slice_Regs_Vect((SIZE_NUM_ENTRIES_ARF*(j+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*j)) 
                    )
                    OR
                    (
                        RD_Inst_Detection_Vect_Hist(i)(j-1) = '1'
                    ) 
                ELSE

                '0';
        END GENERATE hist2;
    END GENERATE hist1;

    Build_RD_On_Slice : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Is_Inst_RD_On_Slice_Vect(i) <= RD_Inst_Detection_Vect_Hist(i)(NUM_ARF_REGS_ASSOCIATED-1);
    END GENERATE Build_RD_On_Slice;
    ----------------------------




    -- SEARCH FOR THE FIRST FREE TAG FOR THE FIRST VALID RD
    Inst_RD_Free_Tag_Hist(0)(NUM_RRF_REGS_SLICE-1) <= 
        std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+NUM_RRF_REGS_SLICE-1, SIZE_NUM_ENTRIES_RRF)) 
            WHEN (
                (RRF_Slice_Busy_Vect(NUM_RRF_REGS_SLICE-1) = '0')
            ) ELSE

        (OTHERS => '0');

    Inst_RD_Free_Tag_Valid_Hist(0)(NUM_RRF_REGS_SLICE-1) <= 
        '1'
            WHEN (
                (RRF_Slice_Busy_Vect(NUM_RRF_REGS_SLICE-1) = '0')
            ) ELSE

        '0';

    hist3 : FOR j IN NUM_RRF_REGS_SLICE-2 DOWNTO 0 GENERATE
        Inst_RD_Free_Tag_Hist(0)(j) <= 
            std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+j, SIZE_NUM_ENTRIES_RRF)) WHEN ((RRF_Slice_Busy_Vect(j) = '0')) ELSE
            Inst_RD_Free_Tag_Hist(0)(j+1);

        Inst_RD_Free_Tag_Valid_Hist(0)(j) <= 
            '1'
                WHEN (
                    (RRF_Slice_Busy_Vect(j) = '0')
                ) ELSE

            Inst_RD_Free_Tag_Valid_Hist(0)(j+1);
    END GENERATE hist3;


    -- SEARCH FOR MORE FREE TAGS FOR THE REST OF VALID RD_TAGS
    hist4 : FOR i IN 1 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Inst_RD_Free_Tag_Hist(i)(NUM_RRF_REGS_SLICE-1) <= 
            std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+NUM_RRF_REGS_SLICE-1, SIZE_NUM_ENTRIES_RRF)) 
                WHEN (
                    (RRF_Slice_Busy_Vect(NUM_RRF_REGS_SLICE-1) = '0')
                    AND
                    std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+NUM_RRF_REGS_SLICE-1, SIZE_NUM_ENTRIES_RRF)) > Inst_RD_Free_Tag_Hist(i-1)(0)
                ) ELSE

            (OTHERS => '0');

        Inst_RD_Free_Tag_Valid_Hist(i)(NUM_RRF_REGS_SLICE-1) <= 
            '1'
                WHEN (
                    (RRF_Slice_Busy_Vect(NUM_RRF_REGS_SLICE-1) = '0')
                    AND
                    std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+NUM_RRF_REGS_SLICE-1, SIZE_NUM_ENTRIES_RRF)) > Inst_RD_Free_Tag_Hist(i-1)(0)
                ) ELSE

            '0';
    END GENERATE hist4;




    
    hist5 : FOR i IN 1 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        hist6 : FOR j IN NUM_RRF_REGS_SLICE-2 DOWNTO 0 GENERATE
            Inst_RD_Free_Tag_Hist(i)(j) <= 
                std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+j, SIZE_NUM_ENTRIES_RRF)) 
                WHEN (
                    (RRF_Slice_Busy_Vect(j) = '0')
                    AND
                    std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+j, SIZE_NUM_ENTRIES_RRF)) > Inst_RD_Free_Tag_Hist(i-1)(0)
                ) ELSE
                Inst_RD_Free_Tag_Hist(i)(j+1);

            Inst_RD_Free_Tag_Valid_Hist(i)(j) <= 
                '1'
                    WHEN (
                        (RRF_Slice_Busy_Vect(j) = '0')
                        AND
                        std_logic_vector(to_unsigned(OFFSET_RRF_ENTRY+j, SIZE_NUM_ENTRIES_RRF)) > Inst_RD_Free_Tag_Hist(i-1)(0)
                    ) ELSE

                Inst_RD_Free_Tag_Valid_Hist(i)(j+1);
        END GENERATE hist6;
    END GENERATE hist5;


    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RRF_Free_Tags_Valid(i) <= 
            Inst_RD_Free_Tag_Valid_Hist(i)(0) WHEN (Is_Inst_RD_On_Slice_Vect(i) = '1') ELSE
            '0';
        RRF_Free_Tags_Vect(i) <= 
            Inst_RD_Free_Tag_Hist(i)(0) WHEN (Is_Inst_RD_On_Slice_Vect(i) = '1') ELSE
            (OTHERS => '0');
    END GENERATE genout;

    
END ARCHITECTURE behavioral;