function run_kunwar_comparison
% Compare two IBR current models using the same IEEE 9-bus fault solver.
root = fileparts(mfilename('fullpath'));
originalPath = path;
restorePath = onCleanup(@() path(originalPath)); %#ok<NASGU>
addpath(fullfile(root,'src'),'-begin');
assert(strcmpi(which('solve_full_fault'),fullfile(root,'src','solve_full_fault.m')), ...
    'Change MATLAB Current Folder to this package before running.');
data = load_v62_data(root);
lut = readtable(fullfile(root,'data','kunwar_2025_table2.csv'));
assert(height(lut)==28 && all(diff(lut.V_pu)>0) && ...
    lut.V_pu(1)==0 && lut.V_pu(end)==1,'Invalid Table 2 data.');
outDir = fullfile(root,'outputs');
if ~isfolder(outDir), mkdir(outDir); end
faults = ["LL","SLG"];
reference = [5.72640727990459,6.37610664147416];
rows = cell(0,16);
traceRows = cell(0,4);
for k = 1:numel(faults)
    fault = faults(k);
    c = full_case_components(data,'P50',char(fault));
    assert(numel(c.devices)==1 && c.ibrBuses==2 && c.faultBus==8 && c.Zf==0);
    baseline = solve_full_fault(c);
    assert(accepted(baseline) && abs(baseline.maxPhaseFaultCurrent-reference(k))<1e-8, ...
        'The explicit model did not reproduce the archived S2 result.');
    rows(end+1,:) = result_row(fault,"explicit",baseline,baseline,NaN,NaN); %#ok<AGROW>
    queried = [];
    try
        result = solve_full_fault(c,@lookup_current);
        rows(end+1,:) = result_row(fault,"Kunwar2025_Table2",result,baseline,min(queried),max(queried)); %#ok<AGROW>
    catch ex
        if ~strcmp(ex.identifier,'Comparison:OutOfTable'), rethrow(ex); end
        fprintf(2,'%s: %s\n',fault,ex.message);
        rows(end+1,:) = [{fault,"Kunwar2025_Table2","out_of_table",NaN,min(queried),max(queried)},num2cell(nan(1,10))]; %#ok<AGROW>
    end
    for j = 1:numel(queried)
        traceRows(end+1,:) = {fault,j,queried(j),queried(j)>=0 && queried(j)<=1}; %#ok<AGROW>
    end
end
summary = cell2table(rows,'VariableNames',{'fault','model','status','iterations', ...
    'lookup_voltage_min_pu','lookup_voltage_max_pu','V1_IBR_pu','I1_IBR_device_pu', ...
    'I1_IBR_system_pu','I1_IBR_angle_deg','I_fault_max_phase_system_pu', ...
    'fault_difference_pct_vs_explicit','IBR_angle_difference_deg_vs_explicit', ...
    'current_map_residual_pu','fault_boundary_residual_pu','KCL_residual_pu'});
trace = cell2table(traceRows,'VariableNames',{'fault','query_number','V1_lookup_pu','inside_table'});
writetable(summary,fullfile(outDir,'comparison_summary.csv'));
writetable(trace,fullfile(outDir,'lookup_voltage_trace.csv'));
disp(summary(:,{'fault','model','status','iterations','I1_IBR_device_pu', ...
    'I1_IBR_angle_deg','I_fault_max_phase_system_pu','fault_difference_pct_vs_explicit'}));
fprintf('Results saved to %s\n',outDir);
failed = summary(summary.status ~= "ok", {'fault','model','status'});
if ~isempty(failed)
    disp(failed);
    error('Comparison:CaseFailed','Lookup comparison failed. Check the CSVs in %s.',outDir);
end
fprintf('S2 LOOKUP COMPARISON: PASS (%d rows)\n',height(summary));

    function q = lookup_current(v,device,~,baseMVA)
        vm = abs(v);
        queried(end+1,1) = vm;
        if ~isfinite(vm) || vm < lut.V_pu(1) || vm > lut.V_pu(end)
            error('Comparison:OutOfTable','Lookup query %d: |V1|=%.12g p.u., outside [0,1].',numel(queried),vm);
        end
        im = interp1(lut.V_pu,lut.I_device_pu,vm,'linear');
        lag = interp1(lut.V_pu,lut.lag_deg,vm,'linear');
        q.ImagDevice = im;
        q.Isystem = im*(device.SratedMVA/baseMVA)*exp(1i*(angle(v)-deg2rad(lag)));
    end
end

function ok = accepted(r)
ok = r.converged && r.currentMapResidual<1e-8 && r.boundaryResidual<1e-8 && ...
    r.kclResidual<1e-8 && abs(r.Iibr)*r.caseData.baseMVA/r.caseData.devices.SratedMVA<=r.caseData.model.Imax+1e-8;
end

function row = result_row(fault,model,r,baseline,vmin,vmax)
status = "ok";
if ~r.converged
    status = "not_converged";
elseif ~accepted(r)
    status = "failed_residual_or_limit";
end
i = r.Iibr(1);
if status=="ok"
    values = [abs(r.V1(r.caseData.ibrBuses)), ...
        abs(i)*r.caseData.baseMVA/r.caseData.devices.SratedMVA,abs(i),rad2deg(angle(i)), ...
        r.maxPhaseFaultCurrent,100*(r.maxPhaseFaultCurrent/baseline.maxPhaseFaultCurrent-1), ...
        rad2deg(angle(i*conj(baseline.Iibr(1))))];
else
    values = nan(1,7);
end
row = [{fault,model,status,r.iterations,vmin,vmax},num2cell(values), ...
    {r.currentMapResidual,r.boundaryResidual,r.kclResidual}];
end
