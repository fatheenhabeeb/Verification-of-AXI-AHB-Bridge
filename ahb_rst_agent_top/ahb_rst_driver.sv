class ahb_rst_driver extends uvm_driver #(ahb_rst_xtn);

`uvm_component_utils(ahb_rst_driver)

ahb_rst_agent_config a_cfg;
virtual ahb_rst_if.AHB_RST_DRV_MP vif;

function new(string name="ahb_rst_driver",uvm_component parent);
super.new(name,parent);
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
forever
  begin
    seq_item_port.get_next_item(req);

    vif.ahb_rst_drv_cb.hresetn <= 1'b0;
    @(vif.ahb_rst_drv_cb);
    @(vif.ahb_rst_drv_cb);
    vif.ahb_rst_drv_cb.hresetn <= 1'b1;

    `uvm_info(get_full_name(),$sformatf("From ahb_rst_driver @ %0t \n %0s",$time,req.sprint()),UVM_LOW)

    seq_item_port.item_done();
  end
endtask

endclass
