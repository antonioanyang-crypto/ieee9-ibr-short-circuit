clear; clc;
rootDir=fileparts(mfilename('fullpath'));
srcDir=fullfile(rootDir,'src'); testDir=fullfile(rootDir,'tests');
addpath(srcDir,'-begin'); addpath(testDir,'-begin'); clear functions; rehash path;

required={'run_iec_matrix','build_iec_networks','calculate_iec_case', ...
    'write_iec_outputs','test_iec_matrix'};
fprintf('Function-origin audit:\n');
for k=1:numel(required)
    actual=which(required{k});
    ok=strcmpi(actual,fullfile(srcDir,[required{k} '.m'])) || ...
       strcmpi(actual,fullfile(testDir,[required{k} '.m']));
    fprintf('  %-28s %s\n',required{k},actual);
    assert(ok,'IEC:FunctionShadowing','Wrong function: %s',required{k});
end
fprintf('Function-origin audit: PASS.\n\n');

fprintf('IEEE 9-bus IEC 60909-0:2026 controlled comparison v1.1 (2026-11-25)\n');
fprintf('==================================================\n');
fprintf('Scenarios: P0, P26, P50, P76\n');
fprintf('Faults: 3PH, LL, SLG, LLG at Bus 8\n');
fprintf('cmax=1.10; assumed IBR source current=1.10 pu on device base\n\n');

report=run_iec_matrix(rootDir);
audit=test_iec_matrix(rootDir,report);
summary=write_iec_outputs(rootDir,report,audit);
disp(summary(:,{'scenario','fault','I_PFO_pu','I_PF_pu','I_total_pu', ...
    'parametric_model_pu','IEC_minus_parametric_percent'}));
fprintf('\nCases passed: %d/16\n',report.caseCount);
fprintf('Maximum Python-reference error in stored units: %.3e\n',audit.maxReferenceError);
fprintf('Outputs written to: %s\n',fullfile(rootDir,'outputs'));
fprintf('\nIEC 60909-0:2026 CONTROLLED COMPARISON: PASS\n');
fprintf('SCOPE: fixed-current-source controlled comparison; not full IEC compliance.\n');
