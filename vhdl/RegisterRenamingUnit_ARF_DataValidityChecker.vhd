--------------------------------------------------------------------------------------------------
--                        RegisterRenamingUnit_ARF_DataValidityChecker
-- Every commit signal coming from the RBU into the RRU, has an ARF entry as a target. However,
-- the same ARF entry can be targetted multiple times by writing operations on the same cycle.
--  
-- This component is responsible for filtering the "most recent" writing operations to every
-- targetted register, by invalidating duplicate tags. The "most recent" qualifier refers to the 
-- writing operation with the highest index.
-- It receives the collection of ARF tags being committed, and returns a mask of bits representing 
-- which tags(/operations) are valid.
--
-- For example, for an input of ("00011", "10100", "10101", "10100"), it must return "1011". Since
-- "10100" is receiving two writing operations, only the most recent one must be valid, and the 
-- duplicate ones must be ignored.

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_ARF_DataValidityChecker IS
    PORT(
        RBU_Tags_Bus                    :  IN RBU_COMMIT_BANK;
    
        RBU_Chosen_Register_Data_Ctrl   : OUT INSTRUCTIONS_VALID_FLAGS
    );
END ENTITY RegisterRenamingUnit_ARF_DataValidityChecker;

ARCHITECTURE behavioral OF RegisterRenamingUnit_ARF_DataValidityChecker IS
    TYPE INSTRUCTION_FLAGS_VECT IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF INSTRUCTIONS_VALID_FLAGS;
    SIGNAL RBU_Chosen_Register_Data_Hist : INSTRUCTION_FLAGS_VECT := (OTHERS => (OTHERS => '0'));
BEGIN

    genin : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Chosen_Register_Data_Hist(i)(0) <=
            '1' WHEN (RBU_Tags_Bus(i).Is_Valid = '1') ELSE
            '0';
    END GENERATE genin;

    hist1 : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        hist2 : FOR j IN 1 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
            RBU_Chosen_Register_Data_Hist(i)(j) <=
                '0' WHEN (
                    (RBU_Chosen_Register_Data_Hist(i)(j-1) = '0')
                    OR
                    (
                        (RBU_Tags_Bus(i).RRF_Tag = RBU_Tags_Bus(j).RRF_Tag)
                        AND
                        (RBU_Tags_Bus(i).Is_Valid = '1' AND RBU_Tags_Bus(j).Is_Valid = '1')
                        AND
                        (i < j)
                    )
                ) ELSE

                '1' WHEN (
                    (
                        (RBU_Tags_Bus(i).RRF_Tag = RBU_Tags_Bus(j).RRF_Tag)
                        AND
                        (RBU_Tags_Bus(i).Is_Valid = '1' AND RBU_Tags_Bus(j).Is_Valid = '1')
                        AND
                        (i >= j)
                    )
                ) ELSE
                
                RBU_Chosen_Register_Data_Hist(i)(j-1);
        END GENERATE hist2;
    END GENERATE hist1;

    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RBU_Chosen_Register_Data_Ctrl(i) <= RBU_Chosen_Register_Data_Hist(i)(NUM_INSTRUCTIONS_OOP-1);
    END GENERATE genout;

END ARCHITECTURE behavioral;