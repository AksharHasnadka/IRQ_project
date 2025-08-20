module top_icu_csr (
    input  logic         clk,
    input  logic         rst,
    input  logic [7:0]   intr_inputs,   // External interrupts
    input  logic         imr_wr_en,     // Mask write enable
    input  logic [7:0]   mask,          // Interrupt mask
    input  logic         sret_i,        // SRET from CPU
    input  logic [63:0]  current_pc,    // Current PC (saved into SEPC)

    output logic [63:0]   pc_o;          
   // output logic         pc_sel,        // 1 = jump to handler
   // output logic [7:0]   vector_out,    // Interrupt vector to jump to
   // output logic [3:0]   cause_code     // Cause ID
);

    // Internal ICU <-> CSR connections
    logic intr_pending;  // ICU -> CSR
    logic inta_signal;   // CSR -> ICU
    logic eoi_signal;    // CSR -> ICU
    logic pc_signal;    // CSR -> ICU
    logic [63:0] sepc_signal;
    logic [7:0] vector_signal;

    logic [7:0] vector_reg;
    logic pc_sel_reg;
    logic [63:0] pc_mux;

    // Instantiate ICU
    ICU_module #(
        .NUM_INTR(8),
        .VECTOR_BASE(8'h40)
    ) u_icu (
        .clk_i(clk),
        .rst_i(rst),
        .intr_i(intr_inputs),
        .imr_wr_en(imr_wr_en),
        .mask_i(mask),
        .inta_i(inta_signal),
        .eoi_i(eoi_signal),
        .cause_code_o(cause_code),
        .intr_o(intr_pending),
        .vector_o(vector_signal)
    );

    // Instantiate CSR
    csr_module u_csr (
        .clk_i(clk),
        .rst_i(rst),
        .intr_pending(intr_pending),
        .cause_code(cause_code),
        .current_pc(current_pc),
        .sret_i(sret_i),
        .sepc(sepc_signal),
        .inta_o(inta_signal),
        .eoi_o(eoi_signal),
        .pc_sel(pc_signal)
    );

    always_ff @(posedge clk or posedge rst) begin
    	if (rst) begin
        	vector_reg   <= 8'd0;
        	pc_sel_reg   <= 1'b0;
    	end else begin
        	vector_reg   <= vector_signal;
        	pc_sel_reg   <= pc_signal;
    	end
    end

    mux u_mux (
	.vector_i(vector_signal),
	.sepc_i(sepc_signal),
	.pc_sel_i(pc_signal),
	.pc_mux_o(pc_mux)
);
  /* program_ctr #(
	   .WIDTH(64)
   ) u_pc (
	   .clk_i(clk),
	   .reset_i(rst),
	   .PcNext(pc_mux),
	   .Pc_o(pc_o)
   );*/

endmodule
