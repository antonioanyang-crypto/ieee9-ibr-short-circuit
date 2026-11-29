function def = iec_scenario_definition(data,scenarioId)
%IEC_SCENARIO_DEFINITION Return one frozen source-composition scenario.
def=[]; items=data.params.scenarios;
for k=1:numel(items)
    q=json_item(items,k);
    if strcmpi(q.id,scenarioId), def=q; break; end
end
assert(~isempty(def),'IEC:UnknownScenario','Unknown scenario %s.',scenarioId);
end
