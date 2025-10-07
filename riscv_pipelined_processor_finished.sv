`ifndef _core_v
`define _core_v
`include "system.sv"
`include "base.sv"
`include "memory_io.sv"
`include "memory.sv"

typedef enum logic [6:0] {
    OPCODE_R_TYPE     = 7'b0110011,
    OPCODE_I_TYPE_ALU = 7'b0010011,
    OPCODE_I_TYPE_LOAD = 7'b0000011,
    OPCODE_S_TYPE     = 7'b0100011,
    OPCODE_B_TYPE     = 7'b1100011,
    OPCODE_U_TYPE_LUI = 7'b0110111,
    OPCODE_U_TYPE_AUIPC = 7'b0010111,
    OPCODE_J_TYPE_JAL = 7'b1101111,
    OPCODE_I_TYPE_JALR = 7'b1100111
} rv32i_opcode_e;

typedef enum logic [9:0] {
    FUNCT_ADD  = 10'b0000000_000,
    FUNCT_SUB  = 10'b0100000_000,
    FUNCT_SLL  = 10'b0000000_001,
    FUNCT_SLT  = 10'b0000000_010,
    FUNCT_SLTU = 10'b0000000_011,
    FUNCT_XOR  = 10'b0000000_100,
    FUNCT_SRL  = 10'b0000000_101,
    FUNCT_SRA  = 10'b0100000_101,
    FUNCT_OR   = 10'b0000000_110,
    FUNCT_AND  = 10'b0000000_111
} rv32i_r_type_funct_e;

typedef enum logic [2:0] {
    FUNCT_ADDI  = 3'b000,
    FUNCT_SLTI  = 3'b010,
    FUNCT_SLTIU = 3'b011,
    FUNCT_XORI  = 3'b100,
    FUNCT_ORI   = 3'b110,
    FUNCT_ANDI  = 3'b111,
    FUNCT_SLLI  = 3'b001,
    FUNCT_SRLI_SRAI = 3'b101
} rv32i_i_type_alu_funct_e;

typedef enum logic [2:0] {
    FUNCT_LB  = 3'b000,
    FUNCT_LH  = 3'b001,
    FUNCT_LW  = 3'b010,
    FUNCT_LBU = 3'b100,
    FUNCT_LHU = 3'b101
} rv32i_i_type_load_funct_e;

typedef enum logic [2:0] {
    FUNCT_SB = 3'b000,
    FUNCT_SH = 3'b001,
    FUNCT_SW = 3'b010
} rv32i_s_type_funct_e;

typedef enum logic [2:0] {
    FUNCT_BEQ  = 3'b000,
    FUNCT_BNE  = 3'b001,
    FUNCT_BLT  = 3'b100,
    FUNCT_BGE  = 3'b101,
    FUNCT_BLTU = 3'b110,
    FUNCT_BGEU = 3'b111
} rv32i_b_type_funct_e;

typedef enum logic [4:0] {
    ZERO   = 5'd0,  // x0, always zero
    RA     = 5'd1,  // return address
    SP     = 5'd2,  // stack pointer
    GP     = 5'd3,  // global pointer
    TP     = 5'd4,  // thread pointer
    T0     = 5'd5,  // temporary registers
    T1     = 5'd6,
    T2     = 5'd7,
    S0_FP  = 5'd8,  // saved register / frame pointer
    S1     = 5'd9,
    A0     = 5'd10, // function arguments / return values
    A1     = 5'd11,
    A2     = 5'd12,
    A3     = 5'd13,
    A4     = 5'd14,
    A5     = 5'd15,
    A6     = 5'd16,
    A7     = 5'd17,
    S2     = 5'd18, // saved registers
    S3     = 5'd19,
    S4     = 5'd20,
    S5     = 5'd21,
    S6     = 5'd22,
    S7     = 5'd23,
    S8     = 5'd24,
    S9     = 5'd25,
    S10    = 5'd26,
    S11    = 5'd27,
    T3     = 5'd28, // temporary registers
    T4     = 5'd29,
    T5     = 5'd30,
    T6     = 5'd31
} rv32i_register_e;

typedef union packed {
    struct packed {
        logic [6:0]         funct7;
        rv32i_register_e    rs2;         // changed from logic [4:0]
        rv32i_register_e    rs1;         // changed from logic [4:0]
        logic [2:0]         funct3;
        rv32i_register_e    rd;          // changed from logic [4:0]
        rv32i_opcode_e      opcode;      // updated type
    } r_type;

    struct packed {
        logic [11:0]        imm;
        rv32i_register_e    rs1;         // changed from logic [4:0]
        logic [2:0]         funct3;
        rv32i_register_e    rd;          // changed from logic [4:0]
        rv32i_opcode_e      opcode;      // updated type
    } i_type;

    struct packed {
        logic [6:0]         imm_11_5;
        rv32i_register_e    rs2;         // changed from logic [4:0]
        rv32i_register_e    rs1;         // changed from logic [4:0]
        logic [2:0]         funct3;
        logic [4:0]         imm_4_0;
        rv32i_opcode_e      opcode;      // updated type
    } s_type;

    struct packed {
        logic               imm_12;
        logic [5:0]         imm_10_5;
        rv32i_register_e    rs2;         // changed from logic [4:0]
        rv32i_register_e    rs1;         // changed from logic [4:0]
        logic [2:0]         funct3;
        logic [3:0]         imm_4_1;
        logic               imm_11;
        rv32i_opcode_e      opcode;      // updated type
    } b_type;

    struct packed {
        logic [19:0]        imm;
        rv32i_register_e    rd;          // changed from logic [4:0]
        rv32i_opcode_e      opcode;      // updated type
    } u_type;

    struct packed {
        logic               imm_20;
        logic [9:0]         imm_10_1;
        logic               imm_11;
        logic [7:0]         imm_19_12;
        rv32i_register_e    rd;          // changed from logic [4:0]
        rv32i_opcode_e      opcode;      // updated type
    } j_type;

    logic [31:0] raw;
} rv32i_instr_t;

module core(
    input logic       clk
    ,input logic      reset
    ,input logic      [`word_address_size-1:0] reset_pc
    ,output memory_io_req   inst_mem_req
    ,input  memory_io_rsp   inst_mem_rsp
    ,output memory_io_req   data_mem_req
    ,input  memory_io_rsp   data_mem_rsp
    );

    logic signed [31:0] registers [0:31];

    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < 32; i++) begin
                registers[i] <= 32'h0;
            end
        end
        else
            registers[0] <= 32'h0; // x0 is hardwired to 0
    end

    parameter RV32I_NOP = 32'h00000013; // NOP instruction : addi x0, x0, 0

    logic signed [31:0] fetch_pc; 
    logic                           fetch_flush;
    logic                           fetch_stall;

    logic signed [31:0] decode_pc;
    logic                          decode_flush;
    logic                          decode_stall;
    rv32i_instr_t                  decode_instruction;

    // decode stage remembers previous clock for stall
    logic decode_stall_prev_clock;
    rv32i_instr_t decode_instruction_prev_clock;

    rv32i_register_e    execute_rs1;  
    rv32i_register_e    execute_rs2;  
    rv32i_opcode_e      execute_opcode;  
    rv32i_register_e    execute_rd;
    logic signed [31:0] execute_imm;      
    logic signed [31:0] execute_alu_result; 
    logic [2:0]         execute_funct3;
    logic [6:0]         execute_funct7;
    logic signed [31:0] execute_pc; 
    //logic signed [31:0] next_pc;    
    logic execute_stall;
    logic signed [31:0] data_to_store;
    logic branch_taken_local;
    logic is_nop;

    logic signed [31:0] stored_data;
    rv32i_register_e    memory_rs1;  
    rv32i_register_e    memory_rs2;  
    rv32i_opcode_e      memory_opcode;  
    rv32i_register_e    memory_rd; 
    logic signed [31:0] memory_alu_result;
    logic [2:0]         memory_funct3;
    logic [6:0]         memory_funct7;
    logic signed [31:0] memory_pc;


    logic [1:0] byte_offset;


    rv32i_register_e    writeback_rs1; 
    rv32i_register_e    writeback_rs2; 
    rv32i_opcode_e      writeback_opcode; 
    rv32i_register_e    writeback_rd; 
    logic signed [31:0] writeback_alu_result;
    logic [2:0]         writeback_funct3;
    logic [6:0]         writeback_funct7;
    logic signed [31:0] writeback_pc;

    logic signed [31:0] writeback_processed_write_data;

    /********************************************************************
        Fetch Stage
     ********************************************************************/
    logic load_use_hazard;

    assign load_use_hazard = (memory_opcode == OPCODE_I_TYPE_LOAD) &&
                          (((memory_rd != 0) && (memory_rd == execute_rs1)) ||
                           ((memory_rd != 0) && (memory_rd == execute_rs2)));
    assign fetch_stall   = load_use_hazard; 
    assign decode_stall  = load_use_hazard;
    assign execute_stall = load_use_hazard;

    always_ff @(posedge clk) begin
        if (reset)
            fetch_pc <= reset_pc;
        else if (fetch_stall)
            fetch_pc <= fetch_pc;
        else if (fetch_flush)
            fetch_pc <= execute_alu_result; 
        else
            fetch_pc <= fetch_pc + 4;
    end
    
    assign inst_mem_req.addr     = fetch_pc;
    assign inst_mem_req.do_read  = 4'b1111;
    assign inst_mem_req.valid    = ~fetch_flush; 

    /********************************************************************
        Decode Stage
     ********************************************************************/

    always_ff @(posedge clk) begin
        if (reset) begin
            decode_pc <= reset_pc;
        end else if (decode_stall) begin
            decode_pc <= decode_pc; // Stall: retain the same PC
        end else begin
            decode_pc <= fetch_pc;
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            decode_instruction_prev_clock.raw <= RV32I_NOP;
            decode_stall_prev_clock <= 1'b1;
        end else begin
            decode_instruction_prev_clock.raw <= decode_instruction.raw;
            decode_stall_prev_clock <= decode_stall;
        end
    end

    assign decode_instruction.raw =     (reset) ? RV32I_NOP :
                                        (decode_stall_prev_clock) ? decode_instruction_prev_clock.raw :
                                        (~decode_flush && inst_mem_rsp.valid) ? inst_mem_rsp.data : RV32I_NOP;

    // update execute state registers based on instruction
    always_ff @(posedge clk) begin
        rv32i_instr_t inst_decoded;
        if (reset) begin
            // Pass NOP (I-type) to next stage on reset.
            inst_decoded.raw = RV32I_NOP;
        end else if (decode_stall) begin
            // Hold current execute stage register values
            execute_opcode <= execute_opcode;
            execute_rs1    <= execute_rs1;
            execute_rs2    <= execute_rs2;
            execute_rd     <= execute_rd;
            execute_funct3 <= execute_funct3;
            execute_funct7 <= execute_funct7;
            execute_imm    <= execute_imm;
        end else if (decode_flush) begin
            inst_decoded.raw = RV32I_NOP;
        end else begin
            inst_decoded = decode_instruction;
        end

        case (inst_decoded.raw[6:0]) // opcode bits
            OPCODE_R_TYPE: begin
                execute_opcode   <= inst_decoded.r_type.opcode;
                execute_rs1      <= inst_decoded.r_type.rs1;
                execute_rs2      <= inst_decoded.r_type.rs2;
                execute_rd       <= inst_decoded.r_type.rd;
                execute_funct3   <= inst_decoded.r_type.funct3;
                execute_funct7   <= inst_decoded.r_type.funct7;
                execute_imm      <= 32'd0; // not used in R-type
            end
            OPCODE_I_TYPE_ALU, OPCODE_I_TYPE_LOAD, OPCODE_I_TYPE_JALR: begin
                execute_opcode   <= inst_decoded.i_type.opcode;
                execute_rs1      <= inst_decoded.i_type.rs1;
                execute_rs2      <= ZERO; // not applicable
                execute_rd       <= inst_decoded.i_type.rd;
                execute_funct3   <= inst_decoded.i_type.funct3;
                execute_funct7   <= 7'd0;  // not applicable
                execute_imm      <= $signed({{20{inst_decoded.i_type.imm[11]}}, inst_decoded.i_type.imm});
            end
            OPCODE_S_TYPE: begin
                execute_opcode   <= inst_decoded.s_type.opcode;
                execute_rs1      <= inst_decoded.s_type.rs1;
                execute_rs2      <= inst_decoded.s_type.rs2;
                execute_rd       <= ZERO; // not applicable
                execute_funct3   <= inst_decoded.s_type.funct3;
                execute_funct7   <= 7'd0; // not applicable
                execute_imm      <= $signed({{20{inst_decoded.s_type.imm_11_5[6]}},
                                              inst_decoded.s_type.imm_11_5,
                                              inst_decoded.s_type.imm_4_0});
            end
            OPCODE_B_TYPE: begin
                execute_opcode   <= inst_decoded.b_type.opcode;
                execute_rs1      <= inst_decoded.b_type.rs1;
                execute_rs2      <= inst_decoded.b_type.rs2;
                execute_rd       <= ZERO; // not applicable
                execute_funct3   <= inst_decoded.b_type.funct3;
                execute_funct7   <= 7'd0; // not used
                execute_imm      <= $signed({{19{inst_decoded.b_type.imm_12}},
                                              inst_decoded.b_type.imm_12,
                                              inst_decoded.b_type.imm_11,
                                              inst_decoded.b_type.imm_10_5,
                                              inst_decoded.b_type.imm_4_1,1'b0});
            end
            OPCODE_U_TYPE_LUI, OPCODE_U_TYPE_AUIPC: begin
                execute_opcode   <= inst_decoded.u_type.opcode;
                execute_rd       <= inst_decoded.u_type.rd;
                execute_rs1      <= ZERO; // not applicable
                execute_rs2      <= ZERO; // not applicable
                execute_funct3   <= 3'd0;
                execute_funct7   <= 7'd0;
                execute_imm      <= {inst_decoded.u_type.imm, 12'd0};
            end
            OPCODE_J_TYPE_JAL: begin
                execute_opcode   <= inst_decoded.j_type.opcode;
                execute_rd       <= inst_decoded.j_type.rd;
                execute_rs1      <= ZERO;  // not applicable
                execute_rs2      <= ZERO; // not applicable
                execute_funct3   <= 3'd0;
                execute_funct7   <= 7'd0;
                execute_imm      <= $signed({{11{inst_decoded.j_type.imm_20}},
                                              inst_decoded.j_type.imm_20,
                                              inst_decoded.j_type.imm_19_12,
                                              inst_decoded.j_type.imm_11,
                                              inst_decoded.j_type.imm_10_1, 1'b0});
            end
            default: begin
                execute_opcode   <= inst_decoded.i_type.opcode;
                execute_rs1      <= inst_decoded.i_type.rs1;
                execute_rs2      <= ZERO; // not applicable
                execute_rd       <= inst_decoded.i_type.rd;
                execute_funct3   <= inst_decoded.i_type.funct3;
                execute_funct7   <= 7'd0;
                execute_imm      <= $signed({{20{inst_decoded.i_type.imm[11]}}, inst_decoded.i_type.imm});
            end
        endcase
    end

    /********************************************************************
        Execute Stage
     ********************************************************************/
    logic signed [31:0] forwarded_rs1_val, forwarded_rs2_val;
    always_comb begin
        
        // Forwarding for rs1
        if ((memory_rd != 0) && (memory_rd == execute_rs1) &&
            (memory_opcode == OPCODE_R_TYPE || memory_opcode == OPCODE_I_TYPE_ALU ||
            memory_opcode == OPCODE_U_TYPE_LUI || memory_opcode == OPCODE_U_TYPE_AUIPC))
            forwarded_rs1_val = memory_alu_result;
        else if ((writeback_rd != 0) && (writeback_rd == execute_rs1) &&
                (writeback_opcode == OPCODE_R_TYPE || writeback_opcode == OPCODE_I_TYPE_ALU ||
                writeback_opcode == OPCODE_U_TYPE_LUI || writeback_opcode == OPCODE_U_TYPE_AUIPC))
            forwarded_rs1_val = writeback_alu_result;
        else if ((writeback_rd != 0) && (writeback_rd == execute_rs1) &&  writeback_opcode == OPCODE_I_TYPE_LOAD)
            forwarded_rs1_val = writeback_processed_write_data;
        else
            forwarded_rs1_val = registers[execute_rs1];

        // Forwarding for rs2
        if ((memory_rd != 0) && (memory_rd == execute_rs2) &&
            (memory_opcode == OPCODE_R_TYPE || memory_opcode == OPCODE_I_TYPE_ALU ||
            memory_opcode == OPCODE_U_TYPE_LUI || memory_opcode == OPCODE_U_TYPE_AUIPC))
            forwarded_rs2_val = memory_alu_result;
        else if ((writeback_rd != 0) && (writeback_rd == execute_rs2) &&
                (writeback_opcode == OPCODE_R_TYPE || writeback_opcode == OPCODE_I_TYPE_ALU ||
                writeback_opcode == OPCODE_U_TYPE_LUI || writeback_opcode == OPCODE_U_TYPE_AUIPC))
            forwarded_rs2_val = writeback_alu_result;
        else if ((writeback_rd != 0) && (writeback_rd == execute_rs2) &&  writeback_opcode == OPCODE_I_TYPE_LOAD)
            forwarded_rs2_val = writeback_processed_write_data;
        else
            forwarded_rs2_val = registers[execute_rs2];

        // default assignment
        execute_alu_result = 32'd0;
        branch_taken_local = 1'b0;
        data_to_store = 32'd0;
        case (execute_opcode)
            OPCODE_R_TYPE: begin
                execute_alu_result = opcode_execute_r_type(forwarded_rs1_val, forwarded_rs2_val, rv32i_r_type_funct_e'({execute_funct7, execute_funct3}));
            end
            OPCODE_I_TYPE_ALU: begin
                execute_alu_result = opcode_execute_i_type(forwarded_rs1_val, execute_imm, rv32i_i_type_alu_funct_e'(execute_funct3), execute_imm[11:0]);
            end
            OPCODE_I_TYPE_LOAD:  execute_alu_result = forwarded_rs1_val + execute_imm;
            OPCODE_S_TYPE: begin      
                execute_alu_result = forwarded_rs1_val + execute_imm;
                data_to_store = forwarded_rs2_val << (execute_alu_result[1:0] * 8);
            end
            OPCODE_U_TYPE_LUI:   execute_alu_result = {execute_imm[31:12], 12'd0};
            OPCODE_U_TYPE_AUIPC: execute_alu_result = execute_pc + {execute_imm[31:12], 12'd0};
            OPCODE_B_TYPE: begin
                execute_alu_result = $signed(execute_pc) + $signed(execute_imm); // branch target
                case (rv32i_b_type_funct_e'(execute_funct3))
                    FUNCT_BEQ:  branch_taken_local = (forwarded_rs1_val == forwarded_rs2_val);
                    FUNCT_BNE:  branch_taken_local = (forwarded_rs1_val != forwarded_rs2_val);
                    FUNCT_BLT:  branch_taken_local = (forwarded_rs1_val < forwarded_rs2_val);
                    FUNCT_BGE:  branch_taken_local = (forwarded_rs1_val >= forwarded_rs2_val);
                    FUNCT_BLTU: branch_taken_local = ($unsigned(forwarded_rs1_val) < $unsigned(forwarded_rs2_val));
                    FUNCT_BGEU: branch_taken_local = ($unsigned(forwarded_rs1_val) >= $unsigned(forwarded_rs2_val));
                    default:    branch_taken_local = 1'b0;
                endcase
            end
            OPCODE_J_TYPE_JAL:  execute_alu_result = $signed(execute_pc) + $signed(execute_imm);
            OPCODE_I_TYPE_JALR: begin
                execute_alu_result = ($signed(forwarded_rs1_val) + $signed(execute_imm)) & ~1;
            end
            default:            execute_alu_result = 32'd0;
        endcase

        // Flush when a taken branch occurs or for any JAL/JALR instruction.
        if (!execute_stall && ((execute_opcode == OPCODE_B_TYPE && branch_taken_local) ||
            (execute_opcode == OPCODE_J_TYPE_JAL) ||
            (execute_opcode == OPCODE_I_TYPE_JALR))) begin
            fetch_flush  = 1'b1;
            decode_flush = 1'b1;
        end else begin
            fetch_flush  = 1'b0;
            decode_flush = 1'b0;
        end

        is_nop = (execute_opcode == OPCODE_I_TYPE_ALU) &&
                 (execute_rd == 0) &&
                 (execute_rs1 == 0) &&
                 (execute_imm == 32'd0) &&
                 (execute_funct3 == 3'd0);
    end

    // NEW: Update execute_pc with next_pc; stall if a load/use hazard is detected.
    always_ff @(posedge clk) begin
        if (reset)
            execute_pc <= reset_pc;
        else if (execute_stall)
            execute_pc <= execute_pc; // Stall: retain the same PC
        else
            execute_pc <= decode_pc;
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            // On reset, pass NOP to memory stage
            memory_rs1         <= ZERO;
            memory_rs2         <= ZERO;
            memory_opcode      <= OPCODE_I_TYPE_ALU; // NOP opcode
            memory_rd          <= ZERO;
            memory_alu_result  <= 0;
            memory_funct3      <= 3'd0;
            memory_funct7      <= 7'd0;
            memory_pc          <= reset_pc;
        end else if (execute_stall) begin
            // passing NOP to memory stage when execute is stalled
            memory_rs1         <= ZERO;
            memory_rs2         <= ZERO;
            memory_opcode      <= OPCODE_I_TYPE_ALU;
            memory_rd          <= ZERO;
            memory_alu_result  <= 0;
            memory_funct3      <= 3'd0;
            memory_funct7      <= 7'd0;
            memory_pc          <= execute_pc;
            stored_data <= 0;
        end else begin
            memory_rs1         <= execute_rs1;
            memory_rs2         <= execute_rs2;
            memory_opcode      <= execute_opcode;
            memory_rd          <= execute_rd;
            memory_alu_result  <= execute_alu_result;
            memory_funct3      <= execute_funct3;
            memory_funct7      <= execute_funct7;
            memory_pc          <= execute_pc;    
            stored_data <= data_to_store; 
        end
        
    end

    /********************************************************************
        Memory Stage
     ********************************************************************/

    always_comb begin
        // default assignment
        data_mem_req = memory_io_no_req32;
        byte_offset = memory_alu_result[1:0];
        if (memory_opcode == OPCODE_I_TYPE_LOAD) begin
            data_mem_req.addr    = memory_alu_result;
            data_mem_req.do_read = 4'b1111; // read all, process in writeback before writing back to registers.
            data_mem_req.valid   = 1'b1;
        end else if (memory_opcode == OPCODE_S_TYPE) begin
            data_mem_req.addr  = memory_alu_result;
            data_mem_req.valid = 1'b1;
            data_mem_req.data = stored_data;
            // Outer case on memory_funct3
            case (memory_funct3)
                FUNCT_SB: begin
                    case (byte_offset)
                        2'b00: data_mem_req.do_write = 4'b0001;
                        2'b01: data_mem_req.do_write = 4'b0010;
                        2'b10: data_mem_req.do_write = 4'b0100;
                        2'b11: data_mem_req.do_write = 4'b1000;
                        default: data_mem_req.do_write = 4'b0000;
                    endcase
                end
                FUNCT_SH: begin
                    case (byte_offset)
                        2'b00: data_mem_req.do_write = 4'b0011;
                        2'b01: data_mem_req.do_write = 4'b0110;
                        2'b10: data_mem_req.do_write = 4'b1100;
                        default: data_mem_req.do_write = 4'b0000;
                    endcase
                end
                default: data_mem_req.do_write = 4'b1111; // SW
            endcase
        end
    end

    // pass memory stage values to writeback stage
    always_ff @(posedge clk) begin
        if (reset) begin
            // On reset, pass NOP to writeback stage
            writeback_rs1        <= ZERO;
            writeback_rs2        <= ZERO;
            writeback_opcode     <= OPCODE_I_TYPE_ALU; // NOP opcode
            writeback_rd         <= ZERO;
            writeback_alu_result <= RV32I_NOP;
            writeback_funct3     <= 3'd0;
            writeback_funct7     <= 7'd0;
            writeback_pc         <= reset_pc;
        end else begin
            writeback_rs1       <= memory_rs1;
            writeback_rs2       <= memory_rs2;
            writeback_opcode    <= memory_opcode;
            writeback_rd        <= memory_rd;
            writeback_alu_result<= memory_alu_result;
            writeback_funct3    <= memory_funct3;
            writeback_funct7    <= memory_funct7;
            writeback_pc        <= memory_pc;       // NEW: forward memory_pc to writeback_pc
            // Removed writeback_byte_offset forwarding.
        end
    end

    /********************************************************************
        Writeback Stage
     ********************************************************************/
    logic signed [31:0] register_write_value;
    rv32i_register_e register_write_rd;

    always_comb begin
        case (writeback_opcode)
            OPCODE_I_TYPE_LOAD: begin
                register_write_rd = writeback_rd;
                register_write_value = writeback_processed_write_data;
            end
            OPCODE_R_TYPE,
            OPCODE_I_TYPE_ALU,
            OPCODE_U_TYPE_LUI,
            OPCODE_U_TYPE_AUIPC: begin
                register_write_rd = writeback_rd;
                register_write_value = writeback_alu_result;
            end
            OPCODE_J_TYPE_JAL,
            OPCODE_I_TYPE_JALR: begin
                register_write_rd = writeback_rd;
                register_write_value = writeback_pc + 4;
            end
            default: begin
                register_write_rd = ZERO;
                register_write_value = 32'd0;
                // No writeback for branch or undefined opcodes.
            end
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            // no need to pass data onto next stage. 
        end 
        else if (register_write_rd != ZERO) registers[register_write_rd] <= register_write_value;
    end

    always_comb begin
    if (writeback_opcode == OPCODE_I_TYPE_LOAD && data_mem_rsp.valid) begin
        case (rv32i_i_type_load_funct_e'(writeback_funct3))
        FUNCT_LB: begin
            logic signed [7:0] chosen_byte;
            case (writeback_alu_result[1:0])
                2'b00: chosen_byte = data_mem_rsp.data[7:0];
                2'b01: chosen_byte = data_mem_rsp.data[15:8];
                2'b10: chosen_byte = data_mem_rsp.data[23:16];
                2'b11: chosen_byte = data_mem_rsp.data[31:24];
                default: chosen_byte = 8'd0;
            endcase
            writeback_processed_write_data = {{24{chosen_byte[7]}}, chosen_byte};
        end
        FUNCT_LH: begin
            logic signed [15:0] chosen_half;
            case (writeback_alu_result[1:0])
                2'b00: chosen_half = data_mem_rsp.data[15:0];
                2'b01: chosen_half = data_mem_rsp.data[23:8];
                2'b10: chosen_half = data_mem_rsp.data[31:16];
                default: chosen_half = 16'd0;
            endcase
            writeback_processed_write_data = {{16{chosen_half[15]}}, chosen_half};
        end
        FUNCT_LW:
            writeback_processed_write_data = data_mem_rsp.data;
        FUNCT_LBU: begin
            logic [7:0] chosen_byte;
            case (writeback_alu_result[1:0])
                2'b00: chosen_byte = data_mem_rsp.data[7:0];
                2'b01: chosen_byte = data_mem_rsp.data[15:8];
                2'b10: chosen_byte = data_mem_rsp.data[23:16];
                2'b11: chosen_byte = data_mem_rsp.data[31:24];
                default: chosen_byte = 8'd0;
            endcase
            writeback_processed_write_data = {24'd0, chosen_byte};
        end
        FUNCT_LHU: begin
            logic [15:0] chosen_half;
            case (writeback_alu_result[1:0])
                2'b00: chosen_half = data_mem_rsp.data[15:0];
                2'b01: chosen_half = data_mem_rsp.data[23:8];
                2'b10: chosen_half = data_mem_rsp.data[31:16];
                default: chosen_half = 16'd0;
            endcase
            writeback_processed_write_data = {16'd0, chosen_half};
        end
        default:
            writeback_processed_write_data = 32'd0;
        endcase
    end else begin
        // If not an I_TYPE_LOAD or if data_mem_rsp isn’t ready,
        // hold the previous value or drive 0.
        writeback_processed_write_data = 32'd0;
    end
    end

    /********************************************************************
        Debugging
     ********************************************************************/
/*    
    logic [31:0] debug_cycle_count;

    always_ff @(posedge clk) begin
        if (reset) begin
            $display("[DEBUG] RESET asserted: Setting fetch_pc to reset_pc (%0h)", reset_pc);
            debug_cycle_count <= 32'h0;
        end else begin
            debug_cycle_count <= debug_cycle_count + 1;
        
            // Fetch stage
            if (fetch_stall)
                $display("[DEBUG] Fetch Stage: Stall active, fetch_pc remains %0h", fetch_pc);
            if (fetch_flush)
                $display("[DEBUG] Fetch Stage: Flush active, updating fetch_pc to result of alu (%0h)", execute_alu_result);
            if (!fetch_stall && !fetch_flush)
                $display("[DEBUG] Fetch Stage: fetch_pc = %0h", fetch_pc);

            // Decode stage
            $display("[DEBUG] Decode Stage: Instruction = %0h (raw)", decode_instruction.raw);

            // Forwarding for rs1
            if ((memory_rd != 0) && (memory_rd == execute_rs1) &&
                (memory_opcode == OPCODE_R_TYPE || memory_opcode == OPCODE_I_TYPE_ALU ||
                memory_opcode == OPCODE_U_TYPE_LUI || memory_opcode == OPCODE_U_TYPE_AUIPC))
                $display("[DEBUG]: mem_forwarded_rs1_val : %0h", memory_alu_result);
            else if ((writeback_rd != 0) && (writeback_rd == execute_rs1) &&
                    (writeback_opcode == OPCODE_R_TYPE || writeback_opcode == OPCODE_I_TYPE_ALU ||
                    writeback_opcode == OPCODE_U_TYPE_LUI || writeback_opcode == OPCODE_U_TYPE_AUIPC))
                $display("[DEBUG]: wb_forwarded_rs1_val : %0h", writeback_alu_result);
            else if ((writeback_rd != 0) && (writeback_rd == execute_rs1) &&  writeback_opcode == OPCODE_I_TYPE_LOAD)
                // load types should forward the processed(loaded) data, instead of alu result (which contains address)
                $display("[DEBUG]: load_forwarded_rs1_val : %0h", writeback_processed_write_data);

            // Forwarding for rs1
            if ((memory_rd != 0) && (memory_rd == execute_rs2) &&
                (memory_opcode == OPCODE_R_TYPE || memory_opcode == OPCODE_I_TYPE_ALU ||
                memory_opcode == OPCODE_U_TYPE_LUI || memory_opcode == OPCODE_U_TYPE_AUIPC))
                $display("[DEBUG]: mem_forwarded_rs2_val : %0h", memory_alu_result);
            else if ((writeback_rd != 0) && (writeback_rd == execute_rs2) &&
                    (writeback_opcode == OPCODE_R_TYPE || writeback_opcode == OPCODE_I_TYPE_ALU ||
                    writeback_opcode == OPCODE_U_TYPE_LUI || writeback_opcode == OPCODE_U_TYPE_AUIPC))
                $display("[DEBUG]: wb_forwarded_rs2_val : %0h", writeback_alu_result);
            else if ((writeback_rd != 0) && (writeback_rd == execute_rs2) &&  writeback_opcode == OPCODE_I_TYPE_LOAD)
                // load types should forward the processed(loaded) data, instead of alu result (which contains address)
                $display("[DEBUG]: load_forwarded_rs2_val : %0h", writeback_processed_write_data);
            
            
            // Execute stage
            $display("[DEBUG] Execute Stage: Opcode = %0b, RS1 = x%0d has value of %0h, RS2 = x%0d has value of %0h, RD = x%0d, Imm = %0h, ALU_Result = %0h, execute_pc = %0h", 
                 execute_opcode, execute_rs1, forwarded_rs1_val, execute_rs2, forwarded_rs2_val, execute_rd, execute_imm, execute_alu_result, execute_pc);

            // Memory stage
            $display("[DEBUG] Memory Stage: Opcode = %0b, RD = x%0d, ALU_Result = %0h, Byte_Offset = %0h, PC = %0h, Stored_data = %0h", 
         memory_opcode, memory_rd, memory_alu_result, byte_offset, memory_pc, stored_data);
            if (memory_opcode == OPCODE_S_TYPE)
                $display("[DEBUG] Memory Stage: Data to store = %0h, Address at : %0h", stored_data, memory_alu_result);

            // Writeback stage
            if (writeback_opcode == OPCODE_I_TYPE_LOAD && writeback_rd != ZERO)
                $display("[DEBUG] load: processed_write_data = %0h, into Register x%0d", register_write_value, register_write_rd);
            $display("[DEBUG] Writeback Stage: Opcode = %0b, RD = x%0d, ALU_Result = %0h, Processed_Data = %0h, PC = %0h, Register_write_value : %0h, Register_write_rd : x%0d", 
                    writeback_opcode, writeback_rd, writeback_alu_result, writeback_processed_write_data, writeback_pc, register_write_value, register_write_rd);
                    
            $display ("--------------------------------------------------- %0d", debug_cycle_count);
            
        end

    end
*/

function automatic logic [31:0] opcode_execute_r_type(
    input logic signed [31:0] rs1_val,
    input logic signed [31:0] rs2_val,
    input rv32i_r_type_funct_e funct
);
    logic signed [31:0] result;
    case (funct)
        FUNCT_ADD: result = rs1_val + rs2_val;
        FUNCT_SUB: result = rs1_val - rs2_val;
        FUNCT_SLL: result = rs1_val << rs2_val[4:0];
        FUNCT_SLT: result = (rs1_val < rs2_val) ? 1 : 0;
        FUNCT_SLTU: result = ($unsigned(rs1_val) < $unsigned(rs2_val)) ? 1 : 0;
        FUNCT_XOR: result = rs1_val ^ rs2_val;
        FUNCT_SRL: result = rs1_val >> rs2_val[4:0];
        FUNCT_SRA: result = rs1_val >>> rs2_val[4:0];
        FUNCT_OR: result = rs1_val | rs2_val;
        FUNCT_AND: result = rs1_val & rs2_val;
        default: result = 32'h0;
    endcase
    // $display("R-Type: rs1=%0d, rs2=%0d, result=%0d", rs1_val, rs2_val, result);
    return result;
endfunction

function automatic logic [31:0] opcode_execute_i_type(
    input logic signed [31:0] rs1_val,
    input logic signed [31:0] imm_val,
    input rv32i_i_type_alu_funct_e funct,
    input logic [11:0] imm
);
    logic signed [31:0] result;
    case (funct)
        FUNCT_ADDI: result = rs1_val + imm_val;
        FUNCT_SLTI: result = (rs1_val < imm_val) ? 1 : 0;
        FUNCT_SLTIU: result = ($unsigned(rs1_val) < $unsigned(imm_val)) ? 1 : 0;
        FUNCT_XORI: result = rs1_val ^ imm_val;
        FUNCT_ORI: result = rs1_val | imm_val;
        FUNCT_ANDI: result = rs1_val & imm_val;
        FUNCT_SLLI: result = rs1_val << imm[4:0];
        FUNCT_SRLI_SRAI: result = (imm[11:5] == 7'b0000000) ? (rs1_val >> imm[4:0]) : (rs1_val >>> imm[4:0]);
        default: result = 32'h0;
    endcase
    if (funct == FUNCT_SLLI || funct == FUNCT_SRLI_SRAI) begin
        // $display("I-Type: rs1=%0d, imm=%0d, result=%0d", rs1_val, imm[4:0], result);
    end else begin
        // $display("I-Type: rs1=%0d, imm=%0d, result=%0d", rs1_val, imm_val, result);
    end
    return result;
endfunction

endmodule    
`endif
