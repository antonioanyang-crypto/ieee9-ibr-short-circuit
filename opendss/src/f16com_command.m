function f16com_command(engine,command)
%F16COM_COMMAND Send one command through the OpenDSS COM Text interface.
textInterface = get(engine,'Text');
set(textInterface,'Command',command);
errorInterface = get(engine,'Error');
errorNumber = double(get(errorInterface,'Number'));
errorDescription = strtrim(char(get(errorInterface,'Description')));
if errorNumber ~= 0
    error('f16com:OpenDSSError', ...
        'OpenDSS rejected command:\n%s\nOpenDSS error %d: %s', ...
        command,errorNumber,errorDescription);
end
end
