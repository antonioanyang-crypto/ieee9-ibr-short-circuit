function c = full_case_components(data,scenarioId,faultType)
%FULL_CASE_COMPONENTS Assemble one of the 4 x 4 frozen study cases.
scenario=load_prefault_scenario(data,scenarioId); Vpref=scenario.V;
def=get_scenario_definition(data,scenarioId); allDevices=make_ibr_devices(data.jsonPath);
activeIds=cellstr(string(def.ibrs)); devices=allDevices(ismember({allDevices.id},activeIds));
for k=1:numel(devices), devices(k).Vprefault=Vpref(devices(k).bus); end
c.scenario=scenario; c.scenarioDef=def; c.faultType=upper(faultType);
c.Vpref=Vpref; c.net=build_sequence_networks(data,scenarioId,Vpref);
c.devices=devices; c.ibrBuses=[devices.bus].'; c.baseMVA=data.baseMVA;
c.model=load_step5_model(data.rootDir); c.faultBus=data.params.fault_study.main_fault_bus;
c.Zf=data.params.fault_study.main_Zf_pu;
c.Ipref=zeros(numel(devices),1);
for k=1:numel(devices)
    c.Ipref(k)=prefault_current_from_power(devices(k),Vpref(devices(k).bus),data.baseMVA);
end
end
