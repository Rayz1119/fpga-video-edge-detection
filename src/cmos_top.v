module cmos_top(
    input clk,
    input rst_n,
    output scl,
    inout sda,
    output pwdn,
    output reset,
    output cfg_done
);

wire req;
wire [3:0] cmd;
wire done;
wire [7:0] dout;
wire i2c_scl;
wire i2c_sda_i;
wire i2c_sda_o;
wire i2c_sda_oe;

cmos_config u_cfg(
    .clk(clk),
    .rst_n(rst_n),
    .req(req),
    .cmd(cmd),
    .dout(dout),
    .done(done),
    .config_done(cfg_done)
);

i2c_master u_i2c(
    .clk(clk),
    .rst_n(rst_n),
    .req(req),
    .cmd(cmd),
    .din(dout),
    .dout(),
    .done(done),
    .slave_ack(),
    .i2c_scl(scl),
    .i2c_sda_i(i2c_sda_i),
    .i2c_sda_o(i2c_sda_o),
    .i2c_sda_oe(i2c_sda_oe)
);

assign i2c_sda_i = sda;
assign sda = i2c_sda_oe ? i2c_sda_o : 1'bz;
assign pwdn = 1'b0;
assign reset = 1'b1;

endmodule