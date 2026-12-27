-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Based on the supplied memory template by Antonio Alejandro Andara Lara.
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

-- Edit these three decimal values, save, then relaunch behavioral simulation.
-- FIRST_VALUE..LAST_VALUE is an inclusive range; use FIRST_VALUE <= LAST_VALUE.
PACKAGE part3_inputs IS
 CONSTANT FIRST_VALUE : natural := 1;
 CONSTANT LAST_VALUE  : natural := 5;
 CONSTANT MASK_VALUE  : natural := 3;
END part3_inputs;

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.part3_inputs.ALL;

ENTITY combined_mem IS
 PORT (clock : IN std_logic; write_en : IN std_logic; -- clock: Timing input; rising edges commit enabled writes. write_en: 1 permits a write on the rising edge; 0 preserves the stored value.
        address, write_data : IN std_logic_vector(31 DOWNTO 0); -- address: 32-bit byte address, not a word index; word accesses must be multiples of four. write_data: 32-bit input value to save when writing is enabled.
        data : OUT std_logic_vector(31 DOWNTO 0)); -- 32-bit value read out of this block.
END;

ARCHITECTURE rtl OF combined_mem IS
 -- 1 KiB of byte-addressed memory; each 32-bit word occupies four consecutive bytes.
 -- Input words loaded by the program from byte addresses 272, 276 and 280.
 CONSTANT first_word : std_logic_vector(31 DOWNTO 0) := std_logic_vector(to_unsigned(FIRST_VALUE,32));
 CONSTANT stop_word  : std_logic_vector(31 DOWNTO 0) := std_logic_vector(to_unsigned(LAST_VALUE+1,32));
 CONSTANT mask_word  : std_logic_vector(31 DOWNTO 0) := std_logic_vector(to_unsigned(MASK_VALUE,32));
 TYPE memory_data IS ARRAY(0 TO 1023) OF std_logic_vector(7 DOWNTO 0);
 SIGNAL RAM : memory_data := ( -- Stored bytes holding data (and instructions in the combined memories); SW updates four bytes.
 -- This project compiles this combined_mem instead of part2_memory.vhdl.
 -- Program sums (i AND MASK_VALUE) over FIRST_VALUE..LAST_VALUE.
 -- It stores the sum at 256 and sum-(LAST_VALUE+1) at 260.
-- BEGIN PROGRAM IMAGE
  0 => x"83", 1 => x"20", 2 => x"00", 3 => x"11", -- lw x1, 272(x0)
  4 => x"03", 5 => x"21", 6 => x"40", 7 => x"11", -- lw x2, 276(x0)
  8 => x"93", 9 => x"01", 10 => x"00", 11 => x"00", -- addi x3, x0, 0
  12 => x"03", 13 => x"22", 14 => x"80", 15 => x"11", -- lw x4, 280(x0)
  16 => x"B3", 17 => x"F2", 18 => x"40", 19 => x"00", -- and x5, x1, x4
  20 => x"B3", 21 => x"81", 22 => x"51", 23 => x"00", -- add x3, x3, x5
  24 => x"93", 25 => x"80", 26 => x"10", 27 => x"00", -- addi x1, x1, 1
  28 => x"63", 29 => x"84", 30 => x"20", 31 => x"00", -- beq x1, x2, 8
  32 => x"E3", 33 => x"08", 34 => x"00", 35 => x"FE", -- beq x0, x0, -16
  36 => x"33", 37 => x"83", 38 => x"21", 39 => x"40", -- sub x6, x3, x2
  40 => x"23", 41 => x"20", 42 => x"30", 43 => x"10", -- sw x3, 256(x0)
  44 => x"23", 45 => x"22", 46 => x"60", 47 => x"10", -- sw x6, 260(x0)
  48 => x"03", 49 => x"25", 50 => x"00", 51 => x"10", -- lw x10, 256(x0)
  52 => x"83", 53 => x"25", 54 => x"40", 55 => x"10", -- lw x11, 260(x0)
  56 => x"0B", 57 => x"00", 58 => x"00", 59 => x"00", -- halt
  -- This store must not run: it would overwrite the sum with the loop limit.
  60 => x"23", 61 => x"20", 62 => x"20", 63 => x"10", -- sw x2, 256(x0)
  -- Input data is separate from the instruction bytes above (little-endian).
  272 => first_word(7 DOWNTO 0), 273 => first_word(15 DOWNTO 8),
  274 => first_word(23 DOWNTO 16), 275 => first_word(31 DOWNTO 24),
  276 => stop_word(7 DOWNTO 0), 277 => stop_word(15 DOWNTO 8),
  278 => stop_word(23 DOWNTO 16), 279 => stop_word(31 DOWNTO 24),
  280 => mask_word(7 DOWNTO 0), 281 => mask_word(15 DOWNTO 8),
  282 => mask_word(23 DOWNTO 16), 283 => mask_word(31 DOWNTO 24),
  OTHERS => (OTHERS=>'0')
-- END PROGRAM IMAGE
 );
 SIGNAL addr_int : integer := 0; -- Byte-array index of the selected 32-bit word.
BEGIN
 -- Use the word-address bits of the 1 KiB memory; the low two byte-offset bits are unused.
 -- This keeps reads within the array even while the ALU is doing non-memory arithmetic.
 addr_int <= to_integer(unsigned(address(9 DOWNTO 2))) * 4;
 -- Only a rising edge with write_en=1 stores a word; split it into little-endian bytes.
 PROCESS(clock)
 BEGIN
  IF rising_edge(clock) AND write_en='1' THEN
    RAM(addr_int)   <= write_data(7 DOWNTO 0);
    RAM(addr_int+1) <= write_data(15 DOWNTO 8);
    RAM(addr_int+2) <= write_data(23 DOWNTO 16);
    RAM(addr_int+3) <= write_data(31 DOWNTO 24);
  END IF;
 END PROCESS;
 -- Asynchronous little-endian read: the lowest address holds the least significant byte.
 data <= RAM(addr_int+3) & RAM(addr_int+2) & RAM(addr_int+1) & RAM(addr_int);
END;
