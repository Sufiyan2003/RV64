/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 29_11_2026
-- Description: This is the control decoder for the ALU, it will be used to flop
-- the current instructions opcodes and funct3, once sets the alu will start working
-- on the operands
------------------------------------------------------------------------------*/

import vector_package::*;
module alu_control_seqr
(
    input                       clk                 ,
    input                       resetn              ,
    input                       load                ,
    output                      o_alu_free          ,
    input  [XLEN-1:0]           vl                  ,
    output vec_instr_t          o_alu_dec           ,
    output                      o_dis_reg_wr        ,
    input                       i_alu_valid_out     ,
    output logic                alu_write_to_reg    ,

    input vec_instr_t           i_instr   
);

    vec_instr_t pending_instr                   ;


    assign o_alu_dec = pending_instr            ;

    // use a counter to keep track of how many values are left to be processed
    logic [XLEN-1:0]    cnt                     ;
    logic               reg_write_dis           ;
    logic [XLEN-1:0]    reg_incr                ;
    logic               vreg_fin                ;

    // this block is to store the instruction details to pass to the ALU
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin
            pending_instr.funct6  <= '0;
            pending_instr.opcode  <= '0;
            pending_instr.rs1     <= '0;
            pending_instr.vs1     <= '0;
            pending_instr.vs2     <= '0;
            pending_instr.vd      <= '0;
            reg_incr              <= '0;
        end
        else begin
            if(load) begin
                pending_instr.funct6    <= i_instr.funct6   ;
                pending_instr.opcode    <= i_instr.opcode   ;
                pending_instr.rs1       <= i_instr.rs1      ;
                pending_instr.vs1       <= i_instr.vs1      ;
                pending_instr.vs2       <= i_instr.vs2      ;
                pending_instr.vd        <= i_instr.vd       ;
                pending_instr.imm       <= i_instr.imm      ;
            end
            else begin
                pending_instr.funct6    <= pending_instr.funct6 ;
                pending_instr.opcode    <= pending_instr.opcode ;
                pending_instr.rs1       <= pending_instr.rs1    ;
                pending_instr.vs1       <= pending_instr.vs1    ;
                pending_instr.vs2       <= pending_instr.vs2    ;
                pending_instr.vd        <= pending_instr.vd     ;
                pending_instr.imm       <= pending_instr.imm    ;
            end
        end
    end

    // blocks need to drive write vector reg file
    always_comb begin
        if(i_alu_valid_out && (cnt != vl))  alu_write_to_reg = 1;
        else                                alu_write_to_reg = 0;
    end

    always_ff @( posedge clk or negedge resetn ) begin
        if(~resetn) begin
            cnt <= '0               ;
            reg_write_dis <= '0     ;
        end
        else begin
            if(load) begin 
                cnt <= '0           ;
            end
            else begin
                if(i_alu_valid_out) cnt <= cnt + 1  ;
                else                cnt <= cnt      ;
            end
        end
    end

    // need a block to somehow make sure the the LMUL is sufficient
    assign vreg_fin     = (cnt == vl)       ;
    assign o_alu_free   = vreg_fin;
    assign o_dis_reg_wr = reg_write_dis     ;

    // need to have a counter available to check if the operation is finished or not


endmodule
