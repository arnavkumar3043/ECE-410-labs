-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : program_counter.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : 32-bit program counter register. Updates PC on each rising clock edge.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;

ENTITY program_counter IS
    PORT (
        clock   : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        pc_next : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit byte address to load into the PC when it updates.
        pc_out      : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- Current stored 32-bit instruction byte address.
    );
END ENTITY;

ARCHITECTURE behavioral OF program_counter IS
    SIGNAL pc_reg : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- Stored PC byte address, initialized to zero and updated on each rising edge.
BEGIN
    pc_out <= pc_reg;

    -- Single-cycle PC: always accept pc_next at the rising edge; the mux chooses +4 or branch.
    PROCESS (clock)
    BEGIN
        IF rising_edge(clock) THEN
            pc_reg <= pc_next;
        END IF;
    END PROCESS;

END behavioral;
