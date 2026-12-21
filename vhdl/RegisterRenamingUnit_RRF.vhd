LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
use ieee.std_logic_misc.all; 
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_RRF IS
    PORT(
        Clock                       :  IN STD_LOGIC;
        Reset                       :  IN STD_LOGIC;

        -- RRU
        FU_Writing_Info             :  IN FU_COMMIT_BANK;    -- FunctionalUnits writing bus
        RBU_Tags_Bus                :  IN RBU_COMMIT_BANK; -- FROM RRU

        Available_RRF_Slices_Flags  : OUT INSTRUCTIONS_VALID_FLAGS;
        Inst_Renamed_Tags           : OUT RRF_RENAMED_TAGS_BANK;
        RRF_Operands_Info           : OUT OPERAND_INFO_BANK;
        RRF_Operands_Ctrl           : OUT OPERAND_CTRL_BANK;

        -- ARF
        ARF_RD_Inst_Vect            :  IN ARF_TAGS_VECT;
        ARF_Renaming_Info           :  IN ARF_RENAME_BANK;
        ARF_Operands_Info           :  IN OPERAND_INFO_BANK;
        ARF_Operands_Ctrl           :  IN OPERAND_CTRL_BANK;

        RBU_Tags_Bus_Out            : OUT RBU_COMMIT_BANK; -- TO ARF
        RBU_Register_Data_Bus       : OUT RRF_REGISTER_DATA_VECT; -- TO ARF

        RRF_Free_Tags               : OUT RRF_TAGS_VECT;           -- TO ARF
        RRF_Free_Tags_Ctrl          : OUT INSTRUCTIONS_VALID_FLAGS -- TO ARF
    );
END ENTITY RegisterRenamingUnit_RRF;

ARCHITECTURE behavioral OF RegisterRenamingUnit_RRF IS
    SIGNAL RRF                      : BANKREG_RRF                   := (OTHERS => RRU_RRF_REGISTER_INIT);

    --------------------------------------------------------------------------------------------------
    -------------------------------- FREE_RRF_TAGS_IDENTIFICATION BLOCK ------------------------------
    COMPONENT RegisterRenamingUnit_RRF_TagFinder IS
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
    END COMPONENT RegisterRenamingUnit_RRF_TagFinder;

    SUBTYPE LOP1 IS STD_LOGIC_VECTOR((NUM_ENTRIES_EVERY_SLICE_RRF_VECT(0))-1 DOWNTO 0);
    SUBTYPE LOP2 IS STD_LOGIC_VECTOR((NUM_ENTRIES_EVERY_SLICE_RRF_VECT(1))-1 DOWNTO 0);
    SUBTYPE LOP3 IS STD_LOGIC_VECTOR((NUM_ENTRIES_EVERY_SLICE_RRF_VECT(2))-1 DOWNTO 0);

    SIGNAL RRF_Busy_Vect_Slice_1_Bank : LOP1 := (OTHERS => '0');
    SIGNAL RRF_Busy_Vect_Slice_2_Bank : LOP2 := (OTHERS => '0');
    SIGNAL RRF_Busy_Vect_Slice_3_Bank : LOP3 := (OTHERS => '0');
    SIGNAL RRF_Chosen_Tags_Ctrl_Vect    : INSTRUCTIONS_VALID_FLAGS      := (OTHERS => '0');
    SIGNAL RRF_Chosen_Free_Tags_Vect    : RRF_TAGS_VECT                 := (OTHERS => SLICE_TAG_RRF_INIT);
    -------------------------------- FREE_RRF_TAGS_IDENTIFICATION BLOCK ------------------------------
    --------------------------------------------------------------------------------------------------
















    SUBTYPE RRF_TAG_BITMASK_TYPE                IS STD_LOGIC_VECTOR(NUM_ENTRIES_RRF-1 DOWNTO 0);
    SUBTYPE RRF_REGISTER_DATA_BITMASK_TYPE      IS STD_LOGIC_VECTOR((REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1 DOWNTO 0);

    CONSTANT RRF_TAG_BITMASK_INIT               : RRF_TAG_BITMASK_TYPE                  := (OTHERS => '0');
    CONSTANT RRF_REGISTER_DATA_BITMASK_INIT     : RRF_REGISTER_DATA_BITMASK_TYPE        := (OTHERS => '0');

    TYPE ARF_TAG_BITMASK_VECT                   IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)   OF RRF_TAG_BITMASK_TYPE;
    TYPE FU_TAG_BITMASK_VECT                    IS ARRAY(0 TO (NUM_TOTAL_FU-NUM_ALU_STO)-1)           OF RRF_TAG_BITMASK_TYPE;
    TYPE RBU_TAG_BITMASK_VECT                   IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)   OF RRF_TAG_BITMASK_TYPE;
    TYPE ARF_REGISTER_DATA_BITMASK_VECT         IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)   OF RRF_REGISTER_DATA_BITMASK_TYPE;
    TYPE FU_REGISTER_DATA_BITMASK_VECT          IS ARRAY(0 TO (NUM_TOTAL_FU-NUM_ALU_STO)-1)           OF RRF_REGISTER_DATA_BITMASK_TYPE;

    SIGNAL ARF_Tag_Bitmask_Bank                 : ARF_TAG_BITMASK_VECT                  := (OTHERS => RRF_TAG_BITMASK_INIT);
    SIGNAL FU_Tag_Bitmask_Bank                  : FU_TAG_BITMASK_VECT                   := (OTHERS => RRF_TAG_BITMASK_INIT);
    SIGNAL RBU_Tag_Bitmask_Bank                 : RBU_TAG_BITMASK_VECT                  := (OTHERS => RRF_TAG_BITMASK_INIT);
    SIGNAL ARF_Register_Data_Bitmask_Bank       : ARF_REGISTER_DATA_BITMASK_VECT        := (OTHERS => RRF_REGISTER_DATA_BITMASK_INIT);
    SIGNAL FU_Register_Data_Bitmask_Bank        : FU_REGISTER_DATA_BITMASK_VECT         := (OTHERS => RRF_REGISTER_DATA_BITMASK_INIT);

    SIGNAL Bus_ARF_Tag_Bitmask                  : RRF_TAG_BITMASK_TYPE                  := RRF_TAG_BITMASK_INIT;
    SIGNAL Bus_FU_Tag_Bitmask                   : RRF_TAG_BITMASK_TYPE                  := RRF_TAG_BITMASK_INIT;
    SIGNAL Bus_RBU_Tag_Bitmask                  : RRF_TAG_BITMASK_TYPE                  := RRF_TAG_BITMASK_INIT;
    SIGNAL Bus_ARF_Register_Data_Bitmask        : RRF_REGISTER_DATA_BITMASK_TYPE        := RRF_REGISTER_DATA_BITMASK_INIT;
    SIGNAL Bus_FU_Register_Data_Bitmask         : RRF_REGISTER_DATA_BITMASK_TYPE        := RRF_REGISTER_DATA_BITMASK_INIT;

    SIGNAL Bus_Update_Tags_Bitmask              : RRF_TAG_BITMASK_TYPE                  := RRF_TAG_BITMASK_INIT;
    SIGNAL Bus_Update_Register_Data_Bitmask     : RRF_REGISTER_DATA_BITMASK_TYPE        := RRF_REGISTER_DATA_BITMASK_INIT;








    SUBTYPE RD_INST_ARR IS STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*SIZE_NUM_ENTRIES_ARF)-1 DOWNTO 0);
    SIGNAL RD_Inst_Conc : RD_INST_ARR := (OTHERS => '0');


    TYPE RRF_CHOSEN_FREE_TAGS_ARR IS ARRAY(0 TO NUM_SLICES_RRF-1) OF RRF_TAGS_VECT;
    SIGNAL RRF_Chosen_Free_Tags_Bank : RRF_CHOSEN_FREE_TAGS_ARR := (OTHERS => (OTHERS => (OTHERS => '0')));

    TYPE RRF_CHOSEN_FREE_TAGS_CTRL_ARR IS ARRAY(0 TO NUM_SLICES_RRF-1) OF INSTRUCTIONS_VALID_FLAGS;
    SIGNAL RRF_Chosen_Tags_Ctrl_Bank : RRF_CHOSEN_FREE_TAGS_CTRL_ARR := (OTHERS => (OTHERS => '0'));

    SUBTYPE RRF_TAGS_CONC IS STD_LOGIC_VECTOR((num_slices_rrf*SIZE_NUM_ENTRIES_RRF)-1 DOWNTO 0);
    TYPE POPO IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRF_TAGS_CONC;
    SIGNAL RRF_Chosen_Free_Tags_Conc_Bank : POPO := (OTHERS => (others => '0'));

    subtype uio is std_logic_vector((num_instructions_oop*num_slices_rrf)-1 downto 0);
    SIGNal RRF_Chosen_Tags_Ctrl_Conc_Bank : uio := (others => '0');

    SIGNAL ARF_Reg_Slice_1_RRF_Bank : STD_LOGIC_VECTOR((SIZE_NUM_ENTRIES_ARF*NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(0))-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL ARF_Reg_Slice_2_RRF_Bank : STD_LOGIC_VECTOR((SIZE_NUM_ENTRIES_ARF*NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(1))-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL ARF_Reg_Slice_3_RRF_Bank : STD_LOGIC_VECTOR((SIZE_NUM_ENTRIES_ARF*NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(2))-1 DOWNTO 0) := (OTHERS => '0');












    COMPONENT OR_Reducer IS
        GENERIC(
            NUM_ELEMENTS_ARRAY  : INTEGER := 4;
            ELEMENT_DATA_WIDTH  : INTEGER := 32
        );
        PORT(
            Vect        :  IN STD_LOGIC_VECTOR((NUM_ELEMENTS_ARRAY*ELEMENT_DATA_WIDTH)-1 DOWNTO 0);

            Bitmask     : OUT STD_LOGIC_VECTOR((ELEMENT_DATA_WIDTH)-1 DOWNTO 0)
        );
    END COMPONENT OR_Reducer;

    SIGNAL ARF_Tag_Bitmask_Conc                 : STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*NUM_ENTRIES_RRF)-1 DOWNTO 0)                       := (OTHERS => '0');
    SIGNAL FU_Tag_Bitmask_Conc                  : STD_LOGIC_VECTOR(((NUM_TOTAL_FU-NUM_ALU_STO)*NUM_ENTRIES_RRF)-1 DOWNTO 0)                               := (OTHERS => '0');
    SIGNAL RBU_Tag_Bitmask_Conc                 : STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*NUM_ENTRIES_RRF)-1 DOWNTO 0)                       := (OTHERS => '0');
    SIGNAL Update_Tag_Bitmask_Conc              : STD_LOGIC_VECTOR((3*NUM_ENTRIES_RRF)-1 DOWNTO 0)                                          := (OTHERS => '0');

    SIGNAL ARF_Register_Data_Bitmask_Conc       : STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1 DOWNTO 0)   := (OTHERS => '0');
    SIGNAL FU_Register_Data_Bitmask_Conc        : STD_LOGIC_VECTOR(((NUM_TOTAL_FU-NUM_ALU_STO)*REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1 DOWNTO 0)           := (OTHERS => '0');
    SIGNAL Update_Register_Data_Bitmask_Conc    : STD_LOGIC_VECTOR((2*(REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1) DOWNTO 0)                    := (OTHERS => '0');
















    COMPONENT RegisterRenamingUnit_RRF_ReadyDataFinder IS
        PORT (
            Slice_Register_Data     :  IN STD_LOGIC_VECTOR((REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1 DOWNTO 0);
            Slice_Is_Ready          :  IN MASK_RRF_BIT;
            RBU_Tags                :  IN STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*SIZE_NUM_ENTRIES_RRF)-1 DOWNTO 0);

            Chosen_Register_Data    : OUT STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*REGISTER_DATA_WIDTH)-1 DOWNTO 0)
        );
    END COMPONENT RegisterRenamingUnit_RRF_ReadyDataFinder;

    SIGNAL Register_Data_Bank : STD_LOGIC_VECTOR((REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL Is_Ready_Bank : MASK_RRF_BIT := (OTHERS => '0');
    SIGNAL RBU_Tags_Bank : STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*SIZE_NUM_ENTRIES_RRF)-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL Chosen_Register_Data_Bank : STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*REGISTER_DATA_WIDTH)-1 DOWNTO 0) := (OTHERS => '0');









    COMPONENT RegisterRenamingUnit_RRF_OperandDataSelector IS
        PORT(
            --
            Operand_Tag             :  IN PROCESSOR_REGISTER_DATA;
            RRF_Register_Data_Vect  :  IN RRF_REG_DATA_BANK;
            RRF_Is_Ready_Vect       :  IN MASK_RRF_BIT;
            RRF_Is_Busy_Vect        :  IN MASK_RRF_BIT;
            
            Operand_Data            : OUT PROCESSOR_REGISTER_DATA;
            Operand_Is_Ready        : OUT STD_LOGIC;
            Operand_Is_Busy         : OUT STD_LOGIC
        );
    END COMPONENT RegisterRenamingUnit_RRF_OperandDataSelector;

    SIGNAL RRF_Register_Data_Vect   : RRF_REG_DATA_BANK     := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL RRF_Is_Ready_Vect        : MASK_RRF_BIT          := (OTHERS => '0');
    SIGNAL RRF_Is_Busy_Vect         : MASK_RRF_BIT          := (OTHERS => '0');

    SIGNAL RS1_Data                 : INST_REGISTER_DATA_VECT   := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL RS1_Is_Ready             : INST_FLAG_VECT            := (OTHERS => '0');
    SIGNAL RS1_Is_Busy              : INST_FLAG_VECT            := (OTHERS => '0');

    SIGNAL RS2_Data                 : INST_REGISTER_DATA_VECT   := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL RS2_Is_Ready             : INST_FLAG_VECT            := (OTHERS => '0');
    SIGNAL RS2_Is_Busy              : INST_FLAG_VECT            := (OTHERS => '0');



BEGIN

    --------------------------------------------------------------------------------------------------
    ----------------------------- RRF_UPDATED_TAGS IDENTIFICATION BLOCK ------------------------------
    -- This block is responsible for generating the bitmask representing all the tags being modified 
    -- on this clock cycle. A "modified tag" means the entry will update it's Register_Data field.
    -- 
    -- It is the OR result of three bitmasks:
    --     The bitmask of the registers renamed by ARF
    --     The bitmask of the registers having their data updated by FUs
    --     The bitmask of the registers being commited by the RBU
    

    -- The first step is to convert all received tags from write operations, into bitmasks.
    --
    -- Write operations from ARF and RBU modifies up to NUM_OPERATIONS_OOP tags each, while those 
    -- from FUs can modify up to (NUM_TOTAL_FU-NUM_ALU_STO) tags on total.
    --
    -- Each tag becomes an bitmask that has NUM_ENTRIES_RRF bits, which are all zeros,
    -- except for the index corresponding to the tag (if it's a valid operation)
    Generation_ARF_Tags_Bitmasks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        ARF_Tag_Bitmask_Bank(i) <=
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_RRF), 
                    to_integer(unsigned(ARF_Renaming_Info(i).RRF_Tag_Used))
                )
            ) WHEN (ARF_Renaming_Info(i).Is_Valid = '1') ELSE

            (OTHERS => '0');
    END GENERATE Generation_ARF_Tags_Bitmasks;

    Generation_FU_Tags_Bitmasks : FOR i IN 0 TO (NUM_TOTAL_FU-NUM_ALU_STO)-1 GENERATE
        FU_Tag_Bitmask_Bank(i) <= 
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_RRF), 
                    to_integer(unsigned(FU_Writing_Info(i).RRF_Tag))
                )
            ) WHEN (FU_Writing_Info(i).Is_Valid = '1') ELSE
            
            (OTHERS => '0');
    END GENERATE Generation_FU_Tags_Bitmasks;

    Generation_RBU_Tags_Bitmasks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Tag_Bitmask_Bank(i) <= 
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_RRF), 
                    to_integer(unsigned(RBU_Tags_Bus(i).RRF_Tag))
                )
            ) WHEN (RBU_Tags_Bus(i).Is_Valid = '1') ELSE

            (OTHERS => '0');
    END GENERATE Generation_RBU_Tags_Bitmasks;


    -- The second step is, for every write operation type, reduce all bitmasks generated
    -- into a single bitmask of NUM_ENTRIES_RRF bits.
    --
    -- This is done by concatenating the bitmasks generated to a single vector, and then using
    -- the OR operation for reducing them to a single bitmask for each type.
    Concatenation_ARF_Tags_Bitmasks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        ARF_Tag_Bitmask_Conc(
            (NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO
            (NUM_ENTRIES_RRF*i)
        ) <= ARF_Tag_Bitmask_Bank(i);
    END GENERATE Concatenation_ARF_Tags_Bitmasks;

    Concatenation_FU_Tags_Bitmasks : FOR i IN 0 TO (NUM_TOTAL_FU-NUM_ALU_STO)-1 GENERATE
        FU_Tag_Bitmask_Conc(
            (NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO
            (NUM_ENTRIES_RRF*i)
        ) <= FU_Tag_Bitmask_Bank(i);
    END GENERATE Concatenation_FU_Tags_Bitmasks;

    Concatenation_RBU_Tags_Bitmasks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Tag_Bitmask_Conc(
            (NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO
            (NUM_ENTRIES_RRF*i)
        ) <= RBU_Tag_Bitmask_Bank(i);
    END GENERATE Concatenation_RBU_Tags_Bitmasks;


    Reduction_ARF_Tags_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => NUM_ENTRIES_RRF
    )
    PORT MAP(
        Vect                => ARF_Tag_Bitmask_Conc,
        Bitmask             => Bus_ARF_Tag_Bitmask
    );

    Reduction_FU_Tags_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => (NUM_TOTAL_FU-NUM_ALU_STO),
        ELEMENT_DATA_WIDTH  => NUM_ENTRIES_RRF
    )
    PORT MAP(
        Vect                => FU_Tag_Bitmask_Conc,
        Bitmask             => Bus_FU_Tag_Bitmask
    );

    Reduction_RBU_Tags_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => NUM_ENTRIES_RRF
    )
    PORT MAP(
        Vect                => RBU_Tag_Bitmask_Conc,
        Bitmask             => Bus_RBU_Tag_Bitmask
    );


    -- The third step is to unite the master bitmask of each type into a single bitmask,
    -- by concatenating the reduced bitmasks of each type and OR-reducing.
    Update_Tag_Bitmask_Conc <= Bus_RBU_Tag_Bitmask & Bus_FU_Tag_Bitmask & Bus_ARF_Tag_Bitmask;

    Reduction_Update_Tags_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => 3,
        ELEMENT_DATA_WIDTH  => NUM_ENTRIES_RRF
    )
    PORT MAP(
        Vect                => Update_Tag_Bitmask_Conc,
        Bitmask             => Bus_Update_Tags_Bitmask
    );
    ----------------------------- RRF_UPDATED_TAGS IDENTIFICATION BLOCK ------------------------------
    --------------------------------------------------------------------------------------------------



    --------------------------------------------------------------------------------------------------
    ------------------------------- RRF_UPDATED_DATA DEFINING BLOCK ----------------------------------
    -- This block is responsible for generating the bitmask representing all the new register data 
    -- being written into RRF entries on this clock cycle. 
    --
    -- It is the OR result of the following bitmasks:
    --     The bitmask representing the issuing data coming from the ARF register
    --     The bitmask representing the completion data coming from the FUs
    Generation_ARF_Data_Bitmasks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        ARF_Register_Data_Bitmask_Bank(i) <=
            std_logic_vector(
                shift_left(
                    resize(
                        unsigned(ARF_Renaming_Info(i).ARF_Register_Data),
                        REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF
                    ),
                    REGISTER_DATA_WIDTH*to_integer(unsigned(ARF_Renaming_Info(i).RRF_Tag_Used))
                )
            ) WHEN (ARF_Renaming_Info(i).Is_Valid = '1') ELSE
            
            (OTHERS => '0');
    END GENERATE Generation_ARF_Data_Bitmasks;

    Generation_FU_Data_Bitmasks : FOR i IN 0 TO (NUM_TOTAL_FU-NUM_ALU_STO)-1 GENERATE
        FU_Register_Data_Bitmask_Bank(i) <=
            std_logic_vector(
                shift_left(
                    resize(
                        unsigned(FU_Writing_Info(i).Register_Data),
                        REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF
                    ),
                    REGISTER_DATA_WIDTH*to_integer(unsigned(FU_Writing_Info(i).RRF_Tag))
                )
            ) WHEN (FU_Writing_Info(i).Is_Valid = '1') ELSE

            (OTHERS => '0');
    END GENERATE Generation_FU_Data_Bitmasks;


    --
    Concatenation_ARF_Data_Bitmasks : FOR i IN ARF_Register_Data_Bitmask_Bank'RANGE GENERATE
        ARF_Register_Data_Bitmask_Conc(
            (REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO
            (REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF*i)
        ) <= ARF_Register_Data_Bitmask_Bank(i);
    END GENERATE Concatenation_ARF_Data_Bitmasks;

    Concatenation_FU_Data_Bitmasks : FOR i IN FU_Register_Data_Bitmask_Bank'RANGE GENERATE
        FU_Register_Data_Bitmask_Conc(
            (REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO
            (REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF*i)
        ) <= FU_Register_Data_Bitmask_Bank(i);
    END GENERATE Concatenation_FU_Data_Bitmasks;


    --
    Reduction_ARF_Data_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => (REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)
    )
    PORT MAP(
        Vect                => ARF_Register_Data_Bitmask_Conc,
        Bitmask             => Bus_ARF_Register_Data_Bitmask
    );

    Reduction_FU_Data_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => (NUM_TOTAL_FU-NUM_ALU_STO),
        ELEMENT_DATA_WIDTH  => (REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)
    )
    PORT MAP(
        Vect                => FU_Register_Data_Bitmask_Conc,
        Bitmask             => Bus_FU_Register_Data_Bitmask
    );


    --
    Update_Register_Data_Bitmask_Conc <= Bus_FU_Register_Data_Bitmask & Bus_ARF_Register_Data_Bitmask;

    Reduction_Update_Data_Bitmasks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => 2,
        ELEMENT_DATA_WIDTH  => REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF
    )
    PORT MAP(
        Vect                => Update_Register_Data_Bitmask_Conc,
        Bitmask             => Bus_Update_Register_Data_Bitmask
    );
    --------------------------------------------------------------------------------------------------



    --------------------------------------------------------------------------------------------------
    Updating_RRF_Entries : FOR ind IN 0 to NUM_ENTRIES_RRF-1 GENERATE
        PROCESS (Clock, Reset, RRF)
        BEGIN

            IF (Reset = '1') THEN
                RRF(ind).Register_Data <= (OTHERS => '0');
                RRF(ind).Is_Ready <= '0';
                RRF(ind).Is_Busy <= '0';

            ELSIF (Rising_edge(Clock)) THEN

                -- updating register data
                IF (Bus_Update_Tags_Bitmask(ind) = '1') THEN
                    RRF(ind).Register_Data <= Bus_Update_Register_Data_Bitmask(
                        (REGISTER_DATA_WIDTH*(ind+1))-1
                        DOWNTO
                        (REGISTER_DATA_WIDTH*ind)
                    );
                ELSE
                    RRF(ind).Register_Data <= RRF(ind).Register_Data;
                END IF;


                IF (RRF(ind).Is_Busy = '1') THEN
                    -- If this index is having its data updated by an FU, the bit Ready is set
                    IF (RRF(ind).Is_Ready = '0') THEN
                        RRF(ind).Is_Ready <= RRF(ind).Is_Ready OR Bus_FU_Tag_Bitmask(ind);

                    -- If this index is passing its data back to the ARF, the bit Ready becomes zero
                    ELSE
                        RRF(ind).Is_Ready <= RRF(ind).Is_Ready XOR Bus_RBU_Tag_Bitmask(ind);
                    END IF;
                END IF;


                -- If this index is being instantiated by an instruction, the bit Busy is set
                IF (RRF(ind).Is_Busy = '0') THEN
                    RRF(ind).Is_Busy <= RRF(ind).Is_Busy OR Bus_ARF_Tag_Bitmask(ind);

                -- If this index is passing its data back to the ARF, the bit Busy becomes zero
                ELSE
                    RRF(ind).Is_Busy <= RRF(ind).Is_Busy XOR Bus_RBU_Tag_Bitmask(ind);
                END IF;

            ELSE
                RRF(ind).Register_Data <= RRF(ind).Register_Data;
                RRF(ind).Is_Ready <= RRF(ind).Is_Ready;
                RRF(ind).Is_Busy <= RRF(ind).Is_Busy;
            END IF;

        END PROCESS;

    END GENERATE Updating_RRF_Entries;
    --------------------------------------------------------------------------------------------------





    --------------------------------------------------------------------------------------------------
    RBU_Tags_Bus_Out <= RBU_Tags_Bus;

    Build_RRF_Vect : FOR i IN 0 TO NUM_ENTRIES_RRF-1 GENERATE
        Register_Data_Bank(
            (REGISTER_DATA_WIDTH*(i+1))-1
            DOWNTO 
            REGISTER_DATA_WIDTH*i
        ) <= RRF(i).Register_Data;

        Is_Ready_Bank(i) <= RRF(i).Is_Ready;
    END GENERATE Build_RRF_Vect;
    Build_RBU_Input : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Tags_Bank(
            (SIZE_NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO 
            SIZE_NUM_ENTRIES_RRF*i
        ) <= RBU_Tags_Bus(i).RRF_Tag;
    END GENERATE Build_RBU_Input;

    readydatafinder : RegisterRenamingUnit_RRF_ReadyDataFinder
    PORT MAP(
        Slice_Register_Data     => Register_Data_Bank,
        Slice_Is_Ready          => Is_Ready_Bank,
        RBU_Tags                => RBU_Tags_Bank,

        Chosen_Register_Data    => Chosen_Register_Data_Bank
    );

    Build_RBU_Output : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Register_Data_Bus(i) <= 
            Chosen_Register_Data_Bank(
                (REGISTER_DATA_WIDTH*(i+1)-1)
                DOWNTO
                (REGISTER_DATA_WIDTH*i)
            );
    END GENERATE Build_RBU_Output;
    --------------------------------------------------------------------------------------------------



    --------------------------------------------------------------------------------------------------
    ------------------------------ RRF_FREE_TAGS IDENTIFICATION BLOCK --------------------------------
    -- This block is responsible for defining the RRF entry dedicated to the RD of every upcoming 
    -- instruction.

    -- Generate the concatenated vector of RD registers being written
    gen_conc_rd_reg : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RD_Inst_Conc((SIZE_NUM_ENTRIES_ARF*(i+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*i)) <=
            ARF_RD_Inst_Vect(i);
    END GENERATE gen_conc_rd_reg;

    -- Generate the concatenated vector of valid ARF registers for each slice
    gen_conc_arf_reg_slc1 : FOR i IN 0 TO NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(0)-1 GENERATE
        ARF_Reg_Slice_1_RRF_Bank((SIZE_NUM_ENTRIES_ARF*(i+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*i)) <= 
            REGISTERS_SLICE_1_RRF_VECT(i);
    END GENERATE gen_conc_arf_reg_slc1;
    gen_conc_arf_reg_slc2 : FOR i IN 0 TO NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(1)-1 GENERATE
        ARF_Reg_Slice_2_RRF_Bank((SIZE_NUM_ENTRIES_ARF*(i+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*i)) <= 
            REGISTERS_SLICE_2_RRF_VECT(i);
    END GENERATE gen_conc_arf_reg_slc2;
    gen_conc_arf_reg_slc3 : FOR i IN 0 TO NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(2)-1 GENERATE
        ARF_Reg_Slice_3_RRF_Bank((SIZE_NUM_ENTRIES_ARF*(i+1))-1 DOWNTO (SIZE_NUM_ENTRIES_ARF*i)) <= 
            REGISTERS_SLICE_3_RRF_VECT(i);
    END GENERATE gen_conc_arf_reg_slc3;
    
    -- Generate the RRF Busy slices
    gen_rrf_busy_slc1 : FOR i IN 0 TO NUM_ENTRIES_SLICE_1_RRF-1 GENERATE
        RRF_Busy_Vect_Slice_1_Bank(i) <= 
            RRF(OFFSET_EVERY_SLICE_RRF_VECT(0) + i).Is_Busy;
    END GENERATE gen_rrf_busy_slc1;
    gen_rrf_busy_slc2 : FOR i IN 0 TO NUM_ENTRIES_SLICE_2_RRF-1 GENERATE
        RRF_Busy_Vect_Slice_2_Bank(i) <= 
            RRF(OFFSET_EVERY_SLICE_RRF_VECT(1) + i).Is_Busy;
    END GENERATE gen_rrf_busy_slc2;
    gen_rrf_busy_slc3 : FOR i IN 0 TO NUM_ENTRIES_SLICE_3_RRF-1 GENERATE
        RRF_Busy_Vect_Slice_3_Bank(i) <= 
            RRF(OFFSET_EVERY_SLICE_RRF_VECT(2) + i).Is_Busy;
    END GENERATE gen_rrf_busy_slc3;



    RRU_RRF_FTF_S1 : RegisterRenamingUnit_RRF_TagFinder
    GENERIC MAP(
        NUM_RRF_REGS_SLICE          => NUM_ENTRIES_EVERY_SLICE_RRF_VECT(0),
        NUM_ARF_REGS_ASSOCIATED     => NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(0),
        OFFSET_RRF_ENTRY            => OFFSET_EVERY_SLICE_RRF_VECT(0)
    )
    PORT MAP(
        RD_Inst_Vect                => RD_Inst_Conc,
        ARF_Slice_Regs_Vect         => ARF_Reg_Slice_1_RRF_Bank,
        RRF_Slice_Busy_Vect         => RRF_Busy_Vect_Slice_1_Bank,

        RRF_Free_Tags_Valid         => RRF_Chosen_Tags_Ctrl_Bank(0),
        RRF_Free_Tags_Vect          => RRF_Chosen_Free_Tags_Bank(0)
    );

    RRU_RRF_FTF_S2 : RegisterRenamingUnit_RRF_TagFinder
    GENERIC MAP(
        NUM_RRF_REGS_SLICE          => NUM_ENTRIES_EVERY_SLICE_RRF_VECT(1),
        NUM_ARF_REGS_ASSOCIATED     => NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(1),
        OFFSET_RRF_ENTRY            => OFFSET_EVERY_SLICE_RRF_VECT(1)
    )
    PORT MAP(
        RD_Inst_Vect                => RD_Inst_Conc,
        ARF_Slice_Regs_Vect         => ARF_Reg_Slice_2_RRF_Bank,
        RRF_Slice_Busy_Vect         => RRF_Busy_Vect_Slice_2_Bank,

        RRF_Free_Tags_Valid         => RRF_Chosen_Tags_Ctrl_Bank(1),
        RRF_Free_Tags_Vect          => RRF_Chosen_Free_Tags_Bank(1)
    );

    RRU_RRF_FTF_S3 : RegisterRenamingUnit_RRF_TagFinder
    GENERIC MAP(
        NUM_RRF_REGS_SLICE          => NUM_ENTRIES_EVERY_SLICE_RRF_VECT(2),
        NUM_ARF_REGS_ASSOCIATED     => NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(2),
        OFFSET_RRF_ENTRY            => OFFSET_EVERY_SLICE_RRF_VECT(2)
    )
    PORT MAP(
        RD_Inst_Vect                => RD_Inst_Conc,
        ARF_Slice_Regs_Vect         => ARF_Reg_Slice_3_RRF_Bank,
        RRF_Slice_Busy_Vect         => RRF_Busy_Vect_Slice_3_Bank,

        RRF_Free_Tags_Valid         => RRF_Chosen_Tags_Ctrl_Bank(2),
        RRF_Free_Tags_Vect          => RRF_Chosen_Free_Tags_Bank(2)
    );


    -- CONCATENATING ON THE POS X ALL THE FREE TAGS ON THE POS X GIVEN BY TAG FINDERS
    conc_free_tags1 : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        conc_free_tags2 : FOR j IN 0 TO NUM_SLICES_RRF-1 GENERATE
            RRF_Chosen_Free_Tags_Conc_Bank(i)(
                (SIZE_NUM_ENTRIES_RRF*(j+1))-1
                DOWNTO
                (SIZE_NUM_ENTRIES_RRF*j)
            ) <= RRF_Chosen_Free_Tags_Bank(j)(i);
        END GENERATE conc_free_tags2;
    END GENERATE conc_free_tags1;

    conc_free_tags_ctrl : FOR j IN 0 TO NUM_SLICES_RRF-1 GENERATE
        RRF_Chosen_Tags_Ctrl_Conc_Bank(
            (NUM_INSTRUCTIONS_OOP*(j+1))-1
            DOWNTO
            (NUM_INSTRUCTIONS_OOP*j)
        ) <= RRF_Chosen_Tags_Ctrl_Bank(j);
    END GENERATE conc_free_tags_ctrl;


    --
    chosen_free_tags_inst : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        orred : OR_Reducer
        GENERIC MAP(
            NUM_ELEMENTS_ARRAY  => num_slices_rrf,
            ELEMENT_DATA_WIDTH  => SIZE_NUM_ENTRIES_RRF
        )
        PORT MAP(
            Vect                => RRF_Chosen_Free_Tags_Conc_Bank(i),
            Bitmask             => RRF_Chosen_Free_Tags_Vect(i)
        );
    END GENERATE chosen_free_tags_inst;

    chosen_free_tags_ctrl : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => num_slices_rrf,
        ELEMENT_DATA_WIDTH  => num_instructions_oop
    )
    PORT MAP(
        Vect                => RRF_Chosen_Tags_Ctrl_Conc_Bank,
        Bitmask             => RRF_Chosen_Tags_Ctrl_Vect
    );


    --
    RRF_Free_Tags       <= RRF_Chosen_Free_Tags_Vect;
    RRF_Free_Tags_Ctrl  <= RRF_Chosen_Tags_Ctrl_Vect;
    --------------------------------------------------------------------------------------------------


    Build_Renamed_Tags_Info : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Inst_Renamed_Tags(i).Is_Valid <= ARF_Renaming_Info(i).Is_Valid;
        Inst_Renamed_Tags(i).RRF_Tag_Used <= ARF_Renaming_Info(i).RRF_Tag_Used;

        Available_RRF_Slices_Flags(i) <= RRF_Chosen_Tags_Ctrl_Vect(i);
    END GENERATE Build_Renamed_Tags_Info;














    Build_RRF_Info : FOR i IN 0 TO NUM_ENTRIES_RRF-1 GENERATE
        RRF_Register_Data_Vect(i) <= RRF(i).Register_Data;
        RRF_Is_Ready_Vect(i) <= RRF(i).Is_Ready;
        RRF_Is_Busy_Vect(i) <= RRF(i).Is_Busy;
    END GENERATE Build_RRF_Info;

    Operand_Searchers : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RS1_Searcher : RegisterRenamingUnit_RRF_OperandDataSelector
        PORT MAP(
            Operand_Tag             => ARF_Operands_Info(i).Data_S,
            RRF_Register_Data_Vect  => RRF_Register_Data_Vect,
            RRF_Is_Ready_Vect       => RRF_Is_Ready_Vect,
            RRF_Is_Busy_Vect        => RRF_Is_Busy_Vect,

            Operand_Data            => RS1_Data(i),
            Operand_Is_Ready        => RS1_Is_Ready(i),
            Operand_Is_Busy         => RS1_Is_Busy(i)
        );

        RS2_Searcher : RegisterRenamingUnit_RRF_OperandDataSelector
        PORT MAP(
            Operand_Tag             => ARF_Operands_Info(i).Data_T,
            RRF_Register_Data_Vect  => RRF_Register_Data_Vect,
            RRF_Is_Ready_Vect       => RRF_Is_Ready_Vect,
            RRF_Is_Busy_Vect        => RRF_Is_Busy_Vect,

            Operand_Data            => RS2_Data(i),
            Operand_Is_Ready        => RS2_Is_Ready(i),
            Operand_Is_Busy         => RS2_Is_Busy(i)
        );
    END GENERATE Operand_Searchers;

    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RRF_Operands_Info(i).Data_S <=
            (RS1_Data(i)) WHEN (
                ARF_Operands_Ctrl(i).Is_Data_S_Ready = '0' 
                AND 
                RS1_Is_Ready(i) = '1'
            ) ELSE

            ARF_Operands_Info(i).Data_S;

        RRF_Operands_Ctrl(i).Is_Data_S_Ready <=
            '1' WHEN (
                ARF_Operands_Ctrl(i).Is_Data_S_Ready = '1'
                OR
                RS1_Is_Ready(i) = '1'
            ) ELSE

            '0';


        RRF_Operands_Info(i).Data_T <=
            (RS2_Data(i)) WHEN (
                ARF_Operands_Ctrl(i).Is_Data_T_Ready = '0' 
                AND 
                RS2_Is_Ready(i) = '1'
            ) ELSE

            ARF_Operands_Info(i).Data_T;

        RRF_Operands_Ctrl(i).Is_Data_T_Ready <=
            '1' WHEN (
                ARF_Operands_Ctrl(i).Is_Data_T_Ready = '1'
                OR
                RS2_Is_Ready(i) = '1'
            ) ELSE

            '0';
    END GENERATE genout;




END ARCHITECTURE behavioral;