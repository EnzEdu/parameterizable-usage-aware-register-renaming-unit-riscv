LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_ARF_OperandDataSelector IS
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
END ENTITY RegisterRenamingUnit_ARF_OperandDataSelector;

ARCHITECTURE behavioral OF RegisterRenamingUnit_ARF_OperandDataSelector IS

--SUBTYPE oo_DATA IS STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
--TYPE oo_DATA_ARF IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF oo_DATA;
--TYPE oo_DATA_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF oo_DATA_ARF;
--SIGNAL oo_DATA_Hist : oo_DATA_VECT := (OTHERS => (OTHERS => (OTHERS => '0')));

TYPE oo_DATA_VECT IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF PROCESSOR_REGISTER_DATA;
TYPE oo_RENAMED_VECT IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF STD_LOGIC;
TYPE oo_RENAMED_TAG_VECT IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF RRF_REGISTER_TAG;

SIGNAL oo_DATA_Hist : oo_DATA_VECT := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
SIGNAL oo_RENAMED_Hist : oo_RENAMED_VECT := (OTHERS => '0');
SIGNAL oo_RENAMED_TAG_Hist : oo_RENAMED_TAG_VECT := (OTHERS => RRF_REGISTER_TAG_INIT);


BEGIN

    Operand_Data         <= oo_DATA_Hist(NUM_ENTRIES_ARF-1);
    Operand_Is_Renamed   <= oo_RENAMED_Hist(NUM_ENTRIES_ARF-1);
    Operand_Rename_Tag   <= oo_RENAMED_TAG_Hist(NUM_ENTRIES_ARF-1);



    oo_DATA_Hist(0)     <= ARF_Register_Data_Vect(0);
    oo_RENAMED_Hist(0)  <= ARF_Is_Renamed_Vect(0);
    oo_RENAMED_TAG_Hist(0)  <= ARF_Rename_Tag_Vect(0);

    genhist : FOR i IN 1 TO NUM_ENTRIES_ARF-1 GENERATE

        oo_DATA_Hist(i) <= 
            ARF_Register_Data_Vect(i) WHEN (i = to_integer(unsigned(Operand_Tag))) ELSE
            oo_DATA_Hist(i-1);

        oo_RENAMED_Hist(i) <=
            ARF_Is_Renamed_Vect(i) WHEN (i = to_integer(unsigned(Operand_Tag))) ELSE
            oo_RENAMED_Hist(i-1);

        oo_RENAMED_TAG_Hist(i) <=
            ARF_Rename_Tag_Vect(i) WHEN (i = to_integer(unsigned(Operand_Tag))) ELSE
            oo_RENAMED_TAG_Hist(i-1);

    END GENERATE genhist;

END ARCHITECTURE behavioral;