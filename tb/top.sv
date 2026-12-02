module top;
import pkg::*;
import uvm_pkg::*;

bit clk;

initial 
begin
forever
#5clk=~clk;
end

axi_if in0(clk);
axi_rst_if in1(clk);

ahb_if in2(clk);
ahb_rst_if in3(clk);


axi2ahb_bridge_top DUV(.aclk(in0.clock),
                       .aresetn(in1.aresetn),
                       .hclk(in2.clock),
                       .hresetn(in3.hresetn),

                       //axi side 
                       //aw channel
                       .awid(in0.awid),
                       .awaddr(in0.awaddr),
                       .awlen(in0.awlen),
                       .awsize(in0.awsize),
                       .awburst(in0.awburst),
                       .awvalid(in0.awvalid),
                       .awready(in0.awready),

                       //w channel
                       .wid(in0.wid),
                       .wdata(in0.wdata),
                       .wstrb(in0.wstrb),
                       .wlast(in0.wlast),
                       .wvalid(in0.wvalid),
                       .wready(in0.wready),
                       
                       //ar channel
                       .arid(in0.arid),
                       .araddr(in0.araddr),
                       .arlen(in0.arlen),
                       .arsize(in0.arsize),
                       .arburst(in0.arburst),
                       .arvalid(in0.arvalid),
                       .arready(in0.arready),

                       //b response
                       .bid(in0.bid),
                       .bresp(in0.bresp),
                       .bvalid(in0.bvalid),
                       .bready(in0.bready),

                       //r response
                       .rid(in0.rid),
                       .rdata(in0.rdata),
                       .rresp(in0.rresp),
                       .rlast(in0.rlast),
                       .rvalid(in0.rvalid),
                       .rready(in0.rready),

                       //ahb side
                       .haddr(in2.haddr),
                       .htrans(in2.htrans),
                       .hwrite(in2.hwrite),
                       .hsize(in2.hsize),
                       .hburst(in2.hburst),
                       .hwdata(in2.hwdata),
                       .hbusreq(in2.hbusreq),
                       .hlock(in2.hlock),

                       //ahb
                       .hrdata(in2.hrdata),
                       .hready(in2.hready),
                       .hresp(in2.hresp),
                       .hgrant(in2.hgrant),
                       .hmaster(in2.hmaster));


initial
begin
  uvm_config_db #(virtual axi_if)::set(null,"*","axi_if",in0);
  uvm_config_db #(virtual axi_rst_if)::set(null,"*","axi_rst_if",in1);
  uvm_config_db #(virtual ahb_if)::set(null,"*","ahb_if",in2);
  uvm_config_db #(virtual ahb_rst_if)::set(null,"*","ahb_rst_if",in3);

run_test();
end

initial begin
  $fsdbDumpvars(0, top);
end

endmodule
