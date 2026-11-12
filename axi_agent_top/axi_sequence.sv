class axi_sequence extends uvm_sequence #(axi_xtn);

`uvm_object_utils(axi_sequence)

function new(string name="axi_sequence");
super.new(name);
endfunction

endclass
