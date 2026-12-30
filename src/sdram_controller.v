`include"param.v"
module sdram_controller(
    input clk,
    input clk_in,
    input clk_out,
    input rst_n,
    input [15:0] din,
    input din_vld,
    input din_sop,
    input din_eop,
    input rd_req,
    output [15:0] dout,
    output dout_vld,
    output cke, csn, rasn, casn, wen,
    output [1:0] bank,
    output [12:0] addr,
    inout [15:0] dq,
    output [1:0] dqm
);

wire avm_write, avm_read, avs_rddata_vld, avs_waitrequest;
wire [23:0] avm_addr;
wire [15:0] avm_wrdata, avs_rddata;

sdram_ctrl u_ctrl(
    .clk(clk), .clk_in(clk_in), .clk_out(clk_out), .rst_n(rst_n),
    .din(din), .din_sop(din_sop), .din_eop(din_eop), .din_vld(din_vld),
    .rdreq(rd_req), .dout(dout), .dout_vld(dout_vld),
    .avm_write(avm_write), .avm_read(avm_read),
    .avm_addr(avm_addr), .avm_wrdata(avm_wrdata),
    .avs_rddata(avs_rddata), .avs_rddata_vld(avs_rddata_vld),
    .avs_waitrequest(avs_waitrequest)
);

sdram_interface u_interface (
    .clk_clk(clk),
    .reset_reset_n(rst_n),
    .avs_address(avm_addr),
    .avs_byteenable_n(2'b00),
    .avs_chipselect(1'b1),
    .avs_writedata(avm_wrdata),
    .avs_read_n(avm_read),
    .avs_write_n(avm_write),
    .avs_readdata(avs_rddata),
    .avs_readdatavalid(avs_rddata_vld),
    .avs_waitrequest(avs_waitrequest),
    .mem_pin_addr(addr),
    .mem_pin_ba(bank),
    .mem_pin_cas_n(casn),
    .mem_pin_cke(cke),
    .mem_pin_cs_n(csn),
    .mem_pin_dq(dq),
    .mem_pin_dqm(dqm),
    .mem_pin_ras_n(rasn),
    .mem_pin_we_n(wen)
);
endmodule