function currents = f16com_read_fault_currents(circuit,faultType,Ibase)
%F16COM_READ_FAULT_CURRENTS Convert Fault.f terminal currents to abc.
invoke(circuit,'SetActiveElement','Fault.f');
element = get(circuit,'ActiveCktElement');
activeName = strtrim(char(get(element,'Name')));
if ~strcmpi(activeName,'Fault.f')
    error('OpenDSS could not activate Fault.f (active element is %s).',activeName);
end
raw = double(get(element,'Currents'));
assert(~isempty(raw) && mod(numel(raw),2)==0, ...
    'Fault.f returned an invalid Currents array.');
terminal = complex(raw(1:2:end),raw(2:2:end)) ./ Ibase;
switch upper(faultType)
    case '3PH'
        assert(numel(terminal)>=3,'3PH Fault.f returned fewer than three currents.');
        currents = terminal(1:3);
    case 'LL'
        currents = [0,terminal(1),-terminal(1)];
    case 'SLG'
        currents = [terminal(1),0,0];
    case 'LLG'
        currents = [0,terminal(1),terminal(2)];
    otherwise
        error('Unknown fault type: %s',faultType);
end
end
