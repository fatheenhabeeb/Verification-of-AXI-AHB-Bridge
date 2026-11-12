class env extends uvm_env;

`uvm_component_utils(env)

axi_agent_top axih;
axi_rst_agent_top axirh;
ahb_agent_top ahbh;
ahb_rst_agent_top ahbrh;
scoreboard sbh;
env_config e_cfg;

function new(string name="env", uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(env_config)::get(this,"","env_config",e_cfg))
  `uvm_fatal(get_type_name(),"Cannot get env_config")

axih=axi_agent_top::type_id::create("axih",this);
axirh=axi_rst_agent_top::type_id::create("axirh",this);
ahbh=ahb_agent_top::type_id::create("ahbh",this);
ahbrh=ahb_rst_agent_top::type_id::create("ahbrh",this);

if(e_cfg.has_scoreboard)
sbh=scoreboard::type_id::create("sbh",this);

endfunction

endclass

