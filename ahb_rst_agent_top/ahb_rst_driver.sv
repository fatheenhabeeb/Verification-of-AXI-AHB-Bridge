class ahb_rst_driver extends uvm_driver #(ahb_rst_xtn);

`uvm_component_utils(ahb_rst_driver)

function new(string name="ahb_rst_driver",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);
endfunction

endclass

