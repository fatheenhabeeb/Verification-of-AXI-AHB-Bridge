class axi_rst_monitor extends uvm_monitor;

`uvm_component_utils(axi_rst_monitor)

function new(string name="axi_rst_monitor", uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);
endfunction

endclass


