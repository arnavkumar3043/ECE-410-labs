-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : multi_cycle_datapath.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : Structural implementation of a multi-cycle RISC-V datapath.
--                Includes PC, instruction fetch, decode, ALU, memory, and write-back.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY multi_cycle_datapath IS
    PORT (
        clock       : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        reset       : IN STD_LOGIC; -- 1 restarts the PC/FSM immediately; RAM and general registers are retained.
        adr_src     : IN STD_LOGIC; -- Shared-memory address choice: 0=PC for fetch, 1=result bus for LW/SW.
        pc_write    : IN STD_LOGIC; -- 1 lets PC take the result bus on the next rising edge; 0 holds PC.
        ir_write    : IN STD_LOGIC; -- 1 saves a new instruction and its original PC on the rising edge; 0 holds both.
        mem_write   : IN STD_LOGIC; -- 1 stores saved rs2 data at the selected RAM address on the rising edge.
        reg_write   : IN STD_LOGIC; -- 1 writes the result bus into the instruction's rd register on the rising edge.
        output_en   : IN STD_LOGIC; -- 1 passes the input/result bus to the output; 0 disconnects it with Z.
        result_src  : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- Result-bus choice: 00=saved ALU value, 01=live ALU output, 10=saved memory data.
        imm_sel     : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- Immediate-format code: 010=I (LW/ADDI), 100=S (SW), 101=B (BEQ).
        alu_src_a   : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- ALU first-input choice: 00=saved instruction PC, 01=current PC, 10=saved rs1.
        alu_src_b   : IN STD_LOGIC_VECTOR(1 DOWNTO 0); -- ALU second-input choice: 00=saved rs2, 01=extended immediate, 10=constant 4.
        alu_ctrl    : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- ALU function selector: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.
        op_code     : OUT STD_LOGIC_VECTOR(6 DOWNTO 0); -- Instruction bits [6:0]: identifies which instruction family to execute.
        funct3      : OUT STD_LOGIC_VECTOR(2 DOWNTO 0); -- Instruction bits [14:12]: operation detail (000=ADD/SUB/ADDI/BEQ, 111=AND here).
        funct7_bit5 : OUT STD_LOGIC; -- Instruction bit 30: distinguishes ADD (0) from SUB (1) for funct3=000.
        zero_flag   : OUT STD_LOGIC; -- 1 when the ALU result is zero; after SUB this means the operands were equal.
        dp_out      : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- 32-bit observation output carrying the selected result bus, not a fixed answer register.
    );
END ENTITY;

ARCHITECTURE structural OF multi_cycle_datapath IS
    -- Manual Figure 4 names -> code: PC REG=pc_old, IR=instruction, A/B=rs1_reg/rs2_reg,
    -- ALU REG=alu_reg, Data Reg=data_reg. These extra registers preserve intermediate results.
    -- Diagram mux controls src_a/src_b are alu_src_a/alu_src_b here;
    -- src_a/src_b in this file are the selected 32-bit ALU operands, not select bits.
    -- pc_old/IR keep the fetched instruction context after PC advances.
    -- rs1_reg/rs2_reg (A/B), alu_reg and data_reg carry values between FSM states.
    SIGNAL pc, pc_old             : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- pc=next fetch address after FETCH; pc_old=saved address of the instruction being executed.
    SIGNAL instruction, imm_ext            : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- instruction=saved 32-bit encoding (IR); imm_ext=reconstructed signed constant/offset.
    SIGNAL rs1_data, rs2_data, read_data   : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- rs1_data/rs2_data=live register-file values; read_data=shared memory output (instruction or data).
    SIGNAL rs1_reg, rs2_reg, alu_reg       : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- rs1_reg/rs2_reg=saved source values (A/B); alu_reg=previous cycle's ALU output (ALU REG).
    SIGNAL alu_result, src_a, src_b        : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- alu_result=live ALU output; src_a/src_b=actual selected 32-bit operand values.
    SIGNAL address, result_mux_o           : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- address=selected memory byte address; result_mux_o=selected value feeding PC, memory address mux and rd.
    SIGNAL data_reg : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- Saved memory read value (Data Reg), used by LW during the following writeback cycle.

BEGIN
    --------------------------------------------------------------------
    -- Instruction Field Extraction
    --------------------------------------------------------------------
    funct7_bit5 <= instruction(30);
    funct3      <= instruction(14 DOWNTO 12);
    op_code     <= instruction(6 DOWNTO 0);

    --------------------------------------------------------------------
    -- FETCH STAGE
    -- Program Counter, Address Mux, and Instruction Memory
    --------------------------------------------------------------------
    -- Only FETCH or a taken BEQ enables PC writes; reset clears it immediately.
    dp_pc : ENTITY work.pc(Behavioral)
        PORT MAP(
            clock    => clock,
            write_en => pc_write,
            reset    => reset,
            pc_out   => pc,
            pc_next  => result_mux_o
        );

    -- One shared memory: adr_src=0 fetches at PC; 1 accesses the load/store address.
    dp_adr_src : ENTITY work.mux_2to1(behavioral)
        PORT MAP(
            in0   => pc,
            in1   => result_mux_o,
            out_y => address,
            sel   => adr_src
        );

    -- Figure 4 Instr/data Memory replaces Figure 2's separate program/data memories.
    -- The FSM gives fetch and load/store separate cycles so they can share this one port.
    dp_memory : ENTITY work.combined_mem(rtl)
        PORT MAP(
            clock      => clock,
            write_en   => mem_write,
            address    => address,
            write_data => rs2_reg,
            data       => read_data
        );

    -- ir_write captures PC_old and IR together during FETCH; both then hold their values.
    dp_pc_reg : ENTITY work.register_32(Behavioral)
        PORT MAP(
            clock      => clock,
            write_en   => ir_write,
            write_data => pc,
            data       => pc_old
        );

    dp_ir : ENTITY work.register_32(Behavioral)
        PORT MAP(
            clock      => clock,
            write_en   => ir_write,
            write_data => read_data,
            data       => instruction
        );

    --------------------------------------------------------------------
    -- DECODE STAGE
    -- Register File and Immediate Extension
    --------------------------------------------------------------------

    -- Figure 4 A1/A2/A3=instruction rs1/rs2/rd fields; WE3=reg_write, WD3=result_mux_o.
    dp_regfile : ENTITY work.register_file(behavioral)
        PORT MAP(
            clock    => clock,
            rs1_addr => instruction(19 DOWNTO 15),
            rs2_addr => instruction(24 DOWNTO 20),
            rd_addr  => instruction(11 DOWNTO 7),
            rd_data  => result_mux_o,
            rs1_data => rs1_data,
            rs2_data => rs2_data,
            rd_we    => reg_write
        );

    dp_imm_ext : ENTITY work.extend_unit(behavioral)
        PORT MAP(
            instr   => instruction(31 DOWNTO 7),
            imm_sel => imm_sel,
            imm_ext => imm_ext
        );

    --------------------------------------------------------------------
    -- EXECUTE STAGE
    -- Operand Registers, ALU Source Muxes, and ALU
    --------------------------------------------------------------------

    -- A/B sample register-file outputs each edge; the decoded instruction keeps rs1/rs2 stable.
    dp_acc_a : ENTITY work.register_32(Behavioral)
        PORT MAP(
            clock      => clock,
            write_en   => '1',
            write_data => rs1_data,
            data       => rs1_reg
        );

    dp_acc_b : ENTITY work.register_32(Behavioral)
        PORT MAP(
            clock      => clock,
            write_en   => '1',
            write_data => rs2_data,
            data       => rs2_reg
        );

    -- ALU A: 00=PC_old (branch target), 01=PC (fetch), 10=saved rs1 (execute).
    dp_a_src : ENTITY work.mux_3to1(behavioral)
        PORT MAP(
            in0   => pc_old,
            in1   => pc,
            in2   => rs1_reg,
            out_y => src_a,
            sel   => alu_src_a
        );

    -- ALU B: 00=saved rs2, 01=signed immediate, 10=4 (next instruction).
    dp_b_src : ENTITY work.mux_3to1(behavioral)
        PORT MAP(
            in0   => rs2_reg,
            in1   => imm_ext,
            in2   => x"00000004",
            out_y => src_b,
            sel   => alu_src_b
        );

    dp_alu : ENTITY work.alu(behavioral)
        PORT MAP(
            src_a     => src_a,
            src_b     => src_b,
            alu_ctrl  => alu_ctrl,
            result    => alu_result,
            zero_flag => zero_flag
        );

    -- Save each cycle's ALU output: DECODE saves a branch target; EXEC saves arithmetic.
    -- At an edge, consumers see the previous alu_reg value before this register updates.
    dp_alu_reg : ENTITY work.register_32(Behavioral)
        PORT MAP(
            clock      => clock,
            write_en   => '1',
            write_data => alu_result,
            data       => alu_reg
        );

    --------------------------------------------------------------------
    -- MEMORY STAGE
    -- Data Register (for memory read values)
    --------------------------------------------------------------------

    -- Save memory output so LW can use it in the following writeback cycle.
     dp_data_reg : ENTITY work.register_32(Behavioral)
        PORT MAP(
            clock      => clock,
            write_en   => '1',
            write_data => read_data,
            data       => data_reg
        );

    --------------------------------------------------------------------
    -- WRITE-BACK STAGE
    -- Result Mux and Output Buffer
    --------------------------------------------------------------------

    -- Result: 00=saved ALU result, 01=live ALU result, 10=saved memory data.
    -- The same bus feeds rd, the next PC, and load/store addressing in different states.
    -- Figure 4's rightmost mux: 00=ALU REG, 01=ALU directly, 10=Data Reg.
    -- LW trace: A+imm -> ALU REG -> memory RD -> Data Reg -> result mux -> register-file WD3.
    dp_result_src : ENTITY work.mux_3to1(behavioral)
        PORT MAP(
            in0   => alu_reg,
            in1   => alu_result,
            in2   => data_reg,
            out_y => result_mux_o,
            sel   => result_src
        );

    dp_output_buffer: ENTITY work.tri_state_buffer(behavioral)
        PORT MAP (
            output_en     => output_en,
            buffer_input  => result_mux_o,
            buffer_output => dp_out
        );

END structural;
