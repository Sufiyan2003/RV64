/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 18_11_2026
-- Description: This is the testbench for the vector processor, the standalone
-- testbench is necessary for development
------------------------------------------------------------------------------*/

module vec_tb;

    logic clk;
    logic resetn;
    logic [31:0] i_instr;
    logic [31:0] i_rs1;
    logic [31:0] i_rs2;
    logic i_instr_valid;
    logic vec_unit_busy;


    vector_top #(
        .SEW_MAX_WIDTH(64)
    ) vec_top(
        .clk                    (clk),
        .resetn                 (resetn),
        .i_instr                (i_instr),
        .i_rs1                  (i_rs1),
        .i_rs2                  (i_rs2),
        .i_instr_valid          (i_instr_valid),
        .vec_unit_busy          (vec_unit_busy)
    );


    initial begin
        clk = 0;
        resetn = 1'b1;
        #5ns;
        resetn = 1'b0;
        #5ns;
        resetn = 1'b1;
        #2000ns;
        $display("This is the end of the testbench");
        $finish;
    end

    always #5ns clk = ~clk;

endmodule
