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


    /*   Alu signal lists   */
    logic [SEW_MAX_WIDTH-1:0] v2_reg_val    ;
    logic [SEW_MAX_WIDTH-1:0] x2_reg_val    ;
    logic [SEW_MAX_WIDTH-1:0] imm_val       ; 
    logic [SEW_MAX_WIDTH-1:0] alu_elem_2    ;
    logic [SEW_MAX_WIDTH-1:0] imm_val       ;

    logic [SEW_MAX_WIDTH-1:0] v1_reg_val    ;
    logic [SEW_MAX_WIDTH-1:0] alu_elem_1    ;
    logic                     alu_vld_op    ;
    logic                     alu_vld       ;

    logic [SEW_MAX_WIDTH-1:0] alu_result;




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


    // #########################################
    // ###       Vector Register File        ###
    // #########################################
    vreg_file #(
        .NUM_REG_FILES(16),
        .SEW_MAX_WIDTH(64)
    ) vec_reg(
        .clk                (clk),
        .resetn             (resetn),
        .i_sew              (vector_csr_val.vtype[5:3]),
        .i_v1               (),
        .i_v2               (),
        .i_vd               (),
        .i_reg_write        (),
        .i_reg_start        (),
        .i_stop_write       ()
    );

    //TODO: declare other execution units


    // Mux layer to feed into the ALU unit

    /**
                ALU Units
    */

    alu_control_seqr alu_controller(
        .clk                (clk),
        .resetn             (resetn),
        .load               (),
        .o_alu_free         (),
        .o_vec_source1      (),
        .o_vec_source2      (),
        .o_vec_dest         (),
        .o_funct6           (),
        .o_immediate        (),
        .o_x_val            (),
        .i_instr            ()
    );


    // element 2 selector, its output feeds into the ALU execution portion
    mux_4_to_1 # (
        .XLEN(SEW_MAX_WIDTH)
    )alu_elem_mux_2(
        .a          (v2_reg_val)            ,
        .b          (x2_reg_val)            ,
        .c          (imm_val)               ,
        .d          ('0)                    , // inject null values
        .select     ()                      , // comes from the alu sequencer
        .out        (alu_elem_2)
    );

    mux_2_to_1 #(
        .XLEN(SEW_MAX_WIDTH)
    ) alu_elem_mux_1(
        .x          (v1_reg_val)            ,
        .y          ('0)                    ,
        .select     ()                      , // disable the execution
        .out        (alu_elem_1)
    );


    mux_2_to_1 #(
        .XLEN(1)
    ) valid_op_mux(
        .x          (alu_vld_op)            ,
        .y          ('0)                    ,
        .select     ()                      , // disable the execution (invalidate incoming counters)
        .out        (alu_vld)
    );



    // flop the immediate value
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin
            imm_val <= '0;
        end
        else begin
            imm_val <= '0;
        end
    end



    // Execution Unit
    alu_pu VEC_EXEC(
        .in1        (alu_elem_1),
        .in2        (alu_elem_2),
        .funct6     (),
        .i_sew      (vector_csr_val.vec_csr_vtype[5:3]),
        .Result     (alu_result)
    );

endmodule
