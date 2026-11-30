/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq
-- Date: 19_11_2026
-- Description: This is the vector csr block which contains the csr registers
-- to be used for the vector processor
------------------------------------------------------------------------------*/

import vector_package::*;
module vec_csr_block #(
    parameter WIDTH=32
) (
    input               clk             ,
    input               resetn          ,

    // update RO registers
    input [XLEN-1:0]    i_AVL           ,
    input [31:0]        vtypei          , // this value will be copied over to the vtype csr
    
    
    input [2:0]         instr_funct3    ,
    input [11:0]        addr_in         ,
    input [WIDTH-1:0]   data_in         ,
 
    input               i_csr_en        ,

    // output logic [WIDTH-1:0]    x       ,
    output vcsr_st      out_vec_csr     ,
    output              o_done          

);

    // ########################################################
    // ###           Declaring CSR Registers                ###
    // ########################################################
    
    // VRW registers
    logic [WIDTH-1:0] vstart;
    logic [WIDTH-1:0] vxsat;
    logic [WIDTH-1:0] vxrm;
    logic [WIDTH-1:0] vcsr;
    
    // VRO registers
    logic [WIDTH-1:0] vl;
    logic [WIDTH-1:0] vtype;
    logic [WIDTH-1:0] vlenb;


    // for vlmax computation
    logic [WIDTH-1:0] val;
    logic [WIDTH-1:0] num_elem;
    logic [WIDTH-1:0] vlmax;

    logic [WIDTH-1:0] mask;

    // flop this to detect a done situation
    logic csr_en_q;
    logic [11:0] addr_in_q;
    logic [2:0] funct3_q; 


    always_comb begin
        case (funct3_q[1:0])
            2'b00: mask = '1;
            default: mask = data_in;
        endcase
    end

    // block to write in the VRW registers
    always_ff @( posedge clk or negedge resetn ) begin : VRW_csr_block
        if(~resetn) begin
            vstart  <= '0;
            vxsat   <= '0;
            vxrm    <= '0;
            vcsr    <= '0;
        end
        else if(i_csr_en) begin
            if(addr_in_q == 12'h008) begin 
                if(funct3_q[1:0] == 2'b00)      vstart <= data_in;
                else if(funct3_q[1:0] == 2'b01) vstart <= data_in | mask;
                else                                vstart <= data_in ^ mask;
                // x <= vstart;
            end
            else if(addr_in_q == 12'h009) begin 
                if(funct3_q[1:0] == 2'b00)      vxsat <= data_in;
                else if(funct3_q[1:0]== 2'b01)  vxsat <= data_in | mask;
                else                                vxsat <= data_in ^ mask;
                // x <= vxsat;  
            end
            else if(addr_in_q == 12'h00A) begin 
                if(funct3_q[1:0] == 2'b00) vxrm <= data_in;
                else if(funct3_q[1:0] == 2'b01) vxrm <= data_in | mask;
                else                                vxrm <= data_in ^ mask;
                // x <= vxrm;
            end 
            else if(addr_in_q == 12'h00F) begin
                if(funct3_q[1:0] == 2'b00) vcsr <= data_in;
                else if(funct3_q[1:0] == 2'b01) vcsr <= data_in | mask;
                else                                vcsr <= data_in ^ mask;
                // x <= vcsr;
            end 
        end
        else begin
            // need to have logic here to increment vstart from some execution units
        end
    end

    // flop instruction ins
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) begin 
            csr_en_q <= '0; 
            funct3_q <= '0;
        end
        else begin  
            csr_en_q <= i_csr_en;
            funct3_q <= instr_funct3;
        end
    end

    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) addr_in_q <= '0;
        else addr_in_q <= addr_in;
    end

    assign o_done = ~csr_en_q & i_csr_en;

    // updating the vl register
    always_comb begin
        if(vtype[5:3] == 3'b000) num_elem = val >> 3;
        else if(vtype[5:3] == 3'b001) num_elem = val >> 4;
        else if(vtype[5:3] == 3'b010) num_elem = val >> 5;
        else if(vtype[5:3] == 3'b011) num_elem = val >> 6;
    end

    always_comb begin
        if(vtype[2:0] == 3'b101) vlmax = num_elem >> 3;
        else if(vtype[2:0] == 3'b110) vlmax = num_elem >> 2;
        else if(vtype[2:0] == 3'b111) vlmax = num_elem >> 1;
        else if(vtype[2:0] == 3'b000) vlmax = num_elem;
        else if(vtype[2:0] == 3'b001) vlmax = num_elem << 1;
        else if(vtype[2:0] == 3'b010) vlmax = num_elem << 2;
        else if(vtype[2:0] == 3'b011) vlmax = num_elem << 3;
    end


    // writing to the vl register
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) vl <= '0;
        else begin
            if(i_AVL <= vlmax) vl <= i_AVL;
            else if(i_AVL < ({vlmax[XLEN-2:0] , 1'b0})) vl <= {1'b0, vlmax[XLEN-1:1]};
            else if(i_AVL >= ({vlmax[XLEN-2:0], 1'b0})) vl <= vlmax;
        end
    end

    // writing to the vtype register
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) vtype <= '0;
        else        vtype <= vtypei;
    end

    // updating the vlenb register
    always_ff @(posedge clk or negedge resetn) begin
        if(~resetn) vlenb <= '0;
        else vlenb <= (vl >> 3);
    end



    // take out the csr outputs from this block
    assign out_vec_csr.vec_csr_vstart   = vstart;
    assign out_vec_csr.vec_csr_vxsat    = vxsat;
    assign out_vec_csr.vec_csr_vxrm     = vxrm;
    assign out_vec_csr.vec_csr_vcsr     = vcsr;
    assign out_vec_csr.vec_csr_vl       = vl;
    assign out_vec_csr.vec_csr_vtype    = vtype;
    assign out_vec_csr.vec_csr_vlenb    = vlenb;

endmodule