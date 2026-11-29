function engine = f16com_connect()
%F16COM_CONNECT Start the official Windows OpenDSS COM automation server.
if ~ispc
    error('This validation requires Windows and the official OpenDSS COM server.');
end
try
    engine = actxserver('OpenDSSEngine.DSS');
catch ME
    if contains(ME.message,'actxserver','IgnoreCase',true) && ...
            (contains(ME.message,'undefined','IgnoreCase',true) || ...
             contains(ME.message,'unrecognized','IgnoreCase',true))
        error('f16com:ActiveXUnavailable', [ ...
            'MATLAB could not call actxserver on this Windows installation.\n' ...
            'Use the installed Windows desktop MATLAB, not MATLAB Online.\n' ...
            'Original MATLAB error: %s'],ME.message);
    else
        error('f16com:COMNotRegistered', [ ...
            'MATLAB ActiveX is available, but OpenDSSEngine.DSS could not be created.\n' ...
            'Install/register the official 64-bit OpenDSS COM server, then restart MATLAB.\n' ...
            'Original COM error: %s'],ME.message);
    end
end
try
    started = invoke(engine,'Start',0);
catch ME
    delete(engine);
    error('f16com:COMStartFailed','OpenDSS COM Start(0) failed: %s',ME.message);
end
if ~logical(started)
    delete(engine);
    error('f16com:COMStartFailed','OpenDSS COM returned Start(0)=false.');
end
end
