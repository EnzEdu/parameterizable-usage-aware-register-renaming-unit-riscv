LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_ARF_RenamedDataSelector IS
    PORT(
        --
        ARF_Register_Data       :  IN ARF_REG_DATA_BANK;
        Inst_RD_Tags            :  IN ARF_TAGS_VECT;
        
        RBU_Commit_Data         : OUT ARF_RENAMED_REG_DATA_BANK
    );
END ENTITY RegisterRenamingUnit_ARF_RenamedDataSelector;

ARCHITECTURE behavioral OF RegisterRenamingUnit_ARF_RenamedDataSelector IS

    SUBTYPE oo_DATA IS STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    TYPE oo_DATA_ARF IS ARRAY(0 TO NUM_ENTRIES_ARF-1) OF oo_DATA;
    TYPE oo_DATA_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF oo_DATA_ARF;
    SIGNAL oo_DATA_Hist : oo_DATA_VECT := (OTHERS => (OTHERS => (OTHERS => '0')));

BEGIN

    genin : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        oo_DATA_Hist(i)(0) <= ARF_Register_Data(0);
    END GENERATE genin;
    
    hist1 : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        hist2 : FOR j IN 1 TO NUM_ENTRIES_ARF-1 GENERATE
    
            oo_DATA_Hist(i)(j) <= 
                ARF_Register_Data(j) WHEN (j = to_integer(unsigned(Inst_RD_Tags(i)))) ELSE
                oo_DATA_Hist(i)(j-1);
    
        END GENERATE hist2;
    END GENERATE hist1;
    
    
    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Commit_Data(i) <= oo_DATA_Hist(i)(NUM_ENTRIES_ARF-1);
    END GENERATE genout;


END ARCHITECTURE behavioral;