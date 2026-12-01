/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 26_07_2026
-- Description: This is the vector ALU
-- This is the vector ALU with its additional instructions not supported by the 
-- scalar ALU (i tried integrating that but the scalar one cant be reused for this
-- at least not yet, maybe i could rework it a bit, not now though)
------------------------------------------------------------------------------*/

import vector_package::*;
module alu_pu (
    input [SEW_MAX_WIDTH-1:0] in1           ,
    input [SEW_MAX_WIDTH-1:0] in2           ,
    input [5:0] funct6                      ,
    input [2:0] i_sew                       ,
    output logic [SEW_MAX_WIDTH-1:0] Result
);
    
    logic [SEW_MAX_WIDTH-1:0] temp;

    // TODO: for now the reduction opcodes are not implemented so if they arrive
    // the vill bit should be set in the csr and software should stall the vector
    // processor
    always_comb begin
        case(funct6)
            6'b000_000: Result = in1 + in2;
            6'b000_010: Result = in1 - in2;
            
            // min instructions
            6'b000_10x: begin
                temp = in1 < in2 ? in1: in2;
                if(funct6[0]) begin
                    temp = temp | '1;
                end 
                else begin
                    case (i_sew)
                        3'b000: Result  = {{(SEW_MAX_WIDTH-9){temp[7]}}, temp[7:0]};
                        3'b001: Result = {{(SEW_MAX_WIDTH-17){temp[15]}}, temp[15:0]};
                        3'b010: Result = {{(SEW_MAX_WIDTH-33){temp[31]}}, temp[31:0]};
                        3'b011: Result = temp;
                        default: Result = temp;
                    endcase
                end
            end
            
            6'b000_11x: begin
                temp = in1 > in2 ? in1 : in2;
                if(funct6[0]) begin
                    Result = temp | '1;
                end
                else begin
                    case (i_sew)
                        3'b000: Result  = {{(SEW_MAX_WIDTH-9){temp[7]}}, temp[7:0]};
                        3'b001: Result = {{(SEW_MAX_WIDTH-17){temp[15]}}, temp[15:0]};
                        3'b010: Result = {{(SEW_MAX_WIDTH-33){temp[31]}}, temp[31:0]};
                        3'b011: Result = temp;
                        default: Result = temp;
                    endcase
                end
            end
            6'b001_001: Result = in1 & in2;
            6'b001_010: Result = in1 | in2;
            6'b001_011: Result = in1 ^ in2;
        endcase
    end

endmodule
