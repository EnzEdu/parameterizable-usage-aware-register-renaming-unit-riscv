LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;



ENTITY RegisterRenamingUnit_RRF_OperandDataSelector IS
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
END ENTITY RegisterRenamingUnit_RRF_OperandDataSelector;



ARCHITECTURE behavioral OF RegisterRenamingUnit_RRF_OperandDataSelector IS
    
    TYPE oo_DATA_VECT IS ARRAY(0 TO NUM_ENTRIES_RRF-1) OF PROCESSOR_REGISTER_DATA;
    TYPE oo_READY_VECT IS ARRAY(0 TO NUM_ENTRIES_RRF-1) OF STD_LOGIC;
    TYPE oo_BUSY_VECT IS ARRAY(0 TO NUM_ENTRIES_RRF-1) OF STD_LOGIC;
    
    SIGNAL oo_DATA_Hist : oo_DATA_VECT := (OTHERS => PROCESSOR_REGISTER_DATA_INIT);
    SIGNAL oo_READY_Hist : oo_READY_VECT := (OTHERS => '0');
    SIGNAL oo_BUSY_Hist : oo_BUSY_VECT := (OTHERS => '0');


BEGIN

    Operand_Data         <= oo_DATA_Hist(NUM_ENTRIES_RRF-1);
    Operand_Is_Ready   <= oo_READY_Hist(NUM_ENTRIES_RRF-1);
    Operand_Is_Busy   <= oo_BUSY_Hist(NUM_ENTRIES_RRF-1);



    oo_DATA_Hist(0)     <= RRF_Register_Data_Vect(0);
    oo_READY_Hist(0)  <= RRF_Is_Ready_Vect(0);
    oo_BUSY_Hist(0)  <= RRF_Is_Busy_Vect(0);

    genhist : FOR i IN 1 TO NUM_ENTRIES_RRF-1 GENERATE

        oo_DATA_Hist(i) <= 
            RRF_Register_Data_Vect(i) WHEN (i = to_integer(unsigned(Operand_Tag))) ELSE
            oo_DATA_Hist(i-1);

        oo_READY_Hist(i) <=
            RRF_Is_Ready_Vect(i) WHEN (i = to_integer(unsigned(Operand_Tag))) ELSE
            oo_READY_Hist(i-1);

        oo_BUSY_Hist(i) <=
            RRF_Is_Busy_Vect(i) WHEN (i = to_integer(unsigned(Operand_Tag))) ELSE
            oo_BUSY_Hist(i-1);

    END GENERATE genhist;

END ARCHITECTURE behavioral;