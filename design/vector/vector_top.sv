/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq
-- Date: 20_11_2026
-- Description: This is the vector top  
------------------------------------------------------------------------------*/

import vector_package::*;
module vector_top #(
    parameter SEW_MAX_WIDTH=64
)(
    input clk,
    input resetn,
    
    // the info coming from the scalar core
    input [31:0] i_instr,
    input [XLEN-1:0] i_rs1  ,
    input [XLEN-1:0] i_rs2 ,
    input i_instr_valid     ,
    output vec_unit_busy    

);

    // these are the values given to other blocks
    vcsr_st vector_csr_val;
    vec_instr_t vec_instruction;
    
    // CSR block level signals
    logic csr_done;
    logic csr_en    ;
    logic [XLEN-1:0] csr_write_in;
    logic [11:0] reg_num;

    logic [XLEN-1:0] AVL_VAL;
    logic [XLEN-1:0] vtypei;


    // TODO: need to figure out how this thing will control chaining
    // #########################################
    // ###       Vector Instr Decoder        ###
    // #########################################
    vec_instr_decoder #(
        .SEW_MAX_WIDTH(SEW_MAX_WIDTH)
    ) vec_dec(
        .clk                    (clk),
        .resetn                 (resetn),
        .i_instruction          (i_instr),
        .i_rs1_val              (i_rs1),
        .i_rs2_val              (i_rs2),
        .i_instr_valid          (i_instr_valid),
        .vec_csr_written        (csr_done),
        .en_vec_csr             (csr_en),
        .scalar_out             (csr_write_in),
        .o_csr_val              (csr),
        .reg_num                (reg_num),
        .in_vec_csrs            (vector_csr_val),
        .o_vec_unit_busy        (vec_unit_busy),
        .o_instr                (vec_instruction),
        .i_alu_done             (),
        .i_alu_free             (),
        .i_csr_done             (),
        .vtypei                 (vtypei),
        .o_load_alu             (),
        .o_AVL                  (AVL_VAL)
    );



    
    // #########################################
    // ###         Vector CSR block          ###
    // #########################################
    vec_csr_block  vcsr_blk (
        .clk                (clk),
        .resetn             (resetn),
        .instr_funct3       (vec_instruction.funct3),
        .vtypei             (vtypei),
        .i_AVL              (AVL_VAL),
        .addr_in            (reg_num),
        .data_in            (csr_write_in),
        .i_csr_en           (csr_en),
        .o_done             (csr_done),
        .out_vec_csr        (vector_csr_val)
    );


    //TODO: declare other execution units



endmodule