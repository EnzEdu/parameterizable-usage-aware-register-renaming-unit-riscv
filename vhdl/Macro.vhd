LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY Macro IS
    PORT (
        Clock                           :  IN STD_LOGIC;
        Reset                           :  IN STD_LOGIC;
        RRU_Slices_Flags                : OUT INSTRUCTIONS_VALID_FLAGS;

        FU_Write                        :  IN FU_EXECUTE_REC;
        RBU_Commit                      :  IN RBU_COMMIT_REC;

        Inst_Ctrl                       :  IN DCD_INST_CTRL_OUT;
        Inst_Info                       :  IN DCD_INST_INFO_OUT;

        Inst_Ctrl_Out                   : OUT RRU_INST_CTRL_OUT;
        Inst_Info_Out                   : OUT RRU_INST_INFO_OUT
    );
END ENTITY Macro;

ARCHITECTURE behavioral of Macro IS

    COMPONENT RegisterRenamingUnit IS
        PORT (
            Clock                           :  IN STD_LOGIC;
            Reset                           :  IN STD_LOGIC;
            RRU_Slices_Flags                : OUT INSTRUCTIONS_VALID_FLAGS;

            FU_Writing_Bus                  :  IN FU_COMMIT_BANK;        -- Upcoming writing results from Functional Units
            RBU_Commit_Bus                  :  IN RBU_COMMIT_BANK;      -- Upcoming commit operations from RBU

            Instructions_Ctrl_Vect_In       :  IN DCD_INST_CTRL_BANK;   -- Control info for every upcoming instruction
            Instructions_Info_Vect_In       :  IN DCD_INST_INFO_BANK;   -- Upcoming instructions


            -- Updated control info for every instruction
            Instructions_Control_Vect_Out   : OUT RRU_INST_CTRL_BANK;

            -- Updated field info for every instruction
            Instructions_Info_Vect_Out      : OUT RRU_INST_INFO_BANK                         -- RRF_TAG of RD(4 DOWNTO 0)
        );
    END COMPONENT RegisterRenamingUnit;

    SIGNAL FU_Writing_Bus : FU_COMMIT_BANK := (OTHERS => FU_EXECUTE_INIT);
    SIGNAL RBU_Commit_Bus : RBU_COMMIT_BANK := (OTHERS => RBU_COMMIT_REC_INIT);
    SIGNAL Instructions_Ctrl_Vect_In : DCD_INST_CTRL_BANK := (OTHERS => DCD_INST_CTRL_INIT);
    SIGNAL Instructions_Info_Vect_In : DCD_INST_INFO_BANK := (OTHERS => DCD_INST_INFO_INIT);
    SIGNAL Instructions_Ctrl_Vect_Out : RRU_INST_CTRL_BANK := (OTHERS => RRU_INST_CTRL_INIT);
    SIGNAL Instructions_Info_Vect_Out : RRU_INST_INFO_BANK := (OTHERS => RRU_INST_INFO_INIT);


BEGIN

    FU_Writing_Bus <= (others => FU_Write);
    RBU_Commit_Bus <= (others => RBU_Commit);
    Instructions_Ctrl_Vect_In <= (others => Inst_Ctrl);
    Instructions_Info_Vect_In <= (others => Inst_Info);
    Inst_Ctrl_Out <= Instructions_Ctrl_Vect_Out(0);
    Inst_Info_Out <= Instructions_Info_Vect_Out(0);

    RRU : RegisterRenamingUnit
    PORT MAP(
        Clock                               => Clock,
        Reset                               => Reset,
        RRU_Slices_Flags                    => RRU_Slices_Flags,

        FU_Writing_Bus                      => FU_Writing_Bus,
        RBU_Commit_Bus                      => RBU_Commit_Bus,

        Instructions_Ctrl_Vect_In           => Instructions_Ctrl_Vect_In,
        Instructions_Info_Vect_In           => Instructions_Info_Vect_In,

        Instructions_Control_Vect_Out       => Instructions_Ctrl_Vect_Out,
        Instructions_Info_Vect_Out          => Instructions_Info_Vect_Out
    );

END ARCHITECTURE behavioral;