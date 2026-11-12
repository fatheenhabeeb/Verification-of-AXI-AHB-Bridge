class test extends uvm_test;

`uvm_component_utils(test)
env envh;
env_config e_cfg;

function new(string name="test",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

e_cfg=env_config::type_id::create("e_cfg");

//Pick Count

e_cfg.no_of_ahb_agents=1;
e_cfg.no_of_ahb_rst_agents=1;
e_cfg.no_of_axi_agents=1;
e_cfg.no_of_axi_rst_agents=1;

//Size the arrays[for configs]

e_cfg.ahb_cfg=new[e_cfg.no_of_ahb_agents];
e_cfg.ahb_rst_cfg=new[e_cfg.no_of_ahb_rst_agents];
e_cfg.axi_cfg=new[e_cfg.no_of_axi_agents];
e_cfg.axi_rst_cfg=new[e_cfg.no_of_axi_rst_agents];

//Create each config and pull it's vif

foreach(e_cfg.ahb_cfg[i])
begin
e_cfg.ahb_cfg[i]=ahb_agent_config::type_id::create($sformatf("ahb_cfg_%0d",i));
if(!uvm_config_db #(virtual ahb_if)::get(this,"","ahb_if",e_cfg.ahb_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get ahb_if")
end

//ahb_rst agent

foreach(e_cfg.ahb_rst_cfg[i])
begin
e_cfg.ahb_rst_cfg[i]=ahb_rst_agent_config::type_id::create($sformatf("ahb_rst_cfg_%0d",i));
if(!uvm_config_db #(virtual ahb_rst_if)::get(this,"","ahb_rst_if",e_cfg.ahb_rst_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get ahb_rst_if")
end

//axi agent

foreach(e_cfg.axi_cfg[i])
begin
e_cfg.axi_cfg[i]=axi_agent_config::type_id::create($sformatf("axi_cfg_%0d",i));
if(!uvm_config_db #(virtual axi_if)::get(this,"","axi_if",e_cfg.axi_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get axi_if")
end

//axi_rst agent

foreach(e_cfg.axi_rst_cfg[i])
begin
e_cfg.axi_rst_cfg[i]=axi_rst_agent_config::type_id::create($sformatf("axi_rst_cfg_%0d",i));
if(!uvm_config_db #(virtual axi_rst_if)::get(this,"","axi_rst_if",e_cfg.axi_rst_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get axi_rst_if")
end

//Set the env config here

uvm_config_db #(env_config)::set(this,"*","env_config",e_cfg);

//Create an instance of environment
envh=env::type_id::create("envh",this);
endfunction

function void end_of_elaboration_phase(uvm_phase phase);
uvm_top.print();
endfunction
endclass
