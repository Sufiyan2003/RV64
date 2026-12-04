/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq
-- Date: 20_11_2026
-- Description: This is the vector top  
-- TODO: Later to be named Lane top (currently constructing the lane arch)
------------------------------------------------------------------------------*/

import vector_package::*;
module vector_top #(
    parameter SEW_MAX_WIDTH=64
)(
    input               clk                  ,
    input               resetn               ,
    
    // the info coming from the scalar core
    input [31:0]        i_instr             ,
    input [XLEN-1:0]    i_rs1               ,
    input [XLEN-1:0]    i_rs2               ,
    input               i_instr_valid       ,
    input [SEW_MAX_WIDTH-1:0] i_vlsu_in     ,
    input               i_vlsu_in_vld       ,
    output              vec_unit_busy    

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

    logic [SEW_MAX_WIDTH-1:0] v1_reg_val    ;
    logic [SEW_MAX_WIDTH-1:0] alu_elem_1    ;
    logic                     alu_vld_op    ;
    logic                     alu_vld       ;

    logic [SEW_MAX_WIDTH-1:0] alu_result    ;
    logic                     instr_alu_load;

    
    // per unit signals
    vec_instr_t alu_signals                 ;



    logic       dis_alu_write               ;
    logic       alu_valid_out               ;
    logic [1:0] vreg_src1_sel;
    logic [1:0] vreg_src2_sel;
    logic [4:0] vd_val  ;

    logic alu_done;



    // TODO: need to figure out how this thing will control chaining
    // #########################################
    // ###       Vector Instr Decoder        ###
    // #########################################
    vec_instr_decoder #(
        .SEW_MAX_WIDTH(SEW_MAX_WIDTH)
    ) vec_dec(
        .clk                    (clk)               ,
        .resetn                 (resetn)            ,
        .i_instruction          (i_instr)           ,
        .i_rs1_val              (i_rs1)             ,
        .i_rs2_val              (i_rs2)             ,
        .i_instr_valid          (i_instr_valid)     ,
        .vec_csr_written        (csr_done)          ,
        .en_vec_csr             (csr_en)            ,
        .scalar_out             (csr_write_in)      ,
        .o_csr_val              (csr)               ,
        .reg_num                (reg_num)           ,
        .in_vec_csrs            (vector_csr_val)    ,
        .o_vec_unit_busy        (vec_unit_busy)     ,
        .o_instr                (vec_instruction)   ,
        .i_alu_free             (alu_done)          ,
        .vtypei                 (vtypei)            ,
        .o_load_alu             (instr_alu_load)    ,

        // mux selection line
        .o_vreg_file_op1        (vreg_src1_sel)     ,
        .o_vreg_file_op2        (vreg_src2_sel)     ,
        .o_vdest_sel            (vd_val)            ,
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


    // need to have a mux to deceide where the input is coming from (managed by the instr decoder)    
    /*************************************************
        Mux layer to deceide which operands will be
        forwarded to the execution units
    **************************************************/

    logic [4:0] v1_source   ;
    logic [4:0] v2_source   ;
    logic [4:0] vd_dest     ;
    logic alu_wr_to_reg     ;

    logic [SEW_MAX_WIDTH-1:0] alu_immediate_q;
    logic [SEW_MAX_WIDTH-1:0] imm_q;

    // register the alu immediate coming from the control sequencer
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) alu_immediate_q <= '0;
        else        alu_immediate_q <= alu_signals.imm;
    end


    always_comb begin
        case (vreg_src1_sel)
            2'b00: v1_source = alu_signals.vs1;
            2'b01: v1_source = 0;
            2'b10: v1_source = 0;
            2'b11: v1_source = 0;
        endcase
    end

    always_comb begin
        case (vreg_src2_sel)
            2'b00: v2_source = alu_signals.vs2;
            2'b01: v2_source = 0;
            2'b10: v2_source = 0;
            2'b11: v2_source = 0;
        endcase
    end

    // currently only one instruction is going to be processed
    assign vd_dest = vd_val;

    // block to accept the vlsu element
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin
            
        end
        else begin
            if(i_vlsu_in_vld)
        end
    end




    // #########################################
    // ###       Vector Register File        ###
    // #########################################
    logic [SEW_MAX_WIDTH-1:0] v2_op;
    logic [SEW_MAX_WIDTH-1:0] v1_op;

    vreg_file vec_reg(
        .clk                (clk)                                   ,
        .resetn             (resetn)                                ,
        .i_sew              (vector_csr_val.vec_csr_vtype[5:3])     ,
        .i_write_val        ()                                      ,
        .i_v1               (v1_source)                             ,
        .i_v2               (v2_source)                             ,
        .i_vd               (alu_signals.vd)                        ,
        .i_reg_write        ()                                      ,
        .i_reg_start        ()                                      ,
        .i_stop_write       ()                                      ,
        .o_v1               (v1_op)                                 ,
        .o_v2               (v2_op)
    );

    /**
                ALU Units
    */

    // instantiate a mux which can take out the disable signals 
    alu_control_seqr alu_controller(
        .clk                (clk)                       ,
        .resetn             (resetn)                    ,
        .load               (instr_alu_load)            ,
        .o_alu_free         (alu_done)                  ,
        .vl                 (vector_csr_val.vec_csr_vl) ,
        .o_alu_dec          (alu_signals)               ,
        .o_dis_reg_wr       (dis_alu_write)             ,
        .i_alu_valid_out    (alu_valid_out)             ,
        .alu_write_to_reg   (alu_wr_to_reg)             ,
        .i_instr            (vec_instruction)
    );


    // element 2 selector, its output feeds into the ALU execution portion
    logic                       alu_elem2_sel;
    logic [SEW_MAX_WIDTH-1:0]   alu_second_val;

    // vs2 operand selection block
    always_comb begin
        case (alu_elem2_sel)
            0: alu_second_val = v2_op;
            1: alu_second_val = alu_immediate_q;
        endcase
    end


    // Execution Unit
    alu_pu VEC_EXEC(
        .in1        (v1_op)                             ,
        .in2        (alu_second_val)                    ,
        .funct6     (alu_signals.funct6)                ,
        .i_sew      (vector_csr_val.vec_csr_vtype[5:3]) ,
        .Result     (alu_result)
    );

endmodule
