class axi_rst_driver extends uvm_driver #(axi_rst_xtn);

`uvm_component_utils(axi_rst_driver)

axi_rst_agent_config a_cfg;
virtual axi_if.AXI_RST_DRV_MP.vif;

function new(string name="axi_rst_driver",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(axi_rst_agent_config)::get(this,"","axi_rst_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"Cannot get agent config")

endfunction

function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  vif=a_cfg.vif;
endfunction

task run_phase(uvm_phase phase)l
  super.run_phase(phase);
  forever
    begin
      seq_item_port.get_next_item(req);
      send_to_dut(req);
      seq_item_port.item_done();
    end
endtask

task send_to_dut(axi_rst_xtn req);
  @(vif.axi_rst_drv_cb);
  `uvm_info(get_full_name(),$sformatf("From axi reset driver \n %s",req.sprint()),UVM_LOW);

  vif.axi_rst_drv_cb.aresetn<=req.aresetn;
  @(vif.axi_rst_drv_cb);

endtask


endclass
