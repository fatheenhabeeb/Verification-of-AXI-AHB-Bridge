class axi_agent extends uvm_agent;

`uvm_component_utils(axi_agent)

axi_agent_config a_cfg;
axi_monitor monh;
axi_driver drvh;
axi_sequencer seqrh;

function new(string name="axi_agent",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(axi_agent_config)::get(this,"","axi_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"Cannot get agent_config")

monh=axi_monitor::type_id::create("monh",this);

if(a_cfg.is_active==UVM_ACTIVE)
begin
 
drvh=axi_driver::type_id::create("drvh",this);
seqrh=axi_sequencer::type_id::create("seqrh",this);
end

endfunction

function void connect_phase(uvm_phase phase);
super.connect_phase(phase);
drvh.seq_item_port.connect(seqrh.seq_item_export);
endfunction

hello
endclass  f
