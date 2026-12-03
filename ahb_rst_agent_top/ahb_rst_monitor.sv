class ahb_rst_monitor extends uvm_monitor;

`uvm_component_utils(ahb_rst_monitor)

ahb_rst_agent_config a_cfg;
virtual ahb_rst_if.AHB_RST_MON_MP vif;

// ORIGINAL: (no analysis port)
// PROBLEM:  reset info never reached the scoreboard (fifo_ahb_rst_h stayed empty)
uvm_analysis_port #(ahb_rst_xtn) ahb_rst_mp;   // FIX: port to scoreboard

function new(string name="ahb_rst_monitor",uvm_component parent);
super.new(name,parent);
ahb_rst_mp=new("ahb_rst_mp",this);   // FIX: create the port (null otherwise)
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(ahb_rst_agent_config)::get(this,"","ahb_rst_agent_config",a_cfg))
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
  ahb_rst_xtn req;
  req=ahb_rst_xtn::type_id::create("req");

  wait(vif.ahb_rst_mon_cb.hresetn == 0);
  `uvm_info("AHB_RST_MONITOR","RESET ASSERTED: HRESETn = 0",UVM_LOW)
  // ORIGINAL: (reset-low was only printed, never sent)
  // PROBLEM:  scoreboard check runs only when hresetn==0, and coverage needs the 0 bin
  req.hresetn = 1'b0;                                        // FIX
  ahb_rst_mp.write(req);                                 // FIX: send "reset asserted"
  req=ahb_rst_xtn::type_id::create("req");               // FIX: fresh object, so the 0 sent above isn't overwritten

  wait(vif.ahb_rst_mon_cb.hresetn == 1);
  req.hresetn = vif.ahb_rst_mon_cb.hresetn;
  `uvm_info("AHB_RST_MONITOR","RESET RELEASED: HRESETn = 1",UVM_LOW)
  ahb_rst_mp.write(req);                                 // FIX: send "reset released" (coverage 1 bin)

  `uvm_info(get_full_name(),$sformatf("From ahb_rst_monitor \n %0s",req.sprint()),UVM_LOW)
endtask

endclass
