function r = calculate_iec_case(data,scenarioId,faultType)
%CALCULATE_IEC_CASE Apply IEC 60909-0:2026 equations to one controlled case.
cmax=1.10; assumedSourceCurrentDevicePu=1.10; net=build_iec_networks(data,scenarioId);
f=data.params.fault_study.main_fault_bus; def=iec_scenario_definition(data,scenarioId);
z1=net.Z1(f,f); z2=net.Z2(f,f); z0=net.Z0(f,f);

activeIbr=cellstr(string(def.ibrs)); transfer=0; t2=0; t3=0; bus2=NaN; bus3=NaN;
for k=1:numel(data.params.ibr_devices)
    d=json_item(data.params.ibr_devices,k);
    if ~any(strcmp(activeIbr,d.id)), continue; end
    Isource=assumedSourceCurrentDevicePu*d.Srated_MVA/data.baseMVA;
    transformers=data.params.transformers;
    candidates=find([transformers.lv_bus]==d.bus);
    assert(isscalar(candidates),'IEC:SourceTransformer', ...
        'Expected one step-up transformer for %s at bus %d.',d.id,d.bus);
    hvBus=transformers(candidates).hv_bus;
    term=abs(net.Z1(f,hvBus))*Isource;
    transfer=transfer+term;
    if strcmp(d.id,'IBR2')
        t2=term; bus2=hvBus;
    elseif strcmp(d.id,'IBR3')
        t3=term; bus3=hvBus;
    end
end
drive=cmax+transfer; faultType=upper(faultType);
IL2=NaN; IL3=NaN; Iearth=NaN;
switch faultType
    case '3PH'
        factor=1/abs(z1); equation="IEC 60909-0:2026 (51)";
    case 'LL'
        factor=sqrt(3)/abs(z1+z2); equation="IEC 60909-0:2026 (52)";
    case 'SLG'
        factor=3/abs(z1+z2+z0); equation="IEC 60909-0:2026 (57)";
    case 'LLG'
        a=exp(1j*2*pi/3); den=z1*z2+z1*z0+z2*z0;
        factorL2=abs(sqrt(3)*(z0-a*z2)/den);
        factorL3=abs(sqrt(3)*(z0-a^2*z2)/den);
        factorEarth=abs(3*z2/den);
        IL2=factorL2*drive; IL3=factorL3*drive; Iearth=factorEarth*drive;
        factor=max(factorL2,factorL3); equation="IEC 60909-0:2026 (54)-(56)";
    otherwise
        error('IEC:FaultType','Use 3PH, LL, SLG, or LLG.');
end

I_PFO=factor*cmax; I_PF=factor*transfer; I_total=I_PFO+I_PF;
mask=strcmp(data.parametric.scenario,scenarioId)&strcmp(data.parametric.fault,faultType);
assert(nnz(mask)==1,'IEC:MainReference','Missing main-model reference for %s/%s.',scenarioId,faultType);
mainValue=data.parametric.I_fault_phase_max_pu(mask);
assert(isfinite(mainValue)&&mainValue>0,'IEC:InvalidMainCurrent');
delta=I_total-mainValue;
r=struct('scenario',string(scenarioId), ...
    'penetration_percent',def.nominal_ibr_penetration_percent, ...
    'fault',string(faultType),'equation',equation,'cmax',cmax, ...
    'I_PFO_pu',I_PFO,'I_PF_pu',I_PF,'I_total_pu',I_total, ...
    'I_total_kA_at_230kV',I_total*data.IbaseHVkA, ...
    'I_L2_pu',IL2,'I_L3_pu',IL3,'I_earth_pu',Iearth, ...
    'Z1ii_mag_pu',abs(z1),'Z2ii_mag_pu',abs(z2),'Z0ii_mag_pu',abs(z0), ...
    'source_bus_IBR2',bus2,'source_bus_IBR3',bus3, ...
    'transfer_IBR2_pu_voltage',t2,'transfer_IBR3_pu_voltage',t3, ...
    'parametric_model_pu',mainValue,'IEC_minus_parametric_pu',delta, ...
    'IEC_minus_parametric_percent',100*delta/mainValue);
end
