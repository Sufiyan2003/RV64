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
        i_instr_valid = '0;
        i_rs1 = '0;
        i_rs2 = '0;
        #5ns;
        resetn = 1'b0;
        #5ns;
        resetn = 1'b1;
        #100ns;
        configure_vector_csrs();
        #2000ns;
        $display("This is the end of the testbench");
        $finish;
    end

    always #5ns clk = ~clk;


    // ##########################################
    // ### Tasks to run automated testing
    // ##########################################
    task write_csr(
        input [31:0] write_val, 
        input [11:0] csr_num, 
        input [4:0] rd,
        input [2:0] funct3
    );
        $display($sformatf("Sending write value to csr: %0h with value: %0h", csr_num, write_val));
        
        @(posedge clk) begin
            i_instr <= {csr_num, 5'h0, funct3,rd, 7'b1110111};
            i_instr_valid<= 1;
            i_rs1 <= write_val;
        end
        @(posedge clk) begin
            i_instr_valid <= '0;
            i_instr <= '0;    
            i_rs1 <= '0;
        end    
    endtask

    task configure_vector_csrs();
        write_csr(32'hDEADBEEF, 12'h008, 5'b00011, 3'b001);
    endtask


endmodule
