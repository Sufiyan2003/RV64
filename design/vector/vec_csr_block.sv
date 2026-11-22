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
    input               i_upd_typ       ,
    input [31:0]        vtypei          , // this value will be copied over to the vtype csr
    
    input [11:0]        addr_in         ,
    input [WIDTH-1:0]   data_in         ,
    input [XLEN-1:0]    i_AVL           ,
    input               i_csr_wr        ,
    output vcsr_st      out_vec_csr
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

    // block to write in the VRW registers
    always_ff @( posedge clk or negedge resetn ) begin : VRW_csr_block
        if(~resetn) begin
            vstart  <= '0;
            vxsat   <= '0;
            vxrm    <= '0;
            vcsr    <= '0;
        end
        else if(i_csr_wr) begin
            if(addr_in == 12'h008) vstart <= data_in;
            else if(addr_in == 12'h009) vxsat <= data_in;
            else if(addr_in == 12'h00A) vxrm <= data_in;
            else if(addr_in == 12'h00F) vcsr <= data_in;
        end
    end
    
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
        else begin
            if(i_upd_typ)   vtype <= vtypei;
            else            vtype <= vtype;
        end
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