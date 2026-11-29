function write_initialization_evidence(rootDir,report)
%WRITE_INITIALIZATION_EVIDENCE Persist the initial currents for each IBR case.
rows=cell(0,10);
for s=1:numel(report.scenarios)
 for f=1:numel(report.faults)
  r=report.results{s,f}; c=r.caseData;
  for d=1:numel(c.devices)
   ipre=c.Ipref(d); initial=r.initialIibr(d);
   rows(end+1,:)={c.scenario.id,c.faultType,c.devices(d).id, ...
    real(ipre),imag(ipre),abs(ipre),real(initial),imag(initial),abs(initial),abs(initial-ipre)}; %#ok<AGROW>
  end
 end
end
t=cell2table(rows,'VariableNames',{'scenario','fault','device', ...
 'prefault_current_real_system_pu','prefault_current_imag_system_pu','prefault_current_mag_system_pu', ...
 'initial_current_real_system_pu','initial_current_imag_system_pu','initial_current_mag_system_pu', ...
 'initial_incremental_current_mag_system_pu'});
writetable(t,fullfile(rootDir,'outputs','full_initialization_evidence.csv'));
end
