/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 20_11_2026
-- Description: This is the controller for the ALU Execution Unit and this will
-- be responsible.
------------------------------------------------------------------------------*/

module alu_control_seqr
(
    input clk                   ,
    input resetn                ,
    input i_instr               ,
    input load                  ,
    output o_alu_free           ,
    input vec_instr_t i_instr
);

    logic vec_instr_t pending_instr;

    // v1 arbitration
    logic [63:0] immediate  ;
    logic [63:0] vs1        ;
    logic [63:0] rs1        ;
    logic [1:0 ] v1_sel     ;

    logic [63:0] v1_operand ;
    logic [63:0] v2_operand ;

    // block to load into the register
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin
            pending_instr <= '0;
        end
        else begin
            if(load) pending_instr <= i_instr;
            else pending_instr <= pending_instr;
        end
    end




    // immediate extender

    // need to have a counter present to check which element is being processed

    // need to have a mux select to select the second element to be used
    mux_3_to_1 #(
        .XLEN(64)
    ) mux3(
        .x          (vs1)           ,
        .y          (rs1)           ,
        .z          (immediate)     ,
        .select     (v1_sel)        ,
        .out        (v1_operand)
    );


    /**********************************************
           ALU (reused from the scalar core)
    ***********************************************/
    ALU #(
        .XLEN(64)
    ) vec_alu(
        .in1        (),
        .in2        (),
        .ALUCtrl    (),
        .Result     ()
    )


endmodule