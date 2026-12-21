LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit IS
    PORT (
        Clock                           :  IN STD_LOGIC;
        Reset                           :  IN STD_LOGIC;
        RRU_Slices_Flags                : OUT INSTRUCTIONS_VALID_FLAGS;

        FU_Writing_Bus                  :  IN FU_COMMIT_BANK;        -- Upcoming writing results from Functional Units
        RBU_Commit_Bus                  :  IN RBU_COMMIT_BANK;      -- Upcoming commit operations from RBU

        Instructions_Ctrl_Vect_In    :  IN DCD_INST_CTRL_BANK;   -- Control info for every upcoming instruction
        Instructions_Info_Vect_In       :  IN DCD_INST_INFO_BANK;   -- Upcoming instructions


        -- Updated control info for every instruction
        Instructions_Control_Vect_Out   : OUT RRU_INST_CTRL_BANK;

        -- Updated field info for every instruction
        Instructions_Info_Vect_Out      : OUT RRU_INST_INFO_BANK                         -- RRF_TAG of RD(4 DOWNTO 0)
    );
END ENTITY RegisterRenamingUnit;

ARCHITECTURE behavioral of RegisterRenamingUnit IS

    SIGNAL Inst_Info_Vect : RRU_INST_INFO_BANK := (OTHERS => RRU_INST_INFO_INIT);
    SIGNAL Inst_Ctrl_Vect : RRU_INST_CTRL_BANK := (OTHERS => RRU_INST_CTRL_INIT);
    SIGNAL Inst_RRF_Registers : RRF_RENAMED_TAGS_BANK := (OTHERS => RENAMED_TAGS_INIT);
    SIGNAL RRF_Slices_Flags : INSTRUCTIONS_VALID_FLAGS := INSTRUCTIONS_VALID_FLAGS_INIT;

    COMPONENT RegisterRenamingUnit_ARF IS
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
    END COMPONENT RegisterRenamingUnit_ARF;

    SIGNAL Inst_Registers_Tags : INST_OPERANDS_INFO_BANK := (OTHERS => INST_REGS_TAGS_INIT);
    SIGNAL Inst_Registers_Ctrl : INST_OPERANDS_CTRL_BANK := (OTHERS => INST_REGS_CTRL_INIT);
    SIGNAL ARF_Operands_Info_Out : OPERAND_INFO_BANK := (OTHERS => OPERAND_INFO_REC_INIT); 
    SIGNAL ARF_Operands_Ctrl_Out : OPERAND_CTRL_BANK := (OTHERS => OPERAND_CTRL_REC_INIT);
    SIGNAL RBU_Renamed_Info : RBU_COMMIT_BANK := (OTHERS => RBU_COMMIT_REC_INIT);
    SIGNAL ARF_Renaming_Info : ARF_RENAME_BANK := (OTHERS => ARF_RENAME_INIT);


    SIGNAL ARF_RD_Inst_Vect : ARF_TAGS_VECT := (OTHERS => ARF_REGISTER_TAG_INIT);


    COMPONENT RegisterRenamingUnit_RRF IS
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
    END COMPONENT RegisterRenamingUnit_RRF;

    SIGNAL RRF_Free_Tags : RRF_TAGS_VECT := (OTHERS => RRF_REGISTER_TAG_INIT);
    SIGNAL RRF_Free_Tags_Ctrl : INSTRUCTIONS_VALID_FLAGS := INSTRUCTIONS_VALID_FLAGS_INIT;
    SIGNAL RRF_Commit_Tags_Out : RBU_COMMIT_BANK := (OTHERS => RBU_COMMIT_REC_INIT);
    SIGNAL RRF_Commit_Data_Out : RRF_REGISTER_DATA_VECT := (OTHERS => (OTHERS => '0'));
    SIGNAL RRF_Operands_Info_Out : OPERAND_INFO_BANK := (OTHERS => OPERAND_INFO_REC_INIT); 
    SIGNAL RRF_Operands_Ctrl_Out : OPERAND_CTRL_BANK := (OTHERS => OPERAND_CTRL_REC_INIT);



BEGIN

    --
    RRU_Slices_Flags <= RRF_Slices_Flags;


    --
    Building_Inst_RD_Info : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Inst_Registers_Tags(i).RD_Tag       <= Instructions_Info_Vect_In(i).RD;
        Inst_Registers_Tags(i).RS1_Tag       <= Instructions_Info_Vect_In(i).RS1;
        Inst_Registers_Tags(i).RS2_Tag       <= Instructions_Info_Vect_In(i).RS2;
        Inst_Registers_Ctrl(i).Is_RD_Ready <= Instructions_Ctrl_Vect_In(i).Is_RD_Used;
        Inst_Registers_Ctrl(i).Is_RS1_Ready <= Instructions_Ctrl_Vect_In(i).Is_RS1_Used;
        Inst_Registers_Ctrl(i).Is_RS2_Ready <= Instructions_Ctrl_Vect_In(i).Is_RS2_Used;
    END GENERATE Building_Inst_RD_Info;









    ARF : RegisterRenamingUnit_ARF
    PORT MAP(
        Clock                   => Clock,
        Reset                   => Reset,

        -- RRU
        Inst_Registers_Tags     => Inst_Registers_Tags,
        Inst_Registers_Ctrl     => Inst_Registers_Ctrl,
        RBU_Renamed_Info    => RBU_Renamed_Info,

        -- RRF
        RRF_Free_Tags           => RRF_Free_Tags,
        RRF_Free_Tags_Ctrl      => RRF_Free_Tags_Ctrl,
        RBU_Tags_Bus            => RRF_Commit_Tags_Out,
        RBU_Register_Data_Bus   => RRF_Commit_Data_Out,

        ARF_RD_Inst_Vect        => ARF_RD_Inst_Vect,
        ARF_Renaming_Info       => ARF_Renaming_Info,
        Operands_Info_Out       => ARF_Operands_Info_Out,
        Operands_Ctrl_Out       => ARF_Operands_Ctrl_Out
    );


    RRF : RegisterRenamingUnit_RRF
    PORT MAP(
        Clock                       => Clock,
        Reset                       => Reset,

        -- RRU
        FU_Writing_Info             => FU_Writing_Bus,
        RBU_Tags_Bus                => RBU_Commit_Bus,

        Available_RRF_Slices_Flags  => RRF_Slices_Flags,
        Inst_Renamed_Tags           => Inst_RRF_Registers,
        RRF_Operands_Info           => RRF_Operands_Info_Out,
        RRF_Operands_Ctrl           => RRF_Operands_Ctrl_Out,

        -- ARF
        ARF_RD_Inst_Vect            => ARF_RD_Inst_Vect,
        ARF_Renaming_Info           => ARF_Renaming_Info,
        ARF_Operands_Info           => ARF_Operands_Info_Out,
        ARF_Operands_Ctrl           => ARF_Operands_Ctrl_Out,

        RBU_Tags_Bus_Out            => RRF_Commit_Tags_Out,
        RBU_Register_Data_Bus       => RRF_Commit_Data_Out,

        RRF_Free_Tags               => RRF_Free_Tags,
        RRF_Free_Tags_Ctrl          => RRF_Free_Tags_Ctrl
    );




    Build_Output : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        PROCESS (Clock, Reset)
        BEGIN
            IF (Reset = '1') THEN
                Inst_Info_Vect(i) <= RRU_INST_INFO_INIT;
                Inst_Ctrl_Vect(i) <= RRU_INST_CTRL_INIT;

            ELSIF (Rising_edge(Clock)) THEN

                IF (Inst_RRF_Registers(i).Is_Valid = '1') THEN
                    Inst_Info_Vect(i).Is_Valid      <= '1';
                    Inst_Info_Vect(i).Prediction    <= Instructions_Info_Vect_In(i).Prediction;
                    Inst_Info_Vect(i).Inst_Order    <= Instructions_Info_Vect_In(i).Inst_Order;
                    Inst_Info_Vect(i).PC            <= Instructions_Info_Vect_In(i).PC;
                    Inst_Info_Vect(i).FU_Type       <= Instructions_Info_Vect_In(i).FU_Type;
                    Inst_Info_Vect(i).FU_Funct      <= Instructions_Info_Vect_In(i).FU_Funct;
                    Inst_Info_Vect(i).RRF_Dest      <= Inst_RRF_Registers(i).RRF_Tag_Used;
                    Inst_Info_Vect(i).Side_S        <= RRF_Operands_Info_Out(i).Data_S;
                    Inst_Info_Vect(i).Side_T        <= RRF_Operands_Info_Out(i).Data_T;

                    Inst_Ctrl_Vect(i).Is_Side_S_Valid <= RRF_Operands_Ctrl_Out(i).Is_Data_S_Ready;
                    Inst_Ctrl_Vect(i).Is_Side_T_Valid <= RRF_Operands_Ctrl_Out(i).Is_Data_T_Ready;

                ELSE
                    Inst_Info_Vect(i) <= RRU_INST_INFO_INIT;
                    Inst_Ctrl_Vect(i) <= RRU_INST_CTRL_INIT;
                END IF;

            END IF;
        END PROCESS;
    END GENERATE Build_Output;



    --
    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Instructions_Info_Vect_Out(i)       <= Inst_Info_Vect(i);
        Instructions_Control_Vect_Out(i)    <= Inst_Ctrl_Vect(i);
    END GENERATE genout;


END ARCHITECTURE behavioral;