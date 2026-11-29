function circuit = f16com_compile_case(engine,caseFile)
%F16COM_COMPILE_CASE Compile and solve one frozen OpenDSS case.
assert(isfile(caseFile),'Missing OpenDSS case: %s',caseFile);
% Legacy OpenDSS COM builds can silently fail when Compile receives a path
% containing spaces or non-ASCII characters.  MATLAB therefore reads the
% UTF-8 DSS file and submits each complete command through COM.
local_execute_dss_file(engine,caseFile);
circuit = get(engine,'ActiveCircuit');
% The synchronous-machine low-voltage buses are absorbed into their
% high-voltage Thevenin sources.  Buses 4-9 are present in every scenario;
% buses 2 and/or 3 exist only when the corresponding machine is an IBR.
local_assert_expected_buses(circuit,arrayfun(@(k)sprintf('bus%d',k),4:9, ...
    'UniformOutput',false));
local_set_active_element_checked(circuit,'Fault.f');
solution = get(circuit,'Solution');
if ~logical(get(solution,'Converged'))
    error('OpenDSS did not converge while compiling %s.',caseFile);
end
end

function local_execute_dss_file(engine,filePath)
raw=fileread(filePath);
lines=regexp(raw,'\r\n|\n|\r','split');
command=''; commandLine=0;
for lineNo=1:numel(lines)
    current=strtrim(lines{lineNo});
    if isempty(current) || startsWith(current,'!')
        continue;
    end
    if startsWith(current,'~')
        if isempty(command)
            error('Invalid DSS continuation at %s line %d.',filePath,lineNo);
        end
        command=sprintf('%s %s',command,strtrim(extractAfter(current,1)));
    else
        if ~isempty(command)
            local_issue_command(engine,command,filePath,commandLine);
        end
        command=current; commandLine=lineNo;
    end
end
if ~isempty(command)
    local_issue_command(engine,command,filePath,commandLine);
end
end

function local_issue_command(engine,command,filePath,lineNo)
try
    f16com_command(engine,command);
    % OpenDSS inherits a machine-specific default base frequency.  The IEEE
    % 9-bus data and every source in this package are defined at 60 Hz.  Set
    % the global default immediately after Clear, before the new Circuit and
    % all frequency-dependent elements are created.
    if strcmpi(strtrim(command),'clear')
        f16com_command(engine,'Set DefaultBaseFrequency=60');
    end
catch ME
    error('f16com:DSSFileCommandFailed', ...
        'OpenDSS rejected %s line %d.\nCommand: %s\n%s', ...
        filePath,lineNo,command,ME.message);
end
end

function local_assert_expected_buses(circuit,expected)
actual=get(circuit,'AllBusNames');
if isempty(actual)
    actual={};
elseif ischar(actual) || isstring(actual)
    actual=cellstr(actual);
elseif ~iscell(actual)
    actual=cellstr(string(actual));
end
actual=reshape(actual,1,[]);
missing=expected(~ismember(lower(string(expected)),lower(string(actual))));
if ~isempty(missing)
    error('OpenDSS case creation was incomplete. Missing buses: %s.', ...
        strjoin(missing,', '));
end
end

function local_set_active_element_checked(circuit,elementName)
invoke(circuit,'SetActiveElement',elementName);
element=get(circuit,'ActiveCktElement');
activeName=strtrim(char(get(element,'Name')));
if ~strcmpi(activeName,elementName)
    error('OpenDSS could not activate %s (active element is %s).', ...
        elementName,activeName);
end
end
