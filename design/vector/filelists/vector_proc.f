+incdir+./design/interfaces
+incdir+./design/vector
+incdir+./design/vector/alu
+incdir+./verif
+incdir+./verif/testbench


// TODO: think if removing this and keep it in a common specific RTL file
./design/common/mux_2_to_1.sv
./design/common/mux_3_to_1.sv
./design/common/mux_4_to_1.sv
./design/common/register.sv
./design/common/sync_fifo.sv
./design/common/reg_file.sv

// vector specific files
./design/vector/vector_package.sv
./design/vector/cyclic_write_shifter.sv
./design/vector/vreg_file.sv
./design/vector/vec_csr_block.sv
./design/vector/vec_instr_decoder.sv
./design/vector/alu/alu_control_seqr.sv
./design/vector/alu/alu_pu.sv
./design/vector/vector_top.sv

./verif/testbench/vec_tb.sv
