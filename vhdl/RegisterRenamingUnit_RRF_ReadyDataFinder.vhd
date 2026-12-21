LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_RRF_ReadyDataFinder IS
    PORT (
        Slice_Register_Data     :  IN STD_LOGIC_VECTOR((REGISTER_DATA_WIDTH*NUM_ENTRIES_RRF)-1 DOWNTO 0);
        Slice_Is_Ready          :  IN MASK_RRF_BIT;
        RBU_Tags                :  IN STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*SIZE_NUM_ENTRIES_RRF)-1 DOWNTO 0);

        Chosen_Register_Data    : OUT STD_LOGIC_VECTOR((NUM_INSTRUCTIONS_OOP*REGISTER_DATA_WIDTH)-1 DOWNTO 0)
    );
END ENTITY RegisterRenamingUnit_RRF_ReadyDataFinder;

ARCHITECTURE behavioral of RegisterRenamingUnit_RRF_ReadyDataFinder IS
    TYPE REGISTER_DATA_HIST IS ARRAY(0 TO NUM_ENTRIES_RRF-1) OF STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0);
    TYPE CHOSEN_REGISTER_DATA_HIST IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF REGISTER_DATA_HIST;
    SIGNAL Chosen_RD_Hist : CHOSEN_REGISTER_DATA_HIST := (OTHERS => (OTHERS => (OTHERS => '0')));
    CONSTANT Zero_Register_Data : STD_LOGIC_VECTOR(REGISTER_DATA_WIDTH-1 DOWNTO 0) := (OTHERS => '0');

BEGIN


    --
    genin : FOR k IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Chosen_RD_Hist(k)(0) <= 
            Slice_Register_Data(REGISTER_DATA_WIDTH-1 DOWNTO 0)
                WHEN (to_integer(unsigned(RBU_Tags((SIZE_NUM_ENTRIES_RRF*(k+1))-1 DOWNTO SIZE_NUM_ENTRIES_RRF*k))) = k) ELSE

            (OTHERS => '0');
    END GENERATE genin;

    hist1 : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        hist2 : FOR j IN 1 TO NUM_ENTRIES_RRF-1 GENERATE

            Chosen_RD_Hist(i)(j) <=
                Slice_Register_Data((REGISTER_DATA_WIDTH*(j+1))-1 DOWNTO REGISTER_DATA_WIDTH*j)
                    WHEN (
                        to_integer(unsigned(RBU_Tags((SIZE_NUM_ENTRIES_RRF*(i+1))-1 DOWNTO SIZE_NUM_ENTRIES_RRF*i))) = j
                    ) ELSE

                Chosen_RD_Hist(i)(j-1);

        END GENERATE hist2;
    END GENERATE hist1;

    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Chosen_Register_Data(
            (REGISTER_DATA_WIDTH*(i+1)-1)
            DOWNTO
            (REGISTER_DATA_WIDTH*i)
        ) <= Chosen_RD_Hist(i)(NUM_ENTRIES_RRF-1);
    END GENERATE genout;

END ARCHITECTURE behavioral;