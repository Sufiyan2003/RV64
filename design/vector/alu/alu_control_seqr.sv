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
    input                       clk              ,
    input                       resetn           ,
    input                       load             ,
    output                      o_alu_free       ,

    // the sources to the vector register file
    output [4:0]                o_vec_source1    ,
    output [4:0]                o_vec_source2    ,
    output [5:0]                o_funct6         ,
    output [SEW_MAX_WIDTH-1:0]  o_immediate      ,
    output [SEW_MAX_WIDTH-1:0]  o_x_val          ,
    input vec_instr_t i_instr   
);

    vec_instr_t pending_instr                   ;

    // v1 arbitration
    logic [63:0] vs1                            ;
    logic [63:0] rs1                            ;
    logic [1:0 ] v1_sel                         ;

    logic [4:0] vec_source_1                    ;
    logic [4:0] vec_source_2                    ;

    // temporary registers
    logic [5:0]                 funct6          ;
    logic [6:0]                 opcode          ;  
    logic [SEW_MAX_WIDTH-1:0]   immediate       ;

    assign o_funct6 = funct6                    ;
    assign o_immediate = immediate              ;

    // this block is to store the instruction details to pass to the ALU
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin
            funct6 <= '0;
            opcode <= '0;
        end
        else begin
            if(load) begin
                funct6 <= i_instr.funct6;
                opcode <= i_instr.opcode;
                
            end
            else begin
                funct6 <= funct6;
                opcode <= opcode;
            end
        end
    end


    // need to have a partial decoder here to sign extend the immediate values 
    

    // need to have a counter available to check if the operation is finished or not


endmodule
