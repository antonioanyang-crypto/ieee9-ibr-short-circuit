function def = get_scenario_definition(data, scenarioId)
%GET_SCENARIO_DEFINITION Return the frozen source composition of a scenario.
items=data.params.scenarios; def=[];
for k=1:numel(items)
    item=json_item(items,k);
    if strcmpi(item.id,scenarioId), def=item; break; end
end
assert(~isempty(def),'Unknown frozen scenario: %s',scenarioId);
end
