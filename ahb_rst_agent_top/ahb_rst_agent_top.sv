class ahb_rst_agent_top extends uvm_env;

`uvm_component_utils(ahb_rst_agent_top)

ahb_rst_agent agnth[];
env_config e_cfg;

function new(string name="ahb_rst_agent_top",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(env_config)::get(this,"","env_config",e_cfg))
  `uvm_fatal(get_type_name(),"Cannot get env config")

agnth=new[e_cfg.no_of_ahb_rst_agents];

foreach(agnth[i])
 
begin

  uvm_config_db #(ahb_rst_agent_config)::set(this,$sformatf("agnth_%0d*",i),"ahb_rst_agent_config",e_cfg.ahb_rst_cfg[i]);
  agnth[i]=ahb_rst_agent::type_id::create($sformatf("agnth_%0d",i),this);
end

endfunction



endclass 
