/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 18_11_2026
-- Description: This is the instruction decoder responsible for figuring out
-- which controller to enable, also responsible for checking if there is a
-- TODO: checker, if it can be chained...it will be chained
-- right now this is a dumb forwarder to get a proof of concept 
------------------------------------------------------------------------------*/

package vector_package;
    
    parameter NUM_REGS=32; // contains the number of registers in a register file
    parameter REG_NUM_WIDTH=$clog2(NUM_REGS);
    
    parameter NUM_REG_FILES=16;
    parameter NUM_LANES=1; // for now we will define only 1 lane for simplicity
    // scalar register width
    parameter XLEN=32;
    parameter DATA_WIDTH    = 64;
    parameter SEW_MAX_WIDTH = 64;
    
    
    // opcode disassembly (this will be )
    typedef enum logic [6:0] { 
        VL = 7'b0000_111,
        VS = 7'b0100_111,
        OP_V = 7'b1010_111
    } opcode_t;


    // instruction going into the vector processor
    typedef struct packed {
        logic [5:0]               funct6    ;
        logic [2:0]               funct3    ;
        logic [REG_NUM_WIDTH-1:0] vs1       ;
        logic [REG_NUM_WIDTH-1:0] vs2       ;
        logic [REG_NUM_WIDTH-1:0] vd        ;
        logic [XLEN-1:0]          rs1       ;
        logic [XLEN-1:0]          rs2       ;
        logic [DATA_WIDTH-1:0]    imm       ;
        logic [6:0]               opcode    ;
    } vec_instr_t;


    typedef struct packed {
        logic [31:0] vec_csr_vstart;
        logic [31:0] vec_csr_vxsat;
        logic [31:0] vec_csr_vxrm;
        logic [31:0] vec_csr_vcsr;
        
        // VRO registers
        logic [31:0] vec_csr_vl;
        logic [31:0] vec_csr_vtype;
        logic [31:0] vec_csr_vlenb;
    } vcsr_st;



endpackage