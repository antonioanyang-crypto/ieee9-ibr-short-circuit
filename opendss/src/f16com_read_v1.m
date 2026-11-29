function v1 = f16com_read_v1(circuit,busName,VbaseLN)
%F16COM_READ_V1 Read three phase voltages and form positive sequence.
invoke(circuit,'SetActiveBus',busName);
bus = get(circuit,'ActiveBus');
assert(strcmpi(strtrim(char(get(bus,'Name'))),busName), ...
    'OpenDSS did not activate requested bus %s.',busName);
raw = double(get(bus,'Voltages'));
nodes = double(get(bus,'Nodes'));
values = complex(raw(1:2:end),raw(2:2:end)) ./ VbaseLN;
phase = complex(zeros(1,3));
for k = 1:numel(nodes)
    if nodes(k)>=1 && nodes(k)<=3, phase(nodes(k))=values(k); end
end
assert(all(ismember(1:3,nodes)),'Bus %s lacks one or more phase nodes.',busName);
a = exp(1i*2*pi/3);
v1 = (phase(1)+a*phase(2)+a^2*phase(3))/3;
end
