class ahb_rst_agent extends uvm_agent;

`uvm_component_utils(ahb_rst_agent)

ahb_rst_agent_config a_cfg;
ahb_rst_driver drvh;
ahb_rst_monitor monh;
ahb_rst_sequencer seqrh;

function new(string name="ahb_rst_agent",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(ahb_rst_agent_config)::get(this,"","ahb_rst_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"Cannot get agent_config")

monh=ahb_rst_monitor::type_id::create("monh",this);
if(a_cfg.is_active==UVM_ACTIVE)
  begin
  drvh=ahb_rst_driver::type_id::create("drvh",this);
  seqrh=ahb_rst_sequencer::type_id::create("seqrh",this);
  end


endfunction

function void connect_phase(uvm_phase phase);
super.connect_phase(phase);
drvh.seq_item_port.connect(seqrh.seq_item_export);
endfunction

endclass
