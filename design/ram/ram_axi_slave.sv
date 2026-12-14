/*------------------------------------------------------------------------------
-- Author: Muhammad Sufiyan Sadiq 
-- Date: 09_08_2026
-- Description: This is the reworked ram slave which makes use of internal fifos
-- which exist in order to make this slave axi compliant
-- The module is parametrized via the Number of ouststanding writes and reads 
-- that the ram axi slave can support
-- Read addressess are 64 byte alligned in order to make it easy to pair with
-- the instruction and data cache
------------------------------------------------------------------------------*/

module ram_axi_slave #(
	parameter integer NUM_OUTSTANDING_WRITES=16,
	parameter integer NUM_OUTSTANDING_READS=16
)(
	input clk,    // Clock
	input resetn,
	axi4_intf.slave axi_if
);


	logic [7:0] byte_en;
	logic we;
	logic re;
	logic [15:0] o_ram_off;
	logic ready;
	logic [63:0] data_read;

	// control signals
	logic writes_turn;
	logic [5:0] incr = 8;
	logic write_avl;
	logic read_avl;
	logic [63:0] wr_data_in;
	logic [63:0] address;
	logic [63:0] address_load;
	logic [63:0] addr_reg;
	logic [63:0] target_addr;
	logic trans_ongoing;
	logic mem_write;
	logic pop_wr_addr;
	logic pop_wr;
	logic pop_rd_addr;
	logic first, load_register;
	logic write_done;

	/*------------------------------------------------------------------------------
	--  Fifos for storing AW signals, W signals Wlast and Wstrb signals
	------------------------------------------------------------------------------*/

	// state management to switch between RR arbiteration and selecting a single fifo to feed to ram
	typedef enum logic [1:0] {
		IDLE = 2'b00,
		READ_SEL = 2'b01,
		WRITE_SEL = 2'b10,
		RR_ARBIT = 2'b11
	} available_st;


	available_st sel_state;

	// this is to unload one full write transaction into the ram
	logic unload_wr_info;
	logic unload_wr_addr;


	logic aw_fifo_full;
	logic aw_fifo_empty;
	logic aw_fifo_q;

	sync_fifo #(
		.DEPTH      	(NUM_OUTSTANDING_WRITES),
		.DWIDTH     	(64)
	) aw_fifo(
		.clk       (clk),
		.resetn    (resetn),
		.wr_en     (axi_if.AWVALID && axi_if.AWREADY),
		.rd_en     (pop_wr_addr),
		.flush_fifo(1'b0),
		.empty     (aw_fifo_empty),
		.full      (aw_fifo_full),
		.data_in   (axi_if.AWADDR),
		.q         (aw_fifo_q)
	);


	logic wdata_fifo_full;
	logic wdata_fifo_empty;
	logic wdata_fifo_q;

	sync_fifo #(
		.DEPTH      (NUM_OUTSTANDING_WRITES*8),
		.DWIDTH     (64),
		.FULL_THRESH(DEPTH-2)
	) wdata_fifo(
		.clk       	(clk),
		.resetn    	(resetn),
		.wr_en     	(axi_if.WVALID && axi_if.WREADY),
		.rd_en     	(pop_wr),
		.flush_fifo	(1'b0),
		.empty     	(wdata_fifo_empty),
		.full      	(wdata_fifo_full),
		.data_in   	(axi_if.WDATA),
		.q         	(wdata_fifo_q)
	);


	logic wstrb_fifo_full;
	logic wstrb_fifo_empty;
	logic wstrb_fifo_q;

	sync_fifo #(
		.DEPTH      (NUM_OUTSTANDING_WRITES*8),
		.DWIDTH     (8),
		.FULL_THRESH(DEPTH-2)
	) wstrb_fifo(
		.clk       	(clk),
		.resetn    	(resetn),
		.wr_en     	(axi_if.WVALID && axi_if.WREADY),
		.rd_en     	(pop_wr),
		.flush_fifo	(1'b0),
		.empty     	(wstrb_fifo_empty),
		.full      	(wstrb_fifo_full),
		.data_in   	(axi_if.WSTRB),
		.q         	(wstrb_fifo_q)
	);


	logic wlast_fifo_full;
	logic wlast_fifo_empty;
	logic wlast_fifo_q;

	sync_fifo #(
		.DEPTH      (NUM_OUTSTANDING_WRITES*8),
		.DWIDTH     (1),
		.FULL_THRESH(DEPTH-2)
	) wlast_fifo(
		.clk       (clk),
		.resetn    (resetn),
		.wr_en     (axi_if.WVALID && axi_if.WREADY),
		.rd_en     (pop_wr),
		.flush_fifo(1'b0),
		.empty     (wlast_fifo_empty),
		.full      (wlast_fifo_full),
		.data_in   (axi_if.WLAST),
		.q         (wlast_fifo_q)
	);



	logic ar_fifo_full;
	logic ar_fifo_empty;
	logic [63:0] ar_fifo_q;


	sync_fifo #(
		.DEPTH      (NUM_OUTSTANDING_READS),
		.DWIDTH 	(64)
	) ar_fifo(
		.clk       	(clk)								,
		.resetn    	(resetn)							,
		.wr_en     	(axi_if.ARVALID && axi_if.AREADY)	,
		.rd_en     	(axi_if.RLAST)						,
		.flush_fifo	(1'b0)								,
		.empty     	(ar_fifo_empty)						,
		.full      	(ar_fifo_full)						,
		.data_in   	(axi_if.ARADDR)						,
		.q         	(ar_fifo_q)
	);


	logic r_fifo_full;
	logic r_fifo_empty;
	logic [63:0] r_fifo_q;
	logic r_fifo_wr;

	sync_fifo #(
		.DEPTH      (NUM_OUTSTANDING_READS*8),
		.DWIDTH     (64)
	) r_fifo(
		.clk       	(clk)								,
		.resetn    	(resetn)							,
		.wr_en     	(writes_turn)						,
		.rd_en     	(axi_if.RVALID && axi_if.RREADY) 	,
		.flush_fifo	(1'b0)								,
		.empty     	(r_fifo_empty)						,
		.full      	(r_fifo_full)						,
		.data_in   	(data_read)							,
		.q         	(axi_if.RDATA)
	);


	logic rlast_fifo_q;
	logic rlast_fifo_empty;
	logic rlast_fifo_full;
	logic rlast_in;

	sync_fifo #(
		.DEPTH      (NUM_OUTSTANDING_READS * 8),
		.DWIDTH     (1)
	) rlast_fifo(
		.clk       	(clk)								,
		.resetn    	(resetn)							,
		.wr_en     	(writes_turn)							,
		.rd_en     	(axi_if.RVALID && axi_if.RREADY)	,
		.flush_fifo	(1'b0)								,
		.empty     	(rlast_fifo_empty)					,
		.full      	(rlast_fifo_full)					,
		.data_in   	(rlast_in)									,
		.q         	(axi_if.RLAST)
	);


	/*------------------------------------------------------------------------------
	--  						Assign AXI signals
	------------------------------------------------------------------------------*/
	assign axi_if.AWREADY = ~aw_fifo_full;
	assign axi_if.WREADY = ~wdata_fifo_full;
	assign axi_if.AREADY = ~ar_fifo_full;
	assign axi_if.RVALID = ~rlast_fifo_empty;
	assign axi_if.BRESP = '0;
	assign axi_if.BID = '0;
	assign axi_if.BUSER = '0;


	// need to tie off the blocks to feed into the ram

	assign write_avl = ~aw_fifo_empty;
	assign read_avl = ~ar_fifo_empty;

	/*------------------------------------------------------------------------------
	--  FSM to unload a full write transaction and feed to the ram (give writes turn =1 )
	------------------------------------------------------------------------------*/
	always_comb begin
		case ({write_avl, read_avl})
			2'b00: sel_state = IDLE;
			2'b01: sel_state = READ_SEL;
			2'b10: sel_state = WRITE_SEL;
			2'b11: sel_state = RR_ARBIT;
		endcase
	end



	always_comb begin
		case(writes_turn)
			0: address = aw_fifo_q;
			1: address = ar_fifo_q;
		endcase
	end


	// toggling the writes turn
	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) 						writes_turn <= 1'b0 			;
		else begin
			if(sel_state == READ_SEL) 		writes_turn <= 1'b1				;
			else if(sel_state == WRITE_SEL) writes_turn <= 1'b0				;
			else if(sel_state == RR_ARBIT) 	writes_turn <= ~writes_turn		;
			else 							writes_turn <= writes_turn		;

		end
	end


	// 64b line is what the target will always be (for the cache)
	// TODO: need to parametrize this later
	assign target_addr 	= address + 64		;

	assign first 		= ~trans_ongoing	;

	// muxing the fifo out with that of any pending transaction
	always_comb begin
		case(first)
			0: address_load = address;
			1: address_load = addr_reg + 8;
		endcase
	end


	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) begin
			write_done <= 0;
		end else begin
			if(axi_if.BREADY && axi_if.BVALID) 	write_done <= 1'b1;
			else 								write_done <= 1'b0;
		end
	end


	always_comb begin
		if(addr_reg == target_addr) begin 
			if(writes_turn == 0) axi_if.BVALID = 1'b1;
			else 				rlast_in = 1;
		end 
		else begin
			if(writes_turn == 0) axi_if.BVALID = 1'b0;
			else 				rlast_in = 0; 
		end
	end

	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) addr_reg <= '0;
		else 		addr_reg <= address_load;
	end

	// setting the busy flag
	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) begin
			trans_ongoing <= 0;
		end else begin
			if(wlast_fifo_q) 	trans_ongoing <= 0;
			else 				trans_ongoing <= 1; 
		end
	end

	
	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) begin
			mem_write <= 0;
		end else begin
			if(first && writes_turn == 0) 				mem_write <= 1'b1;
			else if((wlast_fifo_q && writes_turn == 0))	mem_write <= 1'b0;
			else 										mem_write <= mem_write;
		end
	end

	// toggling the read enables for the data fifos
	assign pop_wr = mem_write;

	// pop the write address from the fifo
	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) begin
			pop_wr_addr <= 0;
		end else begin
			if(~wlast_fifo_q && writes_turn==0 && write_done) 	pop_wr_addr <= 1;
			else 												pop_wr_addr <= 0;
		end
	end

	// pop the read address from the fifo
	always_ff @(posedge clk or negedge resetn) begin
		if(~resetn) begin
			pop_rd_addr <= 0;
		end else begin
			if(writes_turn && rlast_in) pop_rd_addr <= 1;
			else 						pop_rd_addr <= 0;
		end
	end

	assign re = ~r_fifo_full && writes_turn;


	// ram memory which wil be responsible for storing instruction and data memory
	ram ram_memory(
		.clk    	(clk)				,
		.rst_n  	(resetn)			,
		.addr   	(addr_reg)			,
		.wdata  	(wr_data_in)		,
		.rdata  	(data_read)			,
		.we     	(mem_write)			,
		.byte_en	(byte_en)			,
		.re     	(re)				,
		.ready  	()
	);



endmodule : ram_axi_slave
