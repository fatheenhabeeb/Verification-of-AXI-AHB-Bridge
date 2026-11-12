class axi_rst_sequencer extends uvm_sequencer #(axi_rst_xtn);

`uvm_component_utils(axi_rst_sequencer)

function new(string name="axi_rst_sequencer",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);
endfunction

endclass
