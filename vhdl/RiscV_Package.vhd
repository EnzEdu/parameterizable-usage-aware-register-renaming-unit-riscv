LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE IEEE.MATH_REAL.ALL;

PACKAGE RiscV_Package IS

    --------------------------------------------------------------------------------------------------------
    --                                       PROCESSOR DEFINITIONS                                        --
    CONSTANT NUM_INSTRUCTIONS_OOP       : INTEGER                           := 4;
    CONSTANT REGISTER_DATA_WIDTH        : INTEGER                           := 32; -- NOT CHANGEABLE

    -- Dispatch
    CONSTANT NUM_ENTRIES_DISPATCH       : INTEGER                           := 20;

    -- Rename Register
    CONSTANT NUM_ENTRIES_ARF            : INTEGER                           := 32;
    CONSTANT NUM_ENTRIES_RRF            : INTEGER                           := 128; -- 128

    -- Reservation Station
    CONSTANT NUM_ENTRIES_RS             : INTEGER                           := 4;

    -- FUs
    TYPE FU_ENUM IS (INT_FU, MUL_FU, DIV_FU, BRA_FU, LOA_FU, STO_FU);

    CONSTANT NUM_ALU_INT                : INTEGER                           := 2;
    CONSTANT NUM_ALU_MUL                : INTEGER                           := 1;
    CONSTANT NUM_ALU_BRA                : INTEGER                           := 1;
    CONSTANT NUM_ALU_LOA                : INTEGER                           := 1;
    CONSTANT NUM_ALU_STO                : INTEGER                           := 1;
    CONSTANT NUM_TOTAL_FU               : INTEGER                           := (
        NUM_ALU_INT + NUM_ALU_MUL + NUM_ALU_BRA + NUM_ALU_LOA + NUM_ALU_STO
    );


    --                                       PROCESSOR DERIVATIVES                                        --
    -- Calculated constants
    CONSTANT SIZE_NUM_ENTRIES_DISPATCH  : NATURAL                           := integer(ceil(log2(real(NUM_ENTRIES_DISPATCH))));
    CONSTANT SIZE_NUM_ENTRIES_ARF       : NATURAL                           := integer(ceil(log2(real(NUM_ENTRIES_ARF))));
    CONSTANT SIZE_NUM_ENTRIES_RRF       : NATURAL                           := integer(ceil(log2(real(NUM_ENTRIES_RRF))));

                --CONSTANT SIZE_SLICE_BUSY_RRF        : NATURAL                           := NUM_ENTRIES_RRF / NUM_INSTRUCTIONS_OOP;
    -- Different number of tags available for every register

    -- L1 = 50% DE 32 = 16
    -- L2 = 35% DE 32 = 11,2 = 
    -- L3 = 15% DE 32 =  4,8

    -- 33
    -- L1 = 
    -- L2 =
    -- L3 = 
    CONSTANT NUM_SLICES_RRF : INTEGER := 3;
    
    -- DERIVATIVES
    CONSTANT MIN_ENTRIES_EACH_SLICE_RRF : INTEGER := NUM_INSTRUCTIONS_OOP * 6; -- 24 (6 = MINIMUM NUMBER OF CYCLES THEORIZED FOR PIPELINE COMPLETION OF A INST)
    CONSTANT MIN_ENTRIES_TOTAL_SLICES_RRF : INTEGER := MIN_ENTRIES_EACH_SLICE_RRF * NUM_SLICES_RRF; -- 72
    CONSTANT DIVIDED_ENTRIES_TO_SLICES_RRF : INTEGER := NUM_ENTRIES_RRF - MIN_ENTRIES_TOTAL_SLICES_RRF; -- 56

    CONSTANT A_NOT : NATURAL := integer(floor(0.60 * real(DIVIDED_ENTRIES_TO_SLICES_RRF))); -- 33
    CONSTANT B_NOT : NATURAL := integer(floor(0.30 * real(DIVIDED_ENTRIES_TO_SLICES_RRF))); -- 16
    CONSTANT C_NOT : NATURAL := integer(floor(0.10 * real(DIVIDED_ENTRIES_TO_SLICES_RRF))); -- 5
    CONSTANT REMAINDER_K : NATURAL := DIVIDED_ENTRIES_TO_SLICES_RRF - (A_NOT + B_NOT + C_NOT); -- 2

    CONSTANT NUM_ENTRIES_SLICE_1_RRF : NATURAL := MIN_ENTRIES_EACH_SLICE_RRF + A_NOT + REMAINDER_K; -- 59
    CONSTANT NUM_ENTRIES_SLICE_2_RRF : NATURAL := MIN_ENTRIES_EACH_SLICE_RRF + B_NOT; -- 40
    CONSTANT NUM_ENTRIES_SLICE_3_RRF : NATURAL := MIN_ENTRIES_EACH_SLICE_RRF + C_NOT; -- 29

    TYPE NUM_ENTRIES_SLICES_RRF_ARR IS ARRAY(0 TO NUM_SLICES_RRF-1) OF NATURAL;
    CONSTANT NUM_ENTRIES_EVERY_SLICE_RRF_VECT : NUM_ENTRIES_SLICES_RRF_ARR := (
        NUM_ENTRIES_SLICE_1_RRF, NUM_ENTRIES_SLICE_2_RRF, NUM_ENTRIES_SLICE_3_RRF
    );



    TYPE ARF_REGISTERS_EVERY_SLICE_RRF_ARR IS ARRAY(0 TO NUM_SLICES_RRF-1) OF NATURAL;
    CONSTANT NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT : ARF_REGISTERS_EVERY_SLICE_RRF_ARR := (
        9, 8, 15
    );

    -- [sp, a0, a1, a2, a3, a4, a5, a6, a7]
    TYPE REGISTERS_SLICE_1_RRF_ARR IS ARRAY(0 TO NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(0)-1) OF STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    CONSTANT REGISTERS_SLICE_1_RRF_VECT : REGISTERS_SLICE_1_RRF_ARR := (
        std_logic_vector(to_unsigned( 2, SIZE_NUM_ENTRIES_ARF)), -- sp
        std_logic_vector(to_unsigned(10, SIZE_NUM_ENTRIES_ARF)), -- a0
        std_logic_vector(to_unsigned(11, SIZE_NUM_ENTRIES_ARF)), -- a1
        std_logic_vector(to_unsigned(12, SIZE_NUM_ENTRIES_ARF)), -- a2
        std_logic_vector(to_unsigned(13, SIZE_NUM_ENTRIES_ARF)), -- a3
        std_logic_vector(to_unsigned(14, SIZE_NUM_ENTRIES_ARF)), -- a4
        std_logic_vector(to_unsigned(15, SIZE_NUM_ENTRIES_ARF)), -- a5
        std_logic_vector(to_unsigned(16, SIZE_NUM_ENTRIES_ARF)), -- a6
        std_logic_vector(to_unsigned(17, SIZE_NUM_ENTRIES_ARF))  -- a7
    );
    

    -- [zero, ra, s0, s1, s2, s8, s9, s10]
    TYPE REGISTERS_SLICE_2_RRF_ARR IS ARRAY(0 TO NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(1)-1) OF STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    CONSTANT REGISTERS_SLICE_2_RRF_VECT : REGISTERS_SLICE_2_RRF_ARR := (
        std_logic_vector(to_unsigned( 0, SIZE_NUM_ENTRIES_ARF)), -- zero
        std_logic_vector(to_unsigned( 1, SIZE_NUM_ENTRIES_ARF)), -- ra
        std_logic_vector(to_unsigned( 8, SIZE_NUM_ENTRIES_ARF)), -- s0
        std_logic_vector(to_unsigned( 9, SIZE_NUM_ENTRIES_ARF)), -- s1
        std_logic_vector(to_unsigned(18, SIZE_NUM_ENTRIES_ARF)), -- s2
        std_logic_vector(to_unsigned(24, SIZE_NUM_ENTRIES_ARF)), -- s8
        std_logic_vector(to_unsigned(25, SIZE_NUM_ENTRIES_ARF)), -- s9
        std_logic_vector(to_unsigned(26, SIZE_NUM_ENTRIES_ARF))  -- s10
    );
    
    
    -- [gp, tp, t0, t1, t2, s3, s4, s5, s6, s7, s11, t3, t4, t5, t6]
    TYPE REGISTERS_SLICE_3_RRF_ARR IS ARRAY(0 TO NUM_ARF_REGISTERS_EVERY_RRF_SLICE_VECT(2)-1) OF STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    CONSTANT REGISTERS_SLICE_3_RRF_VECT : REGISTERS_SLICE_3_RRF_ARR := (
        std_logic_vector(to_unsigned( 3, SIZE_NUM_ENTRIES_ARF)), -- gp
        std_logic_vector(to_unsigned( 4, SIZE_NUM_ENTRIES_ARF)), -- tp
        std_logic_vector(to_unsigned( 5, SIZE_NUM_ENTRIES_ARF)), -- t0
        std_logic_vector(to_unsigned( 6, SIZE_NUM_ENTRIES_ARF)), -- t1
        std_logic_vector(to_unsigned( 7, SIZE_NUM_ENTRIES_ARF)), -- t2
        std_logic_vector(to_unsigned(19, SIZE_NUM_ENTRIES_ARF)), -- s3
        std_logic_vector(to_unsigned(20, SIZE_NUM_ENTRIES_ARF)), -- s4
        std_logic_vector(to_unsigned(21, SIZE_NUM_ENTRIES_ARF)), -- s5
        std_logic_vector(to_unsigned(22, SIZE_NUM_ENTRIES_ARF)), -- s6
        std_logic_vector(to_unsigned(23, SIZE_NUM_ENTRIES_ARF)), -- s7
        std_logic_vector(to_unsigned(27, SIZE_NUM_ENTRIES_ARF)), -- s11
        std_logic_vector(to_unsigned(28, SIZE_NUM_ENTRIES_ARF)), -- t3
        std_logic_vector(to_unsigned(29, SIZE_NUM_ENTRIES_ARF)), -- t4
        std_logic_vector(to_unsigned(30, SIZE_NUM_ENTRIES_ARF)), -- t5
        std_logic_vector(to_unsigned(31, SIZE_NUM_ENTRIES_ARF))  -- t6
    );



    TYPE OFFSET_EVERY_SLICE_RRF_ARR IS ARRAY(0 TO NUM_SLICES_RRF-1) OF INTEGER;
    CONSTANT OFFSET_EVERY_SLICE_RRF_VECT : OFFSET_EVERY_SLICE_RRF_ARR := (
        0, 
        NUM_ENTRIES_EVERY_SLICE_RRF_VECT(0), 
        NUM_ENTRIES_EVERY_SLICE_RRF_VECT(0) + NUM_ENTRIES_EVERY_SLICE_RRF_VECT(1)
    );













    -- PLACEHOLDER MUDAR ACIMA PRA NUM_RRF_REGISTERS_SLICE

    CONSTANT SIZE_NUM_ALU_INT           : NATURAL                           := integer(ceil(log2(real(NUM_ALU_INT))));
    CONSTANT SIZE_NUM_ALU_MUL           : NATURAL                           := integer(ceil(log2(real(NUM_ALU_MUL))));
    CONSTANT SIZE_NUM_ALU_BRA           : NATURAL                           := integer(ceil(log2(real(NUM_ALU_BRA))));
    CONSTANT SIZE_NUM_ALU_LOA           : NATURAL                           := integer(ceil(log2(real(NUM_ALU_LOA))));
    CONSTANT SIZE_NUM_ALU_STO           : NATURAL                           := integer(ceil(log2(real(NUM_ALU_STO))));

    SUBTYPE ARF_REGISTER_TAG IS STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    SUBTYPE RRF_REGISTER_TAG IS STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);

    SUBTYPE PROCESSOR_REGISTER_DATA IS STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    CONSTANT PROCESSOR_REGISTER_DATA_INIT : PROCESSOR_REGISTER_DATA := (OTHERS => '0');

    CONSTANT One_32b_ARF : STD_LOGIC_VECTOR(NUM_ENTRIES_ARF-1 DOWNTO 0) := std_logic_vector(to_unsigned(1, NUM_ENTRIES_ARF));
    CONSTANT One_32b_RRF : STD_LOGIC_VECTOR(NUM_ENTRIES_RRF-1 DOWNTO 0) := std_logic_vector(to_unsigned(1, NUM_ENTRIES_RRF));


    --------------------------------------------------------------------------------------------------------
    --                                         RECORD DEFINITIONS                                         --
    --------------------------------------------------------------------------------------------- ??????????
    --
    TYPE FETCH_INST_INFO_OUT IS RECORD
        Prediction                      : STD_LOGIC;
        Inst_Order                      : STD_LOGIC_VECTOR(31 DOWNTO 0);
        PC                              : STD_LOGIC_VECTOR(31 DOWNTO 0);
        Instruction                     : STD_LOGIC_VECTOR(31 DOWNTO 0);
    END RECORD FETCH_INST_INFO_OUT;


    -------------------------------------------------------------------------------------------- DecoderUnit
    -- Definition of the Decoder's output control signals for each instruction
    TYPE DCD_INST_CTRL_OUT IS RECORD
        Is_RD_Used                      : STD_LOGIC;
        Is_RS1_Used                     : STD_LOGIC;
        Is_RS2_Used                     : STD_LOGIC;
    END RECORD DCD_INST_CTRL_OUT;

    -- Definition of the Decoder's output field signals for each instruction
    TYPE DCD_INST_INFO_OUT IS RECORD
        Prediction                      : STD_LOGIC;
        Inst_Order                      : STD_LOGIC_VECTOR(31 DOWNTO 0);
        PC                              : STD_LOGIC_VECTOR(31 DOWNTO 0);
        FU_Type                         : FU_ENUM;
        FU_Funct                        : STD_LOGIC_VECTOR(4 DOWNTO 0);
        RD                              : STD_LOGIC_VECTOR(4 DOWNTO 0);
        RS1                             : STD_LOGIC_VECTOR(4 DOWNTO 0);
        RS2                             : STD_LOGIC_VECTOR(4 DOWNTO 0);
        Immediate                       : STD_LOGIC_VECTOR(31 DOWNTO 0);
    END RECORD DCD_INST_INFO_OUT;


    -------------------------------------------------------------------------------------- RegisterRenameUnit
    -- Definition of a individual register inside ARF
    TYPE RRU_ARF_REGISTER IS RECORD
        Register_Data                   : STD_LOGIC_VECTOR(31 DOWNTO 0);
        Is_Renamed                      : STD_LOGIC;
        RRF_Rename_Tag                  : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
    END RECORD RRU_ARF_REGISTER;

    -- Definition of a individual register inside RRF
    TYPE RRU_RRF_REGISTER IS RECORD
        Register_Data                   : STD_LOGIC_VECTOR(31 DOWNTO 0);
        Is_Ready                        : STD_LOGIC;
        Is_Busy                         : STD_LOGIC;
    END RECORD RRU_RRF_REGISTER;

    -- Definition of the RRU's output control signals for each instruction
    TYPE RRU_INST_CTRL_OUT IS RECORD
        Is_Side_S_Valid                 : STD_LOGIC;
        Is_Side_T_Valid                 : STD_LOGIC;
    END RECORD RRU_INST_CTRL_OUT;

    -- Definition of the RRU's output field signals for each instruction
    TYPE RRU_INST_INFO_OUT IS RECORD
        Is_Valid                        : STD_LOGIC;
        Prediction                      : STD_LOGIC;
        Inst_Order                      : STD_LOGIC_VECTOR(31 DOWNTO 0);
        PC                              : STD_LOGIC_VECTOR(31 DOWNTO 0);
        FU_Type                         : FU_ENUM;
        FU_Funct                        : STD_LOGIC_VECTOR(4 DOWNTO 0);
        RRF_Dest                        : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);
        Side_S                          : STD_LOGIC_VECTOR(31 DOWNTO 0);
        Side_T                          : STD_LOGIC_VECTOR(31 DOWNTO 0);
    END RECORD RRU_INST_INFO_OUT;


    -------------------------------------------------------------------------------------- ReorderBufferUnit
    --TYPE RBU_WRITE_OUT IS RECORD





    --------------------------------------------------------------------------------------------------------
    --                                     SIGNAL TYPE DEFINITIONS                                        --
    --------------------------------------------------------------------------------------------- ??????????
    --
    TYPE FETCH_INST_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF FETCH_INST_INFO_OUT;


    -------------------------------------------------------------------------------------------- DecoderUnit
    -- Array output from the Decoder of the control signals for every instruction
    TYPE DCD_INST_CTRL_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF DCD_INST_CTRL_OUT;

    -- Array output from the Decoder of the field signals for every instruction
    TYPE DCD_INST_INFO_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF DCD_INST_INFO_OUT;


    -------------------------------------------------------------------------------------- RegisterRenameUnit
    -- Definition of the Architected Register File (ARF)
    TYPE BANKREG_ARF IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF RRU_ARF_REGISTER;

    -- Definition of the Renamed Register File (RRF)
    TYPE BANKREG_RRF IS ARRAY(0 TO NUM_ENTRIES_RRF-1) OF RRU_RRF_REGISTER;

    --
    SUBTYPE INST_INDEX_INTEGER IS INTEGER RANGE 0 TO NUM_INSTRUCTIONS_OOP-1;

    --
    --subtype SLICE_BUSY_VECT_RRF is std_logic_vector(SIZE_SLICE_BUSY_RRF-1 downto 0);
    --TYPE SLICE_BUSY_BANK_RRF IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF SLICE_BUSY_VECT_RRF;

    --
    TYPE SLICE_TAGS_CTRL_RRF IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC;
    --TYPE SLICE_TAG_RRF IS ARRAY(0 TO SIZE_NUM_ENTRIES_RRF-1) OF STD_LOGIC;
    subtype SLICE_TAG_RRF is std_logic_vector(SIZE_NUM_ENTRIES_RRF-1 downto 0);
    TYPE SLICE_TAGS_BANK_RRF IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);

    -- Array output from RRU of the control signals for every instruction
    TYPE RRU_INST_CTRL_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRU_INST_CTRL_OUT;

    -- Array output from RRU of the field signals for every instruction
    TYPE RRU_INST_INFO_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRU_INST_INFO_OUT;





    --------------------------------------------------------------------------------------------------------
    --                                       CONSTANT DEFINITIONS                                         --
    --------------------------------------------------------------------------------------------- ??????????
    CONSTANT FETCH_INST_INFO_INIT : FETCH_INST_INFO_OUT := (
        Prediction                      => '0',
        Inst_Order                      => (OTHERS => '0'),
        PC                              => (OTHERS => '0'),
        Instruction                     => (OTHERS => '0')
    );

    -------------------------------------------------------------------------------------------- DecoderUnit
    CONSTANT DCD_INST_CTRL_INIT : DCD_INST_CTRL_OUT := (
        Is_RD_Used                      => '0',
        Is_RS1_Used                     => '0',
        Is_RS2_Used                     => '0'
    );

    CONSTANT DCD_INST_INFO_INIT : DCD_INST_INFO_OUT := (
        Prediction                      => '0',
        Inst_Order                      => (OTHERS => '0'),
        PC                              => (OTHERS => '0'),
        FU_Type                         => INT_FU,
        FU_Funct                        => (OTHERS => '0'),
        RD                              => (OTHERS => '0'),
        RS1                             => (OTHERS => '0'),
        RS2                             => (OTHERS => '0'),
        Immediate                       => (OTHERS => '0')
    );

    -------------------------------------------------------------------------------------- RegisterRenameUnit
    CONSTANT RRU_ARF_REGISTER_INIT : RRU_ARF_REGISTER := (
        Register_Data                   => (OTHERS => '0'),
        Is_Renamed                      => '0',
        RRF_Rename_Tag                  => (OTHERS => '0')
    );

    CONSTANT RRU_RRF_REGISTER_INIT : RRU_RRF_REGISTER := (
        Register_Data                   => (OTHERS => '0'),
        Is_Ready                        => '0',
        Is_Busy                         => '0'
    );

    CONSTANT RRU_INST_CTRL_INIT : RRU_INST_CTRL_OUT := (
        Is_Side_S_Valid                 => '0',
        Is_Side_T_Valid                 => '0'
    );

    CONSTANT RRU_INST_INFO_INIT : RRU_INST_INFO_OUT := (
        Is_Valid                        => '0',
        Prediction                      => '0',
        Inst_Order                      => (OTHERS => '0'),
        PC                              => (OTHERS => '0'),
        FU_Type                         => INT_FU,
        FU_Funct                        => (OTHERS => '0'),
        RRF_Dest                        => (OTHERS => '0'),
        Side_S                          => (OTHERS => '0'),
        Side_T                          => (OTHERS => '0')
    );

    --CONSTANT SLICE_BUSY_VECT_RRF_INIT : SLICE_BUSY_VECT_RRF := (OTHERS => '0');
    --CONSTANT SLICE_BUSY_VECT_RRF_FULL : SLICE_BUSY_VECT_RRF := (OTHERS => '1');

    CONSTANT SLICE_TAG_RRF_INIT : SLICE_TAG_RRF := (OTHERS => '0');

    CONSTANT SLICE_TAGS_CTRL_RRF_INIT : SLICE_TAGS_CTRL_RRF := (OTHERS => '0');
    --




    FUNCTION one_counter(vector : STD_LOGIC_VECTOR) RETURN NATURAL;




    SUBTYPE RRF_TAG_REC IS STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_RRF-1 DOWNTO 0);

    -- Definition of the array of RD tags coming from the Decoder
    -- (used on the Priority Encoder instantiation on RRU)
    SUBTYPE ARF_TAG_STD_LOGIC_VECTOR IS STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    TYPE ARF_RD_TAGS_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF ARF_TAG_STD_LOGIC_VECTOR;

    --SUBTYPE ARF_TAG_INTEGER IS INTEGER RANGE 0 TO NUM_ENTRIES_ARF-1;
    TYPE ARF_RD_TAGS_BANK_INTEGER IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF INST_INDEX_INTEGER;



    TYPE RRF_READY_TAGS_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRF_TAG_REC;
    TYPE RRF_READY_TAGS_VECT_INTEGER IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF NATURAL RANGE 0 TO NUM_ENTRIES_RRF-1;



    TYPE FU_RESULT_REC IS RECORD
        Is_Valid : STD_LOGIC;
        RRF_Tag : RRF_TAG_REC;
        Register_Data : STD_LOGIC_VECTOR(31 DOWNTO 0);
    END RECORD FU_RESULT_REC;

    CONSTANT FU_RESULT_REC_INIT : FU_RESULT_REC := (
        Is_Valid => '0',
        RRF_Tag => (OTHERS => '0'),
        Register_Data => (OTHERS => '0')
    );

    TYPE FU_WRITE_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF FU_RESULT_REC;

    TYPE RRF_FU_WRITE_TAGS_VECT_INTEGER IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF NATURAL RANGE 0 TO NUM_ENTRIES_RRF-1;


    TYPE RBU_COMMIT_REC IS RECORD
        Is_Valid : STD_LOGIC;
        RRF_Tag : RRF_TAG_REC;
        ARF_Tag : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
    END RECORD RBU_COMMIT_REC;

    CONSTANT RBU_COMMIT_REC_INIT : RBU_COMMIT_REC := (
        Is_Valid => '0',
        RRF_Tag => (OTHERS => '0'),
        ARF_Tag => (OTHERS => '0')
    );

    TYPE RBU_COMMIT_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RBU_COMMIT_REC;


    --SUBTYPE UPCOMING_INSTRUCTIONS_VALIDITY_FLAGS IS STD_LOGIC_VECTOR(NUM_INSTRUCTIONS_OOP-1 DOWNTO 0);
    TYPE ARF_TAGS_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF ARF_REGISTER_TAG;
    TYPE RRF_TAGS_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRF_REGISTER_TAG;
    CONSTANT ARF_REGISTER_TAG_INIT : ARF_REGISTER_TAG := (OTHERS => '0');
    CONSTANT RRF_REGISTER_TAG_INIT : RRF_REGISTER_TAG := (OTHERS => '0');

    TYPE RRF_FREE_TAGS_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRF_TAGS_VECT;

    SUBTYPE INSTRUCTIONS_VALID_FLAGS IS STD_LOGIC_VECTOR(0 TO NUM_INSTRUCTIONS_OOP-1);
    CONSTANT INSTRUCTIONS_VALID_FLAGS_INIT : INSTRUCTIONS_VALID_FLAGS := (OTHERS => '0');


    --SUBTYPE ARF_BITMASK IS STD_LOGIC_VECTOR(NUM_ENTRIES_ARF-1 DOWNTO 0);
    SUBTYPE MASK_ARF_BIT IS STD_LOGIC_VECTOR(NUM_ENTRIES_ARF-1 DOWNTO 0);
    --SUBTYPE RRF_BITMASK IS STD_LOGIC_VECTOR(NUM_ENTRIES_RRF-1 DOWNTO 0);
    SUBTYPE MASK_RRF_BIT IS STD_LOGIC_VECTOR(NUM_ENTRIES_RRF-1 DOWNTO 0);



    

    CONSTANT MASK_ARF_BIT_INIT : MASK_ARF_BIT := (OTHERS => '0');

    TYPE ARF_BITMASK_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF MASK_ARF_BIT;


    --TYPE ARF_RRF_REGISTER_TAG_BITMASK IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF RRF_REGISTER_TAG;
    --CONSTANT ARF_RRF_REGISTER_TAG_BITMASK_INIT : ARF_RRF_REGISTER_TAG_BITMASK := (OTHERS => (OTHERS => '0'));
    --TYPE ARF_RRF_REGISTER_TAG_BITMASK_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF ARF_RRF_REGISTER_TAG_BITMASK;

    SUBTYPE ARF_ENTRY_RRF_TAG_FIELD_BITMASK IS STD_LOGIC_VECTOR((NUM_ENTRIES_ARF*SIZE_NUM_ENTRIES_RRF)-1 DOWNTO 0);
    CONSTANT ARF_ENTRY_RRF_TAG_FIELD_BITMASK_INIT : ARF_ENTRY_RRF_TAG_FIELD_BITMASK := (OTHERS => '0');

    TYPE ARF_ENTRY_RRF_TAG_FIELD_BITMASK_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF ARF_ENTRY_RRF_TAG_FIELD_BITMASK;

    --TYPE ARF_ENTRY_RRF_TAG_FIELD_BITMASK_BANK IS ARRAY(O TO NUM_ENTRIES_ARF-1) OF RRF_REGISTER_TAG;


    --TYPE ARF_REGISTER_DATA_TAGS_BITMASK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF 
    TYPE ARF_REGISTER_DATA_BITMASK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC_VECTOR(31 DOWNTO 0);

    --SUBTYPE RRF_REGISTER_DATA_VECT IS STD_LOGIC_VECTOR(  DOWNTO 0);
    SUBTYPE RRF_READY_BITMASK IS STD_LOGIC_VECTOR(NUM_ENTRIES_RRF-1 DOWNTO 0);



    TYPE RRF_REGISTER_DATA_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC_VECTOR(32-1 DOWNTO 0);

    TYPE FU_EXECUTE_REC IS RECORD
        Is_Valid        : STD_LOGIC;
        RRF_Tag         : RRF_REGISTER_TAG;
        Register_Data   : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    END RECORD FU_EXECUTE_REC;

    CONSTANT FU_EXECUTE_INIT : FU_EXECUTE_REC := (
        Is_Valid => '0',
        RRF_Tag => (OTHERS => '0'),
        Register_Data => (OTHERS => '0')
    );

    TYPE FU_COMMIT_BANK IS ARRAY(0 TO (NUM_TOTAL_FU-NUM_ALU_STO)-1) OF FU_EXECUTE_REC;



    TYPE ARF_RENAME_REC IS RECORD
        Is_Valid            : STD_LOGIC;
        RRF_Tag_Used        : RRF_REGISTER_TAG;
        ARF_Register_Data   : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    END RECORD ARF_RENAME_REC;

    CONSTANT ARF_RENAME_INIT : ARF_RENAME_REC := (
        Is_Valid => '0',
        RRF_Tag_Used => (OTHERS => '0'),
        ARF_Register_Data => (OTHERS => '0')
    );

    TYPE ARF_RENAME_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF ARF_RENAME_REC;


    TYPE RRF_REGISTER_DATA_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);


    TYPE RENAMED_TAGS_REC IS RECORD
        Is_Valid            : STD_LOGIC;
        RRF_Tag_Used        : RRF_REGISTER_TAG;
    END RECORD RENAMED_TAGS_REC;

    CONSTANT RENAMED_TAGS_INIT : RENAMED_TAGS_REC := (
        Is_Valid => '0',
        RRF_Tag_Used => RRF_REGISTER_TAG_INIT
    );

    TYPE RRF_RENAMED_TAGS_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RENAMED_TAGS_REC;

 


    TYPE OPERAND_INFO_REC IS RECORD
        Data_S              : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
        Data_T              : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    END RECORD OPERAND_INFO_REC;

    CONSTANT OPERAND_INFO_REC_INIT : OPERAND_INFO_REC := (
        Data_S => (OTHERS => '0'),
        Data_T => (OTHERS => '0')
    );

    TYPE OPERAND_INFO_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF OPERAND_INFO_REC;

    TYPE OPERAND_CTRL_REC IS RECORD
        Is_Data_S_Ready              : STD_LOGIC;
        Is_Data_T_Ready              : STD_LOGIC;
    END RECORD OPERAND_CTRL_REC;

    CONSTANT OPERAND_CTRL_REC_INIT : OPERAND_CTRL_REC := (
        Is_Data_S_Ready => '0',
        Is_Data_T_Ready => '0'
    );

    TYPE OPERAND_CTRL_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF OPERAND_CTRL_REC;



    TYPE INST_OPERANDS_INFO_REC IS RECORD
        RD_Tag          : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
        RS1_Tag         : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
        RS2_Tag         : STD_LOGIC_VECTOR(SIZE_NUM_ENTRIES_ARF-1 DOWNTO 0);
        Immediate       : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    END RECORD INST_OPERANDS_INFO_REC;

    CONSTANT INST_REGS_TAGS_INIT : INST_OPERANDS_INFO_REC := (
        RD_Tag => (OTHERS => '0'),
        RS1_Tag => (OTHERS => '0'),
        RS2_Tag => (OTHERS => '0'),
        Immediate => (OTHERS => '0')
    );

    TYPE INST_OPERANDS_INFO_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF INST_OPERANDS_INFO_REC;

    TYPE INST_OPERANDS_CTRL_REC IS RECORD
        Is_RD_Ready         : STD_LOGIC;
        Is_RS1_Ready        : STD_LOGIC;
        Is_RS2_Ready        : STD_LOGIC;
        Is_Immediate_Ready  : STD_LOGIC;
    END RECORD INST_OPERANDS_CTRL_REC;

    CONSTANT INST_REGS_CTRL_INIT : INST_OPERANDS_CTRL_REC := (
        Is_RD_Ready => '0',
        Is_RS1_Ready => '0',
        Is_RS2_Ready => '0',
        Is_Immediate_Ready => '0'
    );

    TYPE INST_OPERANDS_CTRL_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF INST_OPERANDS_CTRL_REC;















    TYPE ARF_REG_DATA_BANK IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF PROCESSOR_REGISTER_DATA;
    TYPE ARF_RENAME_TAG_BANK IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF RRF_REGISTER_TAG;
    TYPE ARF_RENAMED_REG_DATA_BANK IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    TYPE INST_FLAG_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF STD_LOGIC;
    TYPE ARF_OPERAND_RENAME_TAG_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF RRF_REGISTER_TAG;

    TYPE RRF_REG_DATA_BANK IS ARRAY(0 TO NUM_ENTRIES_RRF-1) OF PROCESSOR_REGISTER_DATA;

    TYPE PROCESSOR_REGISTER_DATA_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF PROCESSOR_REGISTER_DATA;
    TYPE INST_REGISTER_DATA_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF PROCESSOR_REGISTER_DATA;

END PACKAGE RiscV_Package;






PACKAGE BODY RiscV_Package IS
    FUNCTION one_counter(vector : STD_LOGIC_VECTOR) RETURN NATURAL IS
        VARIABLE result : NATURAL := 0;
    BEGIN
        Counting : FOR index IN vector'RANGE LOOP
            IF (vector(index) = '1') THEN
                result := result + 1;
            END IF;
        END LOOP Counting;
        RETURN result;
    END FUNCTION one_counter;
END PACKAGE BODY RiscV_Package;