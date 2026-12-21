-----------------------------------------------------------------------------------------
-- Every upcoming instruction from the DecoderUnit has the "RD" field, which corresponds
-- to an ARF entry.
-- If there's multiple instructions with the same "RD" field, multiple RRF registers 
-- will be associated with this ARF entry, which means multiple drivers for the
-- "RRF_Rename_Tag" field.
--
-- This component is responsible for prioritizing which RRF tag will be written on
-- the "RRF_Rename_Tag" on the repeated "RD" register on ARF. This is done by returning
-- the index of the "most recent" instruction that has the repeated "RD" tag. The RRF
-- tag associated with this instruction will be the value written on "RRF_Rename_Tag".
-----------------------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.RiscV_Package.ALL;

ENTITY RegisterRenamingUnit_ARF_PriorityEncoder IS
    PORT(
        RD_Tags                     :  IN ARF_TAGS_VECT;
        RD_Tags_Ctrl                :  IN INSTRUCTIONS_VALID_FLAGS;

        RRF_Free_Tags               :  IN RRF_TAGS_VECT;
        RRF_Free_Tags_Ctrl          :  IN INSTRUCTIONS_VALID_FLAGS;

        --RD_Tag_to_Compare           :  IN; ARF_REGISTER_TAG;

        RRF_Chosen_Tags_Ctrl        : OUT INSTRUCTIONS_VALID_FLAGS
    );
END ENTITY RegisterRenamingUnit_ARF_PriorityEncoder;

ARCHITECTURE behavioral OF RegisterRenamingUnit_ARF_PriorityEncoder IS

    TYPE Flags_Hist IS ARRAY(0 TO NUM_INSTRUCTIONS_OOP-1) OF INSTRUCTIONS_VALID_FLAGS;
    SIGNAL Flags_Bank : Flags_Hist := (OTHERS => INSTRUCTIONS_VALID_FLAGS_INIT);


BEGIN

    -- Sets the initial chosen tag to be the free tag associated to that instruction,
    -- if the free tag is valid
    genin : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        Flags_Bank(i)(0) <= 
            '1' WHEN (RRF_Free_Tags_Ctrl(i) = '1' AND RD_Tags_Ctrl(i) = '1') ELSE
            '0';
    END GENERATE genin;

    -- Flag:
    --     If the initial flag is 0, this instruction doesn't have an available
    --     RRF entry, and their flag history becomes zero
    --
    --     If the current and the analyzed registers are equal and 
    --     the current instruction's RRF tag is valid,
    --     the logic prioritizes the higher index between the current and the analyzed
    --
    --     If the current and the analyzed registers are different, or
    --     the current instruction's free tag is invalid, this free tag is ignored
    --     (preserves the previous flag)
    hist1 : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        hist2 : FOR j IN 1 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
            Flags_Bank(i)(j) <=
                '0' WHEN (
                    Flags_Bank(i)(j-1) = '0' OR 
                    (RD_Tags(i) = RD_Tags(j) AND RRF_Free_Tags_Ctrl(j) = '1' AND RD_Tags_Ctrl(j) = '1' AND unsigned(RRF_Free_Tags(i)) < unsigned(RRF_Free_Tags(j)))) ELSE
    
                '1' WHEN 
                    (RD_Tags(i) = RD_Tags(j) AND RRF_Free_Tags_Ctrl(j) = '1' AND RD_Tags_Ctrl(j) = '1' AND unsigned(RRF_Free_Tags(i)) >= unsigned(RRF_Free_Tags(j))) ELSE
    
                Flags_Bank(i)(j-1);
        END GENERATE hist2;
    END GENERATE hist1;


    genout : FOR i IN 0 TO NUM_INSTRUCTIONS_OOP-1 GENERATE
        RRF_Chosen_Tags_Ctrl(i)     <= Flags_Bank(i)(NUM_INSTRUCTIONS_OOP-1);
    END GENERATE genout;



END ARCHITECTURE behavioral;