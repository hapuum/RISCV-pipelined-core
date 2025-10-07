`ifndef _core_v
`define _core_v
`include "system.sv"
`include "base.sv"
`include "memory_io.sv"
`include "memory.sv"
`include "lab1_refactored.sv"

module core(
    input logic       clk
    ,input logic      reset
    ,input logic      [`word_address_size-1:0] reset_pc
    ,output memory_io_req   inst_mem_req
    ,input  memory_io_rsp   inst_mem_rsp
    ,output memory_io_req   data_mem_req
    ,input  memory_io_rsp   data_mem_rsp
    );

typedef enum {
    stage_fetch
    ,stage_decode
    ,stage_execute
    ,stage_mem
    ,stage_writeback
}   stage;

logic         branch_taken;
logic signed [31:0] branch_offset;
logic signed [31:0] jump_offset;

stage   current_stage;
rv32i_instr_t instr;
word    pc;
logic signed [31:0] registers [0:31];

always_ff @(posedge clk) begin
    registers[0] <= 32'b0;
end

logic signed [31:0] alu_result;
logic signed [31:0] rs1_val;
logic signed [31:0] rs2_val;
logic signed [31:0] imm_val_i;
logic signed [31:0] imm_val_s;
logic [1:0] byte_offset;

// refactored to assign statements
/*
always_comb begin
    if (current_stage == stage_fetch) begin
        inst_mem_req.addr = pc;
        inst_mem_req.do_read  = 4'b1111;
        inst_mem_req.valid = true;
    end else begin
        inst_mem_req.addr = '0;
        inst_mem_req.do_read  = 4'b0000;
        inst_mem_req.valid = false;
    end
end
*/
assign inst_mem_req.addr = pc;
assign inst_mem_req.valid = inst_mem_rsp.ready && (stage_fetch == current_stage);
assign inst_mem_req.do_read = (stage_fetch == current_stage) ? 4'b1111 : 0;

// Add data memory request assignments
always_comb begin
    data_mem_req.addr = alu_result;
    data_mem_req.valid = (current_stage == stage_mem) && (instr.i_type.opcode == OPCODE_I_TYPE_LOAD || instr.s_type.opcode == OPCODE_S_TYPE);
    data_mem_req.do_read = (instr.i_type.opcode == OPCODE_I_TYPE_LOAD) ? 4'b1111 : 4'b0000;
    data_mem_req.data = 32'h0;
    data_mem_req.do_write = 4'b0000;
    if (current_stage == stage_mem && instr.s_type.opcode == OPCODE_S_TYPE) begin
        data_mem_req.data = registers[instr.s_type.rs2] << byte_offset * 8;
        case (rv32i_s_type_funct_e'(instr.s_type.funct3))
            FUNCT_SB: begin
                case (byte_offset)
                    2'b00: data_mem_req.do_write = 4'b0001;
                    2'b01: data_mem_req.do_write = 4'b0010;
                    2'b10: data_mem_req.do_write = 4'b0100;
                    2'b11: data_mem_req.do_write = 4'b1000;
                endcase
            end
            FUNCT_SH: begin
                case (byte_offset)
                    2'b00: data_mem_req.do_write = 4'b0011;
                    2'b01: data_mem_req.do_write = 4'b0110;
                    2'b10: data_mem_req.do_write = 4'b1100;
                    default: data_mem_req.do_write = 4'b0000; // invalid case
                endcase
            end
            FUNCT_SW: data_mem_req.do_write = 4'b1111;
            default: data_mem_req.do_write = 4'b0000; // WAITING ON ED RESPONSE. This might be invalid case OR this might require extra processing.
        endcase
    end
end

task automatic write_register(
    input logic [4:0] rd,
    input logic signed [31:0] value
);
    if (rd != 0) begin
        registers[rd] <= value;
    end
endtask

always @(posedge clk) begin
    if (reset) begin
        pc <= reset_pc;
        for (int i = 0; i < 32; i++) begin
            registers[i] <= 32'h0;
        end
    end

    if (current_stage == stage_writeback) begin
        case (instr.raw[6:0])
            OPCODE_B_TYPE: begin
                  if (branch_taken) begin
                      // $display("Branch taken: PC=%0h + Offset=%0h", pc, branch_offset);
                      pc <= alu_result;
                  end
                  else begin
                      // $display("Branch not taken: PC=%0h + 4", pc);
                      pc <= pc + 4;
                  end
              end
              OPCODE_J_TYPE_JAL: begin
                  // $display("JAL: rd=%0d, storing return addr=%0h, jump offset=%0h", 
                  //          instr.j_type.rd, pc + 4, alu_result);
                  write_register(instr.j_type.rd, pc + 4);
                  pc <= alu_result;
              end
              OPCODE_I_TYPE_JALR: begin
                  // $display("JALR: rd=%0d, storing return addr=%0h, computed target=%0h (aligned)", 
                  //          instr.i_type.rd, pc + 4, alu_result);
                  write_register(instr.i_type.rd, pc + 4);
                  pc <= $signed(alu_result) & ~1; // zero-out LSB for alignment
              end
              default: begin
                  // $display("Default PC update: PC=%0h + 4", pc);
                  pc <= pc + 4;
              end
        endcase
    end
end

always @(posedge clk) begin
    if (reset)
        current_stage <= stage_fetch;
    else begin
        case (current_stage)
            stage_fetch:
                current_stage <= stage_decode;
            stage_decode: begin
                if (inst_mem_rsp.valid) begin
                    instr.raw = inst_mem_rsp.data;
                    //print_instruction(pc, instr.raw);
                    current_stage <= stage_execute;
                end
            end
            stage_execute: begin
                rs1_val = $signed(registers[instr.r_type.rs1]);
                rs2_val = $signed(registers[instr.r_type.rs2]);
                imm_val_i = $signed({{20{instr.i_type.imm[11]}}, instr.i_type.imm});
                imm_val_s = $signed({{20{instr.s_type.imm_11_5[6]}}, instr.s_type.imm_11_5, instr.s_type.imm_4_0});
                
                case (instr.r_type.opcode) 
                    OPCODE_R_TYPE: begin
                        alu_result = opcode_execute_r_type(rs1_val, rs2_val, rv32i_r_type_funct_e'({instr.r_type.funct7, instr.r_type.funct3}));
                    end
                    OPCODE_I_TYPE_ALU: begin
                        alu_result = opcode_execute_i_type(rs1_val, imm_val_i, rv32i_i_type_alu_funct_e'(instr.i_type.funct3), instr.i_type.imm);
                    end
                    OPCODE_I_TYPE_LOAD: begin
                        alu_result = rs1_val + imm_val_i;
                    end
                    OPCODE_S_TYPE: begin
                        alu_result = rs1_val + imm_val_s;
                    end
                    OPCODE_U_TYPE_LUI: begin
                        alu_result = {instr.u_type.imm, 12'b0};
                    end
                    OPCODE_U_TYPE_AUIPC: begin
                        alu_result = pc + {instr.u_type.imm, 12'b0};
                    end
                    OPCODE_B_TYPE: begin
                        // Compute branch offset from B-type fields.
                        branch_offset = $signed({{19{instr.b_type.imm_12}}, instr.b_type.imm_12,
                                            instr.b_type.imm_11, instr.b_type.imm_10_5,
                                            instr.b_type.imm_4_1, 1'b0});
                        // Evaluate branch condition.
                        case (rv32i_b_type_funct_e'(instr.b_type.funct3))
                            FUNCT_BEQ:  branch_taken = (registers[instr.b_type.rs1] == registers[instr.b_type.rs2]);
                            FUNCT_BNE:  branch_taken = (registers[instr.b_type.rs1] != registers[instr.b_type.rs2]);
                            FUNCT_BLT:  branch_taken = ($signed(registers[instr.b_type.rs1]) < $signed(registers[instr.b_type.rs2]));
                            FUNCT_BGE:  branch_taken = ($signed(registers[instr.b_type.rs1]) >= $signed(registers[instr.b_type.rs2]));
                            FUNCT_BLTU: branch_taken = ($unsigned(registers[instr.b_type.rs1]) < $unsigned(registers[instr.b_type.rs2]));
                            FUNCT_BGEU: branch_taken = ($unsigned(registers[instr.b_type.rs1]) >= $unsigned(registers[instr.b_type.rs2]));
                            default:    branch_taken = 1'b0;
                        endcase
                        // $display("B-Type Debug: rs1=%0d, rs2=%0d, offset=%0h, branch_taken=%b",
                        //          registers[instr.b_type.rs1],
                        //          registers[instr.b_type.rs2],
                        //          branch_offset,
                        //          branch_taken);
                        alu_result = pc + branch_offset; // Not used for branch operations.
                    end
                    OPCODE_J_TYPE_JAL: begin
                        // Compute jump offset as defined by J-type instruction.
                        jump_offset = $signed({{11{instr.j_type.imm_20}}, instr.j_type.imm_20,
                                        instr.j_type.imm_19_12, instr.j_type.imm_11,
                                        instr.j_type.imm_10_1, 1'b0});
                        alu_result = $signed(pc) + jump_offset;
                    end
                    OPCODE_I_TYPE_JALR: begin
                        alu_result = rs1_val + imm_val_i;
                    end
                    default: alu_result = 32'h0;
                endcase
                byte_offset = alu_result[1:0];
                current_stage <= stage_mem;
            end
            stage_mem: begin
                if (instr.s_type.opcode == OPCODE_S_TYPE) begin
                    // $display("S-Type: rs2=%0d, rs1=%0d, imm=%0d", instr.s_type.rs2, instr.s_type.rs1, imm_val_s);
                end
                current_stage <= stage_writeback;
            end
            stage_writeback: begin
                logic signed [7:0] chosen_data_byte;
                logic signed [15:0] chosen_data_halfword;
                case (instr.r_type.opcode)
                    OPCODE_I_TYPE_LOAD: begin
                        if (data_mem_rsp.valid) begin
                            // $display("I-Type Load: rd=%0d, rs1=%0d, imm=%0d", instr.i_type.rd, instr.i_type.rs1, instr.i_type.imm);
                            case (rv32i_i_type_load_funct_e'(instr.i_type.funct3))
                                FUNCT_LB: begin
                                    case (byte_offset)
                                        2'b00: chosen_data_byte = data_mem_rsp.data[7:0];
                                        2'b01: chosen_data_byte = data_mem_rsp.data[15:8];
                                        2'b10: chosen_data_byte = data_mem_rsp.data[23:16];
                                        2'b11: chosen_data_byte = data_mem_rsp.data[31:24];
                                    endcase
                                    write_register(instr.i_type.rd, $signed({{24{chosen_data_byte[7]}}, chosen_data_byte}));
                                    // $display("Chosen Data Byte: %0d", chosen_data_byte);
                                end
                                FUNCT_LH: begin
                                    case (byte_offset)
                                        2'b00: chosen_data_halfword = data_mem_rsp.data[15:0];
                                        2'b01: chosen_data_halfword = data_mem_rsp.data[23:8];
                                        2'b10: chosen_data_halfword = data_mem_rsp.data[31:16];
                                        default: chosen_data_halfword = 16'h0; // invalid case unless can wrap around to next row.
                                    endcase
                                    write_register(instr.i_type.rd, $signed({{16{chosen_data_halfword[15]}}, chosen_data_halfword}));
                                    // $display("Chosen Data Halfword: %0d", chosen_data_halfword);
                                end
                                FUNCT_LW: write_register(instr.i_type.rd, data_mem_rsp.data);
                                FUNCT_LBU: begin
                                    case (byte_offset)
                                        2'b00: chosen_data_byte = data_mem_rsp.data[7:0];
                                        2'b01: chosen_data_byte = data_mem_rsp.data[15:8];
                                        2'b10: chosen_data_byte = data_mem_rsp.data[23:16];
                                        2'b11: chosen_data_byte = data_mem_rsp.data[31:24];
                                    endcase
                                    write_register(instr.i_type.rd, {24'b0, chosen_data_byte});
                                    // $display("Chosen Data Byte (Unsigned): %0d", chosen_data_byte);
                                end
                                FUNCT_LHU: begin
                                    case (byte_offset)
                                        2'b00: chosen_data_halfword = data_mem_rsp.data[15:0];
                                        2'b01: chosen_data_halfword = data_mem_rsp.data[23:8];
                                        2'b10: chosen_data_halfword = data_mem_rsp.data[31:16];
                                        default: chosen_data_halfword = 16'h0; // invalid case
                                    endcase
                                    write_register(instr.i_type.rd, {16'b0, chosen_data_halfword});
                                    // $display("Chosen Data Halfword (Unsigned): %0d", chosen_data_halfword);
                                end
                                default: write_register(instr.i_type.rd, 32'h0);
                            endcase
                        end
                    end
                    OPCODE_R_TYPE: begin
                        write_register(instr.r_type.rd, alu_result);
                    end
                    OPCODE_I_TYPE_ALU: begin
                        write_register(instr.i_type.rd, alu_result);
                    end
                    OPCODE_U_TYPE_LUI: begin
                        write_register(instr.u_type.rd, alu_result);
                        // $display("U-Type LUI: rd=%0d, imm=%0d, loaded_value=%0d", instr.u_type.rd, instr.u_type.imm, alu_result);
                    end
                    OPCODE_U_TYPE_AUIPC: begin
                        write_register(instr.u_type.rd, alu_result);
                        // $display("U-Type AUIPC: rd=%0d, imm=%0d, pc = %0d", instr.u_type.rd, instr.u_type.imm, pc);
                    end
                    OPCODE_B_TYPE: begin
                        // no register writeback
                    end
                    OPCODE_J_TYPE_JAL: begin
                        write_register(instr.j_type.rd, pc + 4);
                    end
                    OPCODE_I_TYPE_JALR: begin
                        write_register(instr.i_type.rd, pc + 4);
                    end
                    default: begin
                        // Handle other cases if necessary
                    end
                endcase
                current_stage <= stage_fetch;
            end
            default: begin
                /*
                $display("Should never get here");
                */
                current_stage <= stage_fetch;
            end
        endcase
    end
end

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
        FUNCT_SLTU: result = (rs1_val < rs2_val) ? 1 : 0;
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
