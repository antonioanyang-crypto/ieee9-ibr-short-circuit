clear; clc;
rootDir=fileparts(mfilename('fullpath')); srcDir=fullfile(rootDir,'src'); testDir=fullfile(rootDir,'tests');
addpath(srcDir,'-begin'); addpath(testDir,'-begin'); clear functions; rehash path;
required={'run_full_matrix','full_case_components','build_sequence_networks','solve_full_fault', ...
 'full_fault_response','parametric_ibr_current','full_fault_boundary_residual','write_full_outputs','test_full_matrix'};
fprintf('Function-origin audit:\n');
for k=1:numel(required)
 actual=which(required{k}); expectedDirs={srcDir,testDir}; ok=false;
 for d=1:2, ok=ok||strcmpi(actual,fullfile(expectedDirs{d},[required{k} '.m'])); end
 fprintf('  %-32s %s\n',required{k},actual); assert(ok,'Full:FunctionShadowing','Wrong function: %s',required{k});
end
fprintf('Function-origin audit: PASS.\n\n');
fprintf('IEEE 9-bus parameterized IBR model\n');
fprintf('Initialization: pre-fault IBR current, zero incremental injection.\n');
fprintf('============================================\n');
fprintf('Scenarios: P0, P26, P50, P76\nFaults: 3PH, LL, SLG, LLG\nLocation: Bus 8, Zf=0 pu\n\n');
report=run_full_matrix(rootDir); audit=test_full_matrix(rootDir,report); tables=write_full_outputs(rootDir,report);
write_initialization_evidence(rootDir,report);
disp(tables.summary(:,{'scenario','penetration_percent','fault','I_fault_phase_max_pu', ...
 'min_phase_voltage_pu','iterations','current_map_residual_pu'}));
fprintf('\nCases passed: %d/16\n',report.caseCount);
fprintf('Maximum independent-reference error: %.3e pu\n',audit.maxReferenceError);
fprintf('Outputs written to: %s\n',fullfile(rootDir,'outputs'));
fprintf('\nFULL SCENARIO MATRIX ACCEPTANCE: PASS\n');
fprintf('Scope: 4 generation scenarios and 4 fault types at bus 8.\n');
