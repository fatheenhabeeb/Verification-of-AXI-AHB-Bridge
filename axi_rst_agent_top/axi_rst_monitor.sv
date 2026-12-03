class axi_rst_monitor extends uvm_monitor;

`uvm_component_utils(axi_rst_monitor)

axi_rst_agent_config a_cfg;
virtual axi_rst_if.AXI_RST_MON_MP vif;

// ORIGINAL: (no analysis port)
// PROBLEM:  reset info never reached the scoreboard (fifo_axi_rst_h stayed empty)
uvm_analysis_port #(axi_rst_xtn) axi_rst_mp;   // FIX: port to scoreboard

function new(string name="axi_rst_monitor", uvm_component parent);
super.new(name,parent);
axi_rst_mp=new("axi_rst_mp",this);   // FIX: create the port (null otherwise)
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(axi_rst_agent_config)::get(this,"","axi_rst_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"Cannot get config")

endfunction

function void connect_phase(uvm_phase phase);
super.connect_phase(phase);
vif=a_cfg.vif;
endfunction

task run_phase(uvm_phase phase);
super.run_phase(phase);
collect_data();
endtask

task collect_data();
  axi_rst_xtn req;
  req=axi_rst_xtn::type_id::create("req");

  wait(vif.axi_rst_mon_cb.aresetn == 0);
  `uvm_info("AXI_RST_MONITOR","RESET ASSERTED: ARESETn = 0",UVM_LOW)
  // ORIGINAL: (reset-low was only printed, never sent)
  // PROBLEM:  scoreboard check runs only when aresetn==0, and coverage needs the 0 bin
  req.aresetn = 1'b0;                                        // FIX
  axi_rst_mp.write(req);                                 // FIX: send "reset asserted"
  req=axi_rst_xtn::type_id::create("req");               // FIX: fresh object, so the 0 sent above isn't overwritten

  wait(vif.axi_rst_mon_cb.aresetn == 1);
  req.aresetn = vif.axi_rst_mon_cb.aresetn;
  `uvm_info("AXI_RST_MONITOR","RESET RELEASED: ARESETn = 1",UVM_LOW)
  axi_rst_mp.write(req);                                 // FIX: send "reset released" (coverage 1 bin)

  `uvm_info(get_full_name(),$sformatf("From axi_rst_monitor \n %0s",req.sprint()),UVM_LOW)
endtask

endclass
