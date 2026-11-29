function [voltage,info] = f16com_read_all_v1(circuit,frozen,sid,Vprefault,VbaseLN)
%F16COM_READ_ALL_V1 Recover the original IEEE buses 1:9 in system per unit.
% The retained DSS model absorbs SG LV buses into HV Thevenin sources.
% Read native HV/IBR buses and recover only the eliminated SG terminals.
% Auxiliary delta-winding buses are not original network nodes.
nBus=numel(frozen.buses); assert(nBus==9 && numel(Vprefault)==9);
voltage=complex(zeros(nBus,1)); assigned=false(nBus,1);
native=4:9; recovered=[];
scenario=[];
for k=1:numel(frozen.scenarios)
    candidate=f16com_json_item(frozen.scenarios,k);
    if strcmpi(candidate.id,sid),scenario=candidate;break;end
end
assert(~isempty(scenario),'Missing scenario %s.',sid);
ibrIds=cellstr(string(scenario.ibrs));
for k=1:numel(frozen.ibr_devices)
    device=f16com_json_item(frozen.ibr_devices,k);
    if any(strcmpi(ibrIds,device.id)),native(end+1)=device.bus;end %#ok<AGROW>
end
native=sort(unique(native));
for bus=native
    voltage(bus)=f16com_read_v1(circuit,sprintf('bus%d',bus),VbaseLN);
    assigned(bus)=true;
end
generatorIds=cellstr(string(scenario.synchronous_generators));
for k=1:numel(frozen.generators)
    generator=f16com_json_item(frozen.generators,k);
    if ~any(strcmpi(generatorIds,generator.id)),continue;end
    transformer=[];
    for j=1:numel(frozen.transformers)
        candidate=f16com_json_item(frozen.transformers,j);
        if candidate.lv_bus==generator.bus,transformer=candidate;break;end
    end
    assert(~isempty(transformer),'Missing SG transformer.');
    low=generator.bus; high=transformer.hv_bus;
    assert(assigned(high) && ~assigned(low),'Invalid node recovery map.');
    zt=complex(transformer.r1_pu,transformer.x1_pu);
    voltage(low)=f16com_recover_generator_v1(voltage(high), ...
        Vprefault(low),Vprefault(high),generator.xdp_pu,zt);
    assigned(low)=true; recovered(end+1)=low; %#ok<AGROW>
end
assert(all(assigned),'Not all original network nodes were read or recovered.');
assert(all(isfinite(real(voltage))) && all(isfinite(imag(voltage))));
info.native_nodes=native; info.recovered_generator_nodes=sort(recovered);
info.stopping_nodes=1:nBus;
end
