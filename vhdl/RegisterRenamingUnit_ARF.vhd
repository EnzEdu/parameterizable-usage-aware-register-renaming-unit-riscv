LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_ARF IS
    PORT(
        Clock                   :  IN STD_LOGIC;
        Reset                   :  IN STD_LOGIC;

        -- RRU
        Inst_Registers_Tags     :  IN INST_OPERANDS_INFO_BANK;
        Inst_Registers_Ctrl     :  IN INST_OPERANDS_CTRL_BANK;
        RBU_Renamed_Info        : OUT RBU_COMMIT_BANK;

        -- RRF
        RRF_Free_Tags           :  IN RRF_TAGS_VECT;
        RRF_Free_Tags_Ctrl      :  IN INSTRUCTIONS_VALID_FLAGS;
        RBU_Tags_Bus            :  IN RBU_COMMIT_BANK;
        RBU_Register_Data_Bus   :  IN RRF_REGISTER_DATA_VECT;

        ARF_RD_Inst_Vect        : OUT ARF_TAGS_VECT;
        ARF_Renaming_Info       : OUT ARF_RENAME_BANK;
        Operands_Info_Out       : OUT OPERAND_INFO_BANK;
        Operands_Ctrl_Out       : OUT OPERAND_CTRL_BANK
    );
END ENTITY RegisterRenamingUnit_ARF;

ARCHITECTURE behavioral OF RegisterRenamingUnit_ARF IS
    SIGNAL ARF                      : BANKREG_ARF                   := (OTHERS => RRU_ARF_REGISTER_INIT);

    SIGNAL RS1_Tags : ARF_TAGS_VECT := (OTHERS => ARF_REGISTER_TAG_INIT);
    SIGNAL RS2_Tags : ARF_TAGS_VECT := (OTHERS => ARF_REGISTER_TAG_INIT);
    SIGNAL RS1_Ctrl : INSTRUCTIONS_VALID_FLAGS := (OTHERS => '0');
    SIGNAL RS2_Ctrl : INSTRUCTIONS_VALID_FLAGS := (OTHERS => '0');
    SIGNAL Imm_Data             : PROCESSOR_REGISTER_DATA_VECT  := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL Imm_Ctrl             : INSTRUCTIONS_VALID_FLAGS      := INSTRUCTIONS_VALID_FLAGS_INIT;

    --
    COMPONENT RegisterRenamingUnit_ARF_PriorityEncoder IS
        PORT(
            RD_Tags                     :  IN ARF_TAGS_VECT;
            RD_Tags_Ctrl                :  IN INSTRUCTIONS_VALID_FLAGS;

            RRF_Free_Tags               :  IN RRF_TAGS_VECT;
            RRF_Free_Tags_Ctrl          :  IN INSTRUCTIONS_VALID_FLAGS;

            RRF_Chosen_Tags_Ctrl        : OUT INSTRUCTIONS_VALID_FLAGS
        );
    END COMPONENT RegisterRenamingUnit_ARF_PriorityEncoder;

    SIGNAL PE_RD_Tags                   : ARF_TAGS_VECT                 := (OTHERS => ARF_REGISTER_TAG_INIT);
    SIGNAL PE_RD_Tags_Ctrl              : INSTRUCTIONS_VALID_FLAGS      := (OTHERS => '0');
    SIGNAL RRF_Chosen_Free_Tags_Vect    : RRF_TAGS_VECT                 := (OTHERS => SLICE_TAG_RRF_INIT);
    SIGNAL RRF_Chosen_Tags_Ctrl_Vect    : INSTRUCTIONS_VALID_FLAGS      := (OTHERS => '0');
    SIGNAL PE_Chosen_Tags_Ctrl          : INSTRUCTIONS_VALID_FLAGS      := (OTHERS => '0');
    --



    --
    COMPONENT RegisterRenamingUnit_ARF_DataValidityChecker IS
        PORT(
            --
            RBU_Tags_Bus                    :  IN RBU_COMMIT_BANK;
        
            RBU_Chosen_Register_Data_Ctrl   : OUT INSTRUCTIONS_VALID_FLAGS
        );
    END COMPONENT RegisterRenamingUnit_ARF_DataValidityChecker;

    SIGNAL DVC_RBU_Tags : RBU_COMMIT_BANK := (OTHERS => RBU_COMMIT_REC_INIT);
    SIGNAL DVC_Chosen_Register_Data_Ctrl : INSTRUCTIONS_VALID_FLAGS := (OTHERS => '0');
    --







    SUBTYPE     MASK_ARF_REGISTER_DATA              IS STD_LOGIC_VECTOR((NUM_ENTRIES_ARF*REGISTER_DATA_WIDTH)-1 DOWNTO 0);
    SUBTYPE     MASK_ARF_RENAME_TAG                 IS STD_LOGIC_VECTOR((NUM_ENTRIES_ARF*SIZE_NUM_ENTRIES_RRF)-1 DOWNTO 0);
    SUBTYPE     MASK_ARF_ENTRIES_RENAMED            IS MASK_ARF_BIT;
    SUBTYPE     MASK_ARF_ENTRIES_FREED              IS MASK_ARF_BIT;
    SUBTYPE     MASK_ARF_ENTRIES_COMPLETED          IS MASK_ARF_BIT;
    SUBTYPE     MASK_RRF_ENTRIES_COMPLETED          IS MASK_RRF_BIT;

    CONSTANT    MASK_ARF_REGISTER_DATA_INIT         : MASK_ARF_REGISTER_DATA                    := (OTHERS => '0');
    CONSTANT    MASK_ARF_RENAME_TAG_INIT            : MASK_ARF_RENAME_TAG                       := (OTHERS => '0');
    CONSTANT    MASK_ARF_ENTRIES_RENAMED_INIT       : MASK_ARF_ENTRIES_RENAMED                  := (OTHERS => '0');
    CONSTANT    MASK_ARF_ENTRIES_FREED_INIT         : MASK_ARF_ENTRIES_FREED                    := (OTHERS => '0');
    CONSTANT    MASK_ARF_ENTRIES_COMPLETED_INIT     : MASK_ARF_ENTRIES_COMPLETED                := (OTHERS => '0');
    CONSTANT    MASK_RRF_ENTRIES_COMPLETED_INIT     : MASK_RRF_ENTRIES_COMPLETED                := (OTHERS => '0');

    TYPE        MASK_ARF_REGISTER_DATA_VECT         IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)       OF MASK_ARF_REGISTER_DATA;
    TYPE        MASK_ARF_RENAME_TAG_VECT            IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)       OF MASK_ARF_RENAME_TAG;
    TYPE        MASK_ARF_ENTRIES_RENAMED_VECT       IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)       OF MASK_ARF_ENTRIES_RENAMED;
    TYPE        MASK_ARF_ENTRIES_FREED_VECT         IS ARRAY(0 TO NUM_ENTRIES_ARF-1)            OF MASK_ARF_ENTRIES_FREED;
    TYPE        MASK_ARF_ENTRIES_COMPLETED_VECT     IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)       OF MASK_ARF_ENTRIES_COMPLETED;
    TYPE        MASK_RRF_ENTRIES_COMPLETED_VECT     IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1)       OF MASK_RRF_ENTRIES_COMPLETED;

    SIGNAL      Bank_Mask_ARF_Register_Data         : MASK_ARF_REGISTER_DATA_VECT               := (OTHERS => MASK_ARF_REGISTER_DATA_INIT);
    SIGNAL      Bank_Mask_ARF_Rename_Tag            : MASK_ARF_RENAME_TAG_VECT                  := (OTHERS => MASK_ARF_RENAME_TAG_INIT);
    SIGNAL      Bank_Mask_ARF_Entries_Renamed       : MASK_ARF_ENTRIES_RENAMED_VECT             := (OTHERS => MASK_ARF_ENTRIES_RENAMED_INIT);
    SIGNAL      Bank_Mask_ARF_Entries_Freed         : MASK_ARF_ENTRIES_FREED_VECT               := (OTHERS => MASK_ARF_ENTRIES_FREED_INIT);
    SIGNAL      Bank_Mask_ARF_Entries_Completed     : MASK_ARF_ENTRIES_COMPLETED_VECT           := (OTHERS => MASK_ARF_ENTRIES_COMPLETED_INIT);
    SIGNAL      Bank_Mask_RRF_Entries_Completed     : MASK_RRF_ENTRIES_COMPLETED_VECT           := (OTHERS => MASK_RRF_ENTRIES_COMPLETED_INIT);

    SIGNAL      Bus_Mask_ARF_Register_Data          : MASK_ARF_REGISTER_DATA                    := MASK_ARF_REGISTER_DATA_INIT;
    SIGNAL      Bus_Mask_ARF_Rename_Tag             : MASK_ARF_RENAME_TAG                       := MASK_ARF_RENAME_TAG_INIT;
    SIGNAL      Bus_Mask_ARF_Entries_Renamed        : MASK_ARF_ENTRIES_RENAMED                  := MASK_ARF_ENTRIES_RENAMED_INIT;
    SIGNAL      Bus_Mask_ARF_Entries_Freed          : MASK_ARF_ENTRIES_FREED                    := MASK_ARF_ENTRIES_FREED_INIT;
    SIGNAL      Bus_Mask_ARF_Entries_Completed      : MASK_ARF_ENTRIES_COMPLETED                := MASK_ARF_ENTRIES_COMPLETED_INIT;
    SIGNAL      Bus_Mask_RRF_Entries_Completed      : MASK_RRF_ENTRIES_COMPLETED                := MASK_RRF_ENTRIES_COMPLETED_INIT;



    CONSTANT    SIZE_MASK_ARF_REGISTER_DATA         : INTEGER       := MASK_ARF_REGISTER_DATA'LENGTH * NUM_INSTRUCTIONS_OOP;
    CONSTANT    SIZE_MASK_ARF_RENAME_TAG            : INTEGER       := MASK_ARF_RENAME_TAG'LENGTH * NUM_INSTRUCTIONS_OOP;
    CONSTANT    SIZE_MASK_ARF_ENTRIES_RENAMED       : INTEGER       := NUM_ENTRIES_ARF * NUM_INSTRUCTIONS_OOP;
    CONSTANT    SIZE_MASK_ARF_ENTRIES_FREED         : INTEGER       := NUM_ENTRIES_ARF * NUM_ENTRIES_ARF;
    CONSTANT    SIZE_MASK_ARF_ENTRIES_COMPLETED     : INTEGER       := NUM_ENTRIES_ARF * NUM_INSTRUCTIONS_OOP;
    CONSTANT    SIZE_MASK_RRF_ENTRIES_COMPLETED     : INTEGER       := NUM_ENTRIES_RRF * NUM_INSTRUCTIONS_OOP;

    SIGNAL      Conc_Mask_ARF_Register_Data         : STD_LOGIC_VECTOR(SIZE_MASK_ARF_REGISTER_DATA-1 DOWNTO 0)       := (OTHERS => '0');
    SIGNAL      Conc_Mask_ARF_Rename_Tag            : STD_LOGIC_VECTOR(SIZE_MASK_ARF_RENAME_TAG-1 DOWNTO 0)          := (OTHERS => '0');
    SIGNAL      Conc_Mask_ARF_Entries_Renamed       : STD_LOGIC_VECTOR(SIZE_MASK_ARF_ENTRIES_RENAMED-1 DOWNTO 0)     := (OTHERS => '0');
    SIGNAL      Conc_Mask_ARF_Entries_Freed         : STD_LOGIC_VECTOR(SIZE_MASK_ARF_ENTRIES_FREED-1 DOWNTO 0)       := (OTHERS => '0');
    SIGNAL      Conc_Mask_ARF_Entries_Completed     : STD_LOGIC_VECTOR(SIZE_MASK_ARF_ENTRIES_COMPLETED-1 DOWNTO 0)   := (OTHERS => '0');
    SIGNAL      Conc_Mask_RRF_Entries_Completed     : STD_LOGIC_VECTOR(SIZE_MASK_RRF_ENTRIES_COMPLETED-1 DOWNTO 0)   := (OTHERS => '0');




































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

    SIGNAL      Conc_ARF_Entries_Rename_Tag_Updated : STD_LOGIC_VECTOR((2*NUM_ENTRIES_ARF)-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL      Bus_ARF_Entries_Rename_Tag_Updated : MASK_ARF_BIT := (OTHERS => '0');











    COMPONENT RegisterRenamingUnit_ARF_RenamedDataSelector IS
        PORT(
            --
            ARF_Register_Data       :  IN ARF_REG_DATA_BANK;
            Inst_RD_Tags            :  IN ARF_TAGS_VECT;
            
            RBU_Commit_Data         : OUT ARF_RENAMED_REG_DATA_BANK
        );
    END COMPONENT RegisterRenamingUnit_ARF_RenamedDataSelector;

    SIGNAL ARF_Reg_Data : ARF_REG_DATA_BANK := (OTHERS => (OTHERS => '0'));
    SIGNAL RBU_Commit_Data : ARF_RENAMED_REG_DATA_BANK := (OTHERS => (OTHERS => '0'));




    COMPONENT RegisterRenamingUnit_ARF_OperandDataSelector IS
    PORT(
        --
        Operand_Tag             :  IN ARF_REGISTER_TAG;
        ARF_Register_Data_Vect  :  IN ARF_REG_DATA_BANK;
        ARF_Is_Renamed_Vect     :  IN MASK_ARF_BIT;
        ARF_Rename_Tag_Vect     :  IN ARF_RENAME_TAG_BANK;
        
        Operand_Data            : OUT PROCESSOR_REGISTER_DATA;
        Operand_Is_Renamed      : OUT STD_LOGIC;
        Operand_Rename_Tag      : OUT RRF_REGISTER_TAG
    );
    END COMPONENT RegisterRenamingUnit_ARF_OperandDataSelector;

    SIGNAL ARF_Is_Renamed_Vect  : MASK_ARF_BIT                  := (OTHERS => '0');
    SIGNAL ARF_Rename_Tag_Vect  : ARF_RENAME_TAG_BANK           := (OTHERS => RRF_REGISTER_TAG_INIT);

    SIGNAL RS1_Data             : ARF_RENAMED_REG_DATA_BANK     := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL RS1_Is_Renamed       : INST_FLAG_VECT                := (OTHERS => '0');
    SIGNAL RS1_Rename_Tag       : ARF_OPERAND_RENAME_TAG_VECT   := (OTHERS => RRF_REGISTER_TAG_INIT);

    SIGNAL RS2_Data             : ARF_RENAMED_REG_DATA_BANK     := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL RS2_Is_Renamed       : INST_FLAG_VECT                := (OTHERS => '0');
    SIGNAL RS2_Rename_Tag       : ARF_OPERAND_RENAME_TAG_VECT   := (OTHERS => RRF_REGISTER_TAG_INIT);

BEGIN


    --
    Gen_Store_Inst_Info : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        PE_RD_Tags(i)       <= Inst_Registers_Tags(i).RD_Tag;
        PE_RD_Tags_Ctrl(i)  <= Inst_Registers_Ctrl(i).Is_RD_Ready;

        RS1_Tags(i)         <= Inst_Registers_Tags(i).RS1_Tag;
        RS1_Ctrl(i)         <= Inst_Registers_Ctrl(i).Is_RS1_Ready;

        RS2_Tags(i)         <= Inst_Registers_Tags(i).RS2_Tag;
        RS2_Ctrl(i)         <= Inst_Registers_Ctrl(i).Is_RS2_Ready;

        Imm_Data(i)         <= Inst_Registers_Tags(i).Immediate;
        Imm_Ctrl(i)         <= Inst_Registers_Ctrl(i).Is_Immediate_Ready;
    END GENERATE Gen_Store_Inst_Info;

    ARF_RD_Inst_Vect <= PE_RD_Tags;
    DVC_RBU_Tags <= RBU_Tags_Bus;
    RRF_Chosen_Free_Tags_Vect <= RRF_Free_Tags;
    RRF_Chosen_Tags_Ctrl_Vect <= RRF_Free_Tags_Ctrl;





    --------------------------------------------------------------------------------------------------
    ---------------------------- ARF COMPLETED ENTRIES IDENTIFICATION BLOCK --------------------------
    -- Set the bus responsible for identifying the ARF entries being completed, utilizing
    -- the ARF tags received from RBU.
    -- When the X bit on the bus is set, the ARF(X) entry is being completed.


    Gen_Store_ARF_Completed_Entries_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Bank_Mask_ARF_Entries_Completed(i) <= 
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_ARF),
                    to_integer(unsigned(RBU_Tags_Bus(i).ARF_Tag))
                )
            ) WHEN (RBU_Tags_Bus(i).Is_Valid = '1') ELSE

            (OTHERS => '0');
    END GENERATE Gen_Store_ARF_Completed_Entries_Masks;

    Gen_Chain_ARF_Completed_Entries_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Conc_Mask_ARF_Entries_Completed(
            (MASK_ARF_ENTRIES_COMPLETED'LENGTH*(i+1))-1
            DOWNTO 
            (MASK_ARF_ENTRIES_COMPLETED'LENGTH*i)
        ) <= Bank_Mask_ARF_Entries_Completed(i);
    END GENERATE Gen_Chain_ARF_Completed_Entries_Masks;

    ORR_Reduce_ARF_Completed_Entries_Masks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => MASK_ARF_ENTRIES_COMPLETED'LENGTH
    )
    PORT MAP(
        Vect                => Conc_Mask_ARF_Entries_Completed,
        Bitmask             => Bus_Mask_ARF_Entries_Completed
    );
    ---------------------------- ARF COMPLETED ENTRIES IDENTIFICATION BLOCK --------------------------
    --------------------------------------------------------------------------------------------------





    --------------------------------------------------------------------------------------------------
    ---------------------------- ARF RENAMED ENTRIES IDENTIFICATION BLOCK ----------------------------
    -- This block is responsible for the identification of ARF entries being renamed on this cycle.
    --
    -- First, it calls the PriorityEncoder to determine renaming operations are valid, based on the
    -- RD registers being used and the RRF free tags being provided, and returns a mask of flags. 
    -- The result is then used as reference to create the bus.
    --
    -- When x bit on the bus is set, the ARF(x) entry is being renamed.


    -- PE instantiation
    -- Solves problem of multiple renames to same register at the same cycle
    RRU_ARF_PE : RegisterRenamingUnit_ARF_PriorityEncoder
    PORT MAP(
        RD_Tags                 => PE_RD_Tags,
        RD_Tags_Ctrl            => PE_RD_Tags_Ctrl,

        RRF_Free_Tags           => RRF_Chosen_Free_Tags_Vect,
        RRF_Free_Tags_Ctrl      => RRF_Chosen_Tags_Ctrl_Vect,

        RRF_Chosen_Tags_Ctrl    => PE_Chosen_Tags_Ctrl
    );


    -- Creating the bus
    Gen_Store_ARF_Renamed_Entries_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Bank_Mask_ARF_Entries_Renamed(i) <=
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_ARF), 
                    to_integer(unsigned(PE_RD_Tags(i)))
                )
            ) WHEN (PE_Chosen_Tags_Ctrl(i) = '1') ELSE
            
            (OTHERS => '0');
    END GENERATE Gen_Store_ARF_Renamed_Entries_Masks;

    Gen_Chain_ARF_Renamed_Entries_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Conc_Mask_ARF_Entries_Renamed(
            (NUM_ENTRIES_ARF*(i+1))-1
            DOWNTO 
            (NUM_ENTRIES_ARF*i)
        ) <= Bank_Mask_ARF_Entries_Renamed(i);
    END GENERATE Gen_Chain_ARF_Renamed_Entries_Masks;

    ORR_Reduce_ARF_Renamed_Entries_Masks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => MASK_ARF_ENTRIES_RENAMED'LENGTH
    )
    PORT MAP(
        Vect                => Conc_Mask_ARF_Entries_Renamed,
        Bitmask             => Bus_Mask_ARF_Entries_Renamed
    );
    ---------------------------- ARF RENAMED ENTRIES IDENTIFICATION BLOCK ----------------------------
    --------------------------------------------------------------------------------------------------





    --------------------------------------------------------------------------------------------------
    ----------------------------- ARF FREED ENTRIES IDENTIFICATION BLOCK -----------------------------
    --
    -- CREATE RBU COMPLETED TAGS BITMASK
    Gen_Store_RRF_Completed_Entries_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Bank_Mask_RRF_Entries_Completed(i) <=
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_RRF), 
                    to_integer(unsigned(RBU_Tags_Bus(i).RRF_Tag))
                )
            ) 
                WHEN (RBU_Tags_Bus(i).Is_Valid = '1') ELSE
            
            (OTHERS => '0');
    END GENERATE Gen_Store_RRF_Completed_Entries_Masks;

    Gen_Chain_RRF_Completed_Entries_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Conc_Mask_RRF_Entries_Completed(
            (NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO 
            (NUM_ENTRIES_RRF*i)
        ) <= Bank_Mask_RRF_Entries_Completed(i);
    END GENERATE Gen_Chain_RRF_Completed_Entries_Masks;

    ORR_Reduce_RRF_Completed_Entries_Masks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => MASK_RRF_ENTRIES_COMPLETED'LENGTH
    )
    PORT MAP(
        Vect                => Conc_Mask_RRF_Entries_Completed,
        Bitmask             => Bus_Mask_RRF_Entries_Completed
    );

    -- CREATE ARF UPDATED TAGS BITMASK BY CHECKING IF
    -- RRF_Rename_Tag IS BEING COMPLETED THIS CYCLE
    -- (RBU_Complete_RRF_Tags_Bus(RRF_Rename_Tag) = 1) 
    Gen_Store_ARF_Freed_Entries_Masks : FOR i IN 0 TO NUM_ENTRIES_ARF-1 GENERATE
        Bank_Mask_ARF_Entries_Freed(i) <= 
            std_logic_vector(
                shift_left(
                    unsigned(One_32b_ARF), 
                    i
                )
            ) 
                WHEN Bus_Mask_RRF_Entries_Completed(to_integer(unsigned(ARF(i).RRF_Rename_Tag))) = '1' ELSE
            
            (OTHERS => '0');
    END GENERATE Gen_Store_ARF_Freed_Entries_Masks;

    Gen_Chain_ARF_Freed_Entries_Masks : FOR i IN 0 TO NUM_ENTRIES_ARF-1 GENERATE
        Conc_Mask_ARF_Entries_Freed(
            (NUM_ENTRIES_ARF*(i+1))-1
            DOWNTO 
            (NUM_ENTRIES_ARF*i)
        ) <= Bank_Mask_ARF_Entries_Freed(i);
    END GENERATE Gen_Chain_ARF_Freed_Entries_Masks;

    ORR_Reduce_ARF_Freed_Entries_Masks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_ENTRIES_ARF,
        ELEMENT_DATA_WIDTH  => MASK_ARF_ENTRIES_FREED'LENGTH
    )
    PORT MAP(
        Vect                => Conc_Mask_ARF_Entries_Freed,
        Bitmask             => Bus_Mask_ARF_Entries_Freed -- WHICH ARF ENTRIES ARE BEING COMPLETED
    );




    --------------------------------------------------------------------------------------------------
    --------------------------------------------------------------------------------------------------
    Conc_ARF_Entries_Rename_Tag_Updated <= Bus_Mask_ARF_Entries_Renamed & Bus_Mask_ARF_Entries_Freed;

    Reduction_Updated_Is_Renamed : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => 2,
        ELEMENT_DATA_WIDTH  => NUM_ENTRIES_ARF
    )
    PORT MAP(
        Vect                => Conc_ARF_Entries_Rename_Tag_Updated,
        Bitmask             => Bus_ARF_Entries_Rename_Tag_Updated
    );
    --------------------------------------------------------------------------------------------------





    --------------------------------------------------------------------------------------------------
    --------------------------------- REGISTER DATA MASK DEFINITION BLOCK ----------------------------
    -- Set the bus responsible for updating the Register_Data field on every ARF field, utilizing the
    -- writing data received from RBU.
    --
    -- First, it calls DVC to determine the most recent writing operations of the registers receiving
    -- commits from the RBU. The result is used as reference to store the masks of the valid 
    -- Register_Data.


    -- DVC instantiation
    RRU_ARF_DVC : RegisterRenamingUnit_ARF_DataValidityChecker
    PORT MAP(
        RBU_Tags_Bus                    => DVC_RBU_Tags,
        RBU_Chosen_Register_Data_Ctrl   => DVC_Chosen_Register_Data_Ctrl
    );


    -- Creating the bus
    Gen_Store_ARF_Completed_Data_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Bank_Mask_ARF_Register_Data(i) <= 
            std_logic_vector(
                shift_left(
                    resize(
                        unsigned(RBU_Register_Data_Bus(i)),
                        REGISTER_DATA_WIDTH*NUM_ENTRIES_ARF
                    ),
                    REGISTER_DATA_WIDTH*to_integer(unsigned(RBU_Tags_Bus(i).ARF_Tag))
                )
            ) WHEN DVC_Chosen_Register_Data_Ctrl(i) = '1' ELSE

            (OTHERS => '0');
    END GENERATE Gen_Store_ARF_Completed_Data_Masks;

    Gen_Chain_ARF_Completed_Data_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Conc_Mask_ARF_Register_Data(
            (MASK_ARF_REGISTER_DATA'LENGTH*(i+1))-1
            DOWNTO 
            (MASK_ARF_REGISTER_DATA'LENGTH*i)
        ) <= Bank_Mask_ARF_Register_Data(i);
    END GENERATE Gen_Chain_ARF_Completed_Data_Masks;

    ORR_Reduce_ARF_Completed_Data_Masks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => MASK_ARF_REGISTER_DATA'LENGTH
    )
    PORT MAP(
        Vect                => Conc_Mask_ARF_Register_Data,
        Bitmask             => Bus_Mask_ARF_Register_Data
    );
    --------------------------------- REGISTER DATA MASK DEFINITION BLOCK ----------------------------
    --------------------------------------------------------------------------------------------------





    --------------------------------------------------------------------------------------------------
    ---------------------------------- RENAME TAG MASK DEFINITION BLOCK ------------------------------
    --
    Generation_Entry_Register_Tag_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Bank_Mask_ARF_Rename_Tag(i) <= 
            std_logic_vector(
                shift_left(
                    resize(
                        unsigned(RRF_Chosen_Free_Tags_Vect(i)), 
                        NUM_ENTRIES_ARF*SIZE_NUM_ENTRIES_RRF
                    ), 
                    SIZE_NUM_ENTRIES_RRF*to_integer(unsigned(PE_RD_Tags(i)))
                )
            ) WHEN (PE_Chosen_Tags_Ctrl(i) = '1') ELSE
            
            (OTHERS => '0');
    END GENERATE Generation_Entry_Register_Tag_Masks;


    Concatenation_Entry_Register_Tag_Masks : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Conc_Mask_ARF_Rename_Tag(
            (NUM_ENTRIES_ARF*SIZE_NUM_ENTRIES_RRF*(i+1))-1
            DOWNTO 
            (NUM_ENTRIES_ARF*SIZE_NUM_ENTRIES_RRF*i)
        ) <= Bank_Mask_ARF_Rename_Tag(i);
    END GENERATE Concatenation_Entry_Register_Tag_Masks;


    Reduction_Entry_Register_Tag_Masks : OR_Reducer
    GENERIC MAP(
        NUM_ELEMENTS_ARRAY  => NUM_INSTRUCTIONS_OOP,
        ELEMENT_DATA_WIDTH  => MASK_ARF_RENAME_TAG'LENGTH
    )
    PORT MAP(
        Vect                => Conc_Mask_ARF_Rename_Tag,
        Bitmask             => Bus_Mask_ARF_Rename_Tag
    );
    ---------------------------------- RENAME TAG MASK DEFINITION BLOCK ------------------------------
    --------------------------------------------------------------------------------------------------





    Update_Register_File : FOR ind IN 0 TO NUM_ENTRIES_ARF-1 GENERATE
        PROCESS (Clock, Reset, ARF)
        BEGIN
            IF (Reset = '1') THEN
                ARF(ind).Register_Data  <= (OTHERS => '0');
                ARF(ind).Is_Renamed     <= '0';
                ARF(ind).RRF_Rename_Tag <= (OTHERS => '0');

            ELSIF (Rising_edge(Clock)) THEN

                IF (ARF(ind).Is_Renamed = '1' AND Bus_Mask_ARF_Entries_Completed(ind) = '1') THEN
                    ARF(ind).Register_Data <= 
                        Bus_Mask_ARF_Register_Data(
                            (REGISTER_DATA_WIDTH*(ind+1))-1
                            DOWNTO
                            (REGISTER_DATA_WIDTH*ind)
                        );
                ELSE
                    ARF(ind).Register_Data <= ARF(ind).Register_Data;
                END IF;
                

                IF (ARF(ind).Is_Renamed = '0') THEN
                    ARF(ind).Is_Renamed <= ARF(ind).Is_Renamed OR Bus_Mask_ARF_Entries_Renamed(ind);
                ELSE
                    ARF(ind).Is_Renamed <= ARF(ind).Is_Renamed XOR Bus_Mask_ARF_Entries_Freed(ind);
                END IF;


                IF (Bus_ARF_Entries_Rename_Tag_Updated(ind) = '1') THEN
                    ARF(ind).RRF_Rename_Tag <= Bus_Mask_ARF_Rename_Tag(
                        (SIZE_NUM_ENTRIES_RRF * (ind+1)) - 1 
                        DOWNTO
                        SIZE_NUM_ENTRIES_RRF * ind
                    );
                ELSE
                    ARF(ind).RRF_Rename_Tag <= ARF(ind).RRF_Rename_Tag;
                END IF;

            ELSE
                ARF(ind).Register_Data  <= ARF(ind).Register_Data;
                ARF(ind).Is_Renamed     <= ARF(ind).Is_Renamed;
                ARF(ind).RRF_Rename_Tag <= ARF(ind).RRF_Rename_Tag;
            END IF;
        END PROCESS;
    END GENERATE Update_Register_File;





    --
    Build_ARF_Info_Vect : FOR i IN 0 TO NUM_ENTRIES_ARF-1 GENERATE
        ARF_Reg_Data(i) <= ARF(i).Register_Data;
        ARF_Is_Renamed_Vect(i) <= ARF(i).Is_Renamed;
        ARF_Rename_Tag_Vect(i) <= ARF(i).RRF_Rename_Tag;
    END GENERATE Build_ARF_Info_Vect;





    --
    Build_RBU_Output : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Renamed_Info(i).Is_Valid <= RRF_Chosen_Tags_Ctrl_Vect(i) AND PE_Chosen_Tags_Ctrl(i);

        RBU_Renamed_Info(i).RRF_Tag <=
            RRF_Chosen_Free_Tags_Vect(i) WHEN (RRF_Chosen_Tags_Ctrl_Vect(i) = '1') ELSE
            (OTHERS => '0');

        RBU_Renamed_Info(i).ARF_Tag <=
            PE_RD_Tags(i) WHEN (PE_Chosen_Tags_Ctrl(i) = '1') ELSE
            (OTHERS => '0');
    END GENERATE Build_RBU_Output;

































    renameddataselector : RegisterRenamingUnit_ARF_RenamedDataSelector
    PORT MAP(
        ARF_Register_Data => ARF_Reg_Data,
        Inst_RD_Tags => PE_RD_Tags,

        RBU_Commit_Data => RBU_Commit_Data
    );


    Build_ARF_Renaming_Info : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        ARF_Renaming_Info(i).Is_Valid <= 
            '1' WHEN ((RRF_Chosen_Tags_Ctrl_Vect(i) AND PE_RD_Tags_Ctrl(i)) = '1') ELSE
            '0';

        ARF_Renaming_Info(i).RRF_Tag_Used <= 
            RRF_Free_Tags(i) WHEN ((RRF_Chosen_Tags_Ctrl_Vect(i) AND PE_RD_Tags_Ctrl(i)) = '1') ELSE
            (OTHERS => '0');

        ARF_Renaming_Info(i).ARF_Register_Data <= 
            RBU_Commit_Data(i)
                WHEN ((RRF_Chosen_Tags_Ctrl_Vect(i) AND PE_RD_Tags_Ctrl(i)) = '1') ELSE
            (OTHERS => '0');
    END GENERATE Build_ARF_Renaming_Info;




    Operand_Searchers : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RS1_Searcher : RegisterRenamingUnit_ARF_OperandDataSelector
        PORT MAP(
            Operand_Tag             => RS1_Tags(i),
            ARF_Register_Data_Vect  => ARF_Reg_Data,
            ARF_Is_Renamed_Vect     => ARF_Is_Renamed_Vect,
            ARF_Rename_Tag_Vect     => ARF_Rename_Tag_Vect,

            Operand_Data            => RS1_Data(i),
            Operand_Is_Renamed      => RS1_Is_Renamed(i),
            Operand_Rename_Tag      => RS1_Rename_Tag(i)
        );

        RS2_Searcher : RegisterRenamingUnit_ARF_OperandDataSelector
        PORT MAP(
            Operand_Tag             => RS2_Tags(i),
            ARF_Register_Data_Vect  => ARF_Reg_Data,
            ARF_Is_Renamed_Vect     => ARF_Is_Renamed_Vect,
            ARF_Rename_Tag_Vect     => ARF_Rename_Tag_Vect,

            Operand_Data            => RS2_Data(i),
            Operand_Is_Renamed      => RS2_Is_Renamed(i),
            Operand_Rename_Tag      => RS2_Rename_Tag(i)
        );
    END GENERATE Operand_Searchers;


    Build_Inst_Outputs : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Operands_Info_Out(i).Data_S <=
            (RS1_Data(i)) WHEN ((RS1_Ctrl(i) = '1') AND (RS1_Is_Renamed(i) = '0')) ELSE

            std_logic_vector(
                resize(
                    unsigned(RS1_Rename_Tag(i)),
                    REGISTER_DATA_WIDTH
                )
            ) WHEN ((RS1_Ctrl(i) = '1') AND (RS1_Is_Renamed(i) = '1')) ELSE
            
            (OTHERS => '0');

        Operands_Info_Out(i).Data_T <=
            (RS2_Data(i)) WHEN (RS2_Ctrl(i) = '1' AND RS2_Is_Renamed(i) = '0') ELSE
            (Imm_Data(i)) WHEN (RS2_Ctrl(i) = '1' AND Imm_Ctrl(i) = '1') ELSE

            std_logic_vector(
                resize(
                    unsigned(RS2_Rename_Tag(i)),
                    REGISTER_DATA_WIDTH
                )
            ) WHEN (RS2_Ctrl(i) = '1' AND RS2_Is_Renamed(i) = '1') ELSE
            
            (OTHERS => '0');
        
        Operands_Ctrl_Out(i).Is_Data_S_Ready <=
            '1' WHEN ((RS1_Ctrl(i) = '1') AND (RS1_Is_Renamed(i) = '0')) ELSE
            '0';

        Operands_Ctrl_Out(i).Is_Data_T_Ready <=
            '1' WHEN (RS2_Ctrl(i) = '1' AND (RS2_Is_Renamed(i) = '0' OR Imm_Ctrl(i) = '1')) ELSE
            '0';
    END GENERATE Build_Inst_Outputs;



END ARCHITECTURE behavioral;
-- fluxo feliz
-- (valido) renomear 1 reg
-- (valido) renomear 2 reg simultaneamente
-- (valido) renomear 3 reg simultaneamente
-- (valido) renomear 4 reg simultaneamente
-- (valido) commitar 1 reg
-- (valido) commitar 2 reg simultaneamente
-- (valido) commitar 3 reg simultaneamente
-- (valido) commitar 4 reg simultaneamente

-- fluxo feliz (observacoes)
-- (valido) renomear 1 reg ja renomeado e verificar rrf_rename_tag
-- (valido) renomear 2 reg ja renomeado e verificar rrf_rename_tag
-- (valido) renomear 3 reg ja renomeado e verificar rrf_rename_tag
-- (valido) renomear 4 reg ja renomeado e verificar rrf_rename_tag
-- (valido) commitar 1 reg com rrf_rename_tag diferente e verificar is_renamed
-- (valido) commitar 2 reg com rrf_rename_tag diferente e verificar is_renamed
-- (valido) commitar 3 reg com rrf_rename_tag diferente e verificar is_renamed
-- (valido) commitar 4 reg com rrf_rename_tag diferente e verificar is_renamed

-- fluxo de erro
-- (invalido) renomear 1 reg
-- (invalido) renomear 2 reg simultaneamente
-- (invalido) renomear 3 reg simultaneamente
-- (invalido) renomear 4 reg simultaneamente
-- (invalido) commitar 1 reg
-- (invalido) commitar 2 reg simultaneamente
-- (invalido) commitar 3 reg simultaneamente
-- (invalido) commitar 4 reg simultaneamente
-- (valido) commitar 1 reg nao renomeado
-- (valido) commitar 2 reg nao renomeado
-- (valido) commitar 3 reg nao renomeado
-- (valido) commitar 4 reg nao renomeado
-- testar flags de ausencia de rrf tags livres