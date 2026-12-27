-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY lw_sw_datapath IS
    PORT (
        clock                : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        data_memory_write_en : IN STD_LOGIC; -- 1 permits SW to store rs2 data in RAM on the rising edge; 0 leaves RAM unchanged.
        register_write_en    : IN STD_LOGIC; -- 1 writes the selected result into rd on the rising edge; x0 ignores writes.
        alu_operand2_sel     : IN STD_LOGIC; -- ALU second-input choice: 0=rs2 value, 1=extended immediate.
        writeback_mux_sel    : IN STD_LOGIC; -- Value sent back to rd: 0=ALU result, 1=memory read value.
        output_bus_en        : IN STD_LOGIC; -- 1 exposes the result bus at out_data; 0 drives high impedance (Z).
        alu_op_select        : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- ALU operation code: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.
        instr_opcode         : OUT STD_LOGIC_VECTOR(6 DOWNTO 0); -- Instruction bits [6:0]: identifies load, store, arithmetic or branch.
        instr_funct3         : OUT STD_LOGIC_VECTOR(2 DOWNTO 0); -- Instruction bits [14:12]: selects an operation within the opcode family.
        instr_funct7_bit5    : OUT STD_LOGIC; -- Instruction bit 30; the Part 1 ADD decoder requires 0.
        extend_ctrl          : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- Immediate format selector: 010=I, 011=U, 100=S, 101=B, 110=J.
        zero_flag            : OUT STD_LOGIC; -- 1 when the ALU result is zero; after SUB this means the operands were equal.
        out_data             : OUT STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit result bus exposed for observation; its value depends on the instruction.
        pc_src               : IN STD_LOGIC -- Next instruction choice: 0=PC+4, 1=PC+branch offset (taken BEQ).
    );
END ENTITY;

ARCHITECTURE structural OF lw_sw_datapath IS

    SIGNAL rs1_addr, rs2_addr, rd_addr : -- 5-bit register numbers: rs1/rs2 select source registers; rd selects the destination (0..31).
        STD_LOGIC_VECTOR(4 DOWNTO 0);

    SIGNAL pc, pc_next, pc_plus4, pc_target_branch : -- pc=current instruction byte address; pc_next=chosen next address; pc_plus4=sequential; pc_target_branch=PC+offset.
        STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0');

    SIGNAL instruction, imm_ext, alu_result : -- instruction=32-bit fetched encoding; imm_ext=reconstructed constant/offset; alu_result=computed ALU value.
        STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0');

    SIGNAL rs1_data, rs2_data, rd_data : -- rs1_data/rs2_data=register contents; rd_data here is the memory read value for LW.
        STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0');

    SIGNAL result_mux_o : -- Selected ALU/memory value sent to register-file WD3 and the output buffer.
        STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0');

    SIGNAL alu_mux_o : -- Selected second ALU operand: rs2_data for ADD/BEQ or imm_ext for LW/SW.
        STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0');

BEGIN

    -- Example LW x10,264(x0): RD1(0)+Extend(264) -> ALU -> memory RD -> result_mux -> WD3.
    -- SW sends RD2 to memory WD instead; ADD bypasses memory; BEQ subtracts and selects the PC.
    -- One instruction's combinational work happens between clock edges.
    -- The rising edge updates the PC and any enabled register/memory write.
    -- Manual Figure 2 / numbered prelab arrows: 1=opcode, 2=funct3, 3=instruction bit 30.
    -- Instruction fields
    instr_opcode      <= instruction(6 DOWNTO 0);
    instr_funct3      <= instruction(14 DOWNTO 12);
    instr_funct7_bit5 <= instruction(30);

    -- rs1/rs2 name the source registers; rd names the destination register.
    -- Prelab 4/5/6: src1_reg_index/src2_reg_index/dest_reg_index are rs1_addr/rs2_addr/rd_addr here.
    -- These are A1/A2/A3 in Figure 2; RD1/RD2 are rs1_data/rs2_data, not register addresses.
    -- Register addresses
    rs1_addr <= instruction(19 DOWNTO 15);
    rs2_addr <= instruction(24 DOWNTO 20);
    rd_addr  <= instruction(11 DOWNTO 7);

------------------------------------------------------------------------
-- FETCH BLOCK
------------------------------------------------------------------------

    -- Instructions are 4 bytes, so the normal next address is PC+4.
    dp_pc_adder : ENTITY work.adder_32(Behavioral)
        PORT MAP(
            op_a => pc,
            op_b => x"00000004",
            sum  => pc_plus4
        );

    -- Branch offsets are relative to the current instruction PC, not PC+4.
    -- BEQ extension to Figure 2: dp_branch_adder + dp_pc_mux add the branch-target path.
    dp_branch_adder : ENTITY work.adder_32(Behavioral)
        PORT MAP(
            op_a => pc,
            op_b => imm_ext,
            sum  => pc_target_branch
        );

    -- pc_src=1 takes the branch; otherwise execution continues at PC+4.
    dp_pc_mux : ENTITY work.mux_2to1(Behavioral)
        PORT MAP(
            in0   => pc_plus4,
            in1   => pc_target_branch,
            out_y => pc_next,
            sel   => pc_src
        );

    dp_pc : ENTITY work.program_counter(Behavioral)
        PORT MAP(
            clock   => clock,
            pc_out  => pc,
            pc_next => pc_next
        );

    dp_instr_mem : ENTITY work.instr_mem(rtl)
        PORT MAP(
            address => pc,
            data    => instruction
        );

------------------------------------------------------------------------
-- DECODE BLOCK
------------------------------------------------------------------------

    -- Figure 2: WD3=result_mux_o; WE3=register_write_en (prelab 10).
    dp_regfile : ENTITY work.register_file(behavioral)
        PORT MAP(
            clock    => clock,
            rs1_addr => rs1_addr,
            rs2_addr => rs2_addr,
            rd_addr  => rd_addr,
            rd_data  => result_mux_o,
            rs1_data => rs1_data,
            rs2_data => rs2_data,
            rd_we    => register_write_en
        );

------------------------------------------------------------------------
-- EXTEND BLOCK
------------------------------------------------------------------------

    -- Prelab 7=instruction(31 downto 7), 8=extend_ctrl (immediate_kind), 9=imm_ext.
    -- Figure 2's Extend output also feeds the added BEQ branch adder in our design.
    dp_extend : ENTITY work.extend_unit(behavioral)
        PORT MAP(
            instr   => instruction(31 DOWNTO 7),
            imm_sel => extend_ctrl,
            imm_ext => imm_ext
        );

------------------------------------------------------------------------
-- EXECUTE & MEMORY BLOCK
------------------------------------------------------------------------

    -- ADD/BEQ use rs2; LW/SW use the signed immediate to form a byte address.
    -- Figure 2 alu_mux is dp_alu_src; its select is prelab 11 (alu_operand2_sel).
    dp_alu_src : ENTITY work.mux_2to1(behavioral)
        PORT MAP(
            in0   => rs2_data,
            in1   => imm_ext,
            out_y => alu_mux_o,
            sel   => alu_operand2_sel
        );

    -- Prelab 12 (alu_op_select) chooses the ALU operation; its zero output feeds BEQ control.
    dp_alu : ENTITY work.alu(behavioral)
        PORT MAP(
            src_a     => rs1_data,
            src_b     => alu_mux_o,
            alu_ctrl  => alu_op_select,
            result    => alu_result,
            zero_flag => zero_flag
        );

    -- SW stores rs2_data at the ALU address. LW reads that address without writing.
    -- Figure 2 data memory: A=alu_result, WD=rs2_data, RD=rd_data; write enable is prelab 13.
    dp_data_mem : ENTITY work.data_mem(rtl)
        PORT MAP(
            clock      => clock,
            address    => alu_result,
            write_data => rs2_data,
            data       => rd_data,
            write_en   => data_memory_write_en
        );

------------------------------------------------------------------------
-- WRITE-BACK BLOCK
------------------------------------------------------------------------

    -- LW writes the memory value to rd; ADD writes the ALU value.
    -- Figure 2 result_mux is dp_result_src; prelab 14 (writeback_mux_sel) selects its input.
    dp_result_src : ENTITY work.mux_2to1(behavioral)
        PORT MAP(
            in0   => alu_result,
            in1   => rd_data,
            out_y => result_mux_o,
            sel   => writeback_mux_sel
        );

    -- out_data shows the current result bus; during SW this is an address, not stored data.
    -- Figure 2 output_buffer is this instance; prelab 15 is output_bus_en.
    dp_tri_state_buffer : ENTITY work.tri_state_buffer(Behavioral)
        PORT MAP(
            output_en     => output_bus_en,
            buffer_input  => result_mux_o,
            buffer_output => out_data
        );

END structural;
