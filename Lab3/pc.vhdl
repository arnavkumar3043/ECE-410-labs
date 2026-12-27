-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Based on the supplied PC template by Antonio Alejandro Andara Lara.
LIBRARY ieee; USE ieee.std_logic_1164.ALL;
ENTITY pc IS
 PORT(clock, write_en : IN std_logic; -- clock: Timing input; rising edges commit enabled writes. write_en: 1 permits a write on the rising edge; 0 preserves the stored value.
      pc_next : IN std_logic_vector(31 DOWNTO 0); -- 32-bit byte address to load into the PC when it updates.
      pc_out : OUT std_logic_vector(31 DOWNTO 0); -- Current stored 32-bit instruction byte address.
      reset : IN std_logic); -- 1 clears the PC immediately, without waiting for a clock edge.
END;
ARCHITECTURE behavioral OF pc IS
 SIGNAL pc_reg : std_logic_vector(31 DOWNTO 0) := (OTHERS=>'0'); -- Stored PC byte address; reset clears it and write_en controls normal updates.
BEGIN
 pc_out <= pc_reg;
 -- Multi-cycle PC: reset clears it without an edge; write_en holds it through intermediate states.
 PROCESS(clock,reset)
 BEGIN
  IF reset='1' THEN pc_reg <= (OTHERS=>'0');
  ELSIF rising_edge(clock) AND write_en='1' THEN pc_reg <= pc_next;
  END IF;
 END PROCESS;
END;
