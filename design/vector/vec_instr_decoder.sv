/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 18_11_2026
-- Description: This is the instruction decoder responsible for figuring out
-- which controller to enable, also responsible for checking if there is a
-- TODO: checker, if it can be chained...it will be chained
-- right now this is a dumb forwarder to get a proof of concept 
------------------------------------------------------------------------------*/

import vector_package::*;
module vec_instr_decoder #(
    parameter SEW_MAX_WIDTH=64
) (
    input               clk                 ,
    input               resetn              ,
    input [31:0]        i_instruction       ,
    input [XLEN-1:0]    i_rs1_val           ,
    input [XLEN-1:0]    i_rs2_val           ,
    input               i_instr_valid       ,

    input               vec_csr_written     ,
    output logic        en_vec_csr          ,
    output logic [XLEN-1:0] o_csr_val       , 
    input vcsr_st       in_vec_csrs         ,

    output              o_vec_unit_busy     ,
    output vec_instr_t  o_instr             ,
    
    // signals coming from small controllers
    input               i_alu_free          ,
    output logic [31:0] vtypei              ,

    output [XLEN-1:0]   scalar_out          ,
    output [11:0]       reg_num             ,
    output [XLEN-1:0]   o_AVL               ,
    output              o_load_alu          ,
    output logic [4:0]  o_vdest_sel          ,

    // control signals to orchestrate the vector units
    output [1:0] o_vreg_file_op1            ,
    output [1:0] o_vreg_file_op2            
);

    logic [5:0] funct6;
    logic [2:0] funct3;

    // storing the necessary context for starting an instruction
    logic [31:0] curr_instr ;
    logic write_to_alu      ;
    logic [6:0]     instr_opcode;

    logic [XLEN-1:0] rs1_val;
    logic [XLEN-1:0] rs2_val;


    // instruction has not finished implementation
    logic vec_unit_busy     ;

    logic [10:0]    zimm;
    logic [4:0]     uimm;

    logic [4:0] scalar_reg;
    logic [11:0] csr_num;

    logic [XLEN-1:0] AVL;


    // Vector top level decoder deceiding on what instruction it is currently processing
    always_ff @( posedge clk or negedge resetn ) begin
        if(~resetn) curr_instr <= '0;
        else begin
            if(i_instr_valid && ~vec_unit_busy) begin 
                curr_instr <= i_instruction;
                rs1_val <= i_rs1_val;
                rs2_val <= i_rs2_val; 
            end
            else begin
                curr_instr <= '0;
                rs1_val <= rs1_val;
                rs2_val <= rs2_val; 
            end
        end
    end

    // decode instruction to find out destination
    assign instr_opcode = curr_instr[6:0]       ;
    assign funct3       = curr_instr[14:12]     ;
    assign zimm         = curr_instr[30:20]     ;
    assign uimm         = curr_instr[19:15]     ;
    assign scalar_reg   = curr_instr[11:7]      ; // this will be the output to the scalar reg
    assign csr_num      = curr_instr[31:20]     ;
    assign reg_num      = csr_num               ;


    // code to clear the vector unit busy once the execution unit is done
    // TODO: need to update it to make it work with more than one operation
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) vec_unit_busy <= '0;
        else begin
            case (instr_opcode)
                // 7'b0000111:
                // 7'b0000111:
                // 7'b0000111:
                7'b1010111: begin
                    if(~vec_csr_written)    vec_unit_busy <= 1'b1;
                    else                    vec_unit_busy <= 1'b0; 
                end     

                // these are the ZiCSR instructions
                7'b1110111: begin
                    if(~vec_csr_written) begin    
                        vec_unit_busy <= 1'b1; 

                    end
                    else begin 
                        vec_unit_busy <= 1'b0;
                    end
                end
                default: vec_unit_busy <= '0; // default state when there is no instruction
            endcase
        end
    end



    // these need to be done combinationally as this will be held till the instruction
    // has finished execution
    assign o_instr.funct6   = curr_instr[31:25];
    assign o_instr.funct3   = curr_instr[14:12];
    assign o_instr.vs1      = curr_instr[19:15];
    assign o_instr.vs2      = curr_instr[24:20];
    assign o_instr.rs1      = curr_instr[19:15];
    assign o_instr.imm      = curr_instr[19:15]; 


    // writing to the alu block
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin
            write_to_alu <= '0;            
        end
        else begin
            if(i_alu_free)  write_to_alu <= 1'b1;
            else            write_to_alu <= 1'b0;
        end
    end    
    
    
    // accessing the csr block
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) en_vec_csr <= '0;
        else  begin
            if(instr_opcode == 7'b1110111) en_vec_csr <= 1'b1; 
            else en_vec_csr <= 1'b0;
        end
    end

    // managing the output coming from the csr block
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) o_csr_val <= '0;
        else begin
            if(vec_csr_written) begin
                case (csr_num)
                    12'h008: o_csr_val <= in_vec_csrs.vec_csr_vstart;
                    12'h009: o_csr_val <= in_vec_csrs.vec_csr_vxsat;
                    12'h00A: o_csr_val <= in_vec_csrs.vec_csr_vxrm;
                    12'h00F: o_csr_val <= in_vec_csrs.vec_csr_vcsr;
                    12'hC20: o_csr_val <= in_vec_csrs.vec_csr_vl;
                    12'hC21: o_csr_val <= in_vec_csrs.vec_csr_vtype;
                    12'hC22: o_csr_val <= in_vec_csrs.vec_csr_vlenb;
                    default: o_csr_val <= '0;
                endcase
            end
            else o_csr_val <= '0;
        end
    end


    // to lock in the AVL value
    // NOTE: this code will simplify on integration because funct3 with no 111 doesnt even make it 
    // into this RTL
    logic [1:0] vec_reg_sel_src_1;
    logic [1:0] vec_reg_sel_src_2;

    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin 
            AVL <= '0;
            vtypei <= '0; 
            vec_reg_sel_src_1 <= '0;
            vec_reg_sel_src_2 <= '0;
            o_vdest_sel <= '0;
        end
        else begin
            if(instr_opcode == 7'b1010111 && funct3 == 3'b111) begin
                if(~curr_instr[31]) begin 
                    AVL <= rs1_val; 
                    vtypei = {21'b0,zimm[10:0]};
                end
                else begin
                    if(curr_instr[30:25] == '0) begin 
                        AVL <= rs1_val; 
                        vtypei = rs2_val;
                    end
                    else  begin 
                        AVL <= {27'h0, uimm}; 
                        vtypei = {22'b0, zimm[9:0]};
                    end
                end
            end
            // this means its an arithmetic instruction need to latch the mux select lines
            else begin
                if(instr_opcode == 7'b1010111) begin
                    o_vdest_sel <= curr_instr[11:7];
                    case (funct3)
                        3'b001: begin 
                            vec_reg_sel_src_1 <= '0;
                            vec_reg_sel_src_2 <= '0;
                        end
                        3'b010: begin 
                            vec_reg_sel_src_1 <= '0;
                            vec_reg_sel_src_2 <= '0; 
                        end
                        3'b011: begin 
                            vec_reg_sel_src_1 <= '0;
                            vec_reg_sel_src_2 <= '0; 
                        end
                    endcase
                end
            end
        end
    end


    assign o_vreg_file_op1 = vec_reg_sel_src_1;
    assign o_vreg_file_op2 = vec_reg_sel_src_2;


    assign o_vec_unit_busy = vec_unit_busy;

    assign o_load_alu = write_to_alu;
    assign scalar_out = rs1_val;
    assign o_AVL = AVL;
    
endmodule
