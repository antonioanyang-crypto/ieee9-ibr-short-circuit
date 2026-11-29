function scenario = load_prefault_scenario(data, scenarioId)
%LOAD_PREFAULT_SCENARIO Load one frozen scenario in bus-number order.

mask = strcmp(string(data.prefault.scenario), string(scenarioId));
rows = data.prefault(mask, :);
assert(height(rows) == data.nBus, 'Scenario %s must contain all buses.', scenarioId);
[~, order] = sort(rows.bus);
rows = rows(order, :);
assert(isequal(rows.bus, (1:data.nBus).'), 'Scenario buses are incomplete or duplicated.');

scenario.id = char(scenarioId);
scenario.rows = rows;
scenario.V = rows.Vm_pu .* exp(1i * deg2rad(rows.Va_deg));
end
