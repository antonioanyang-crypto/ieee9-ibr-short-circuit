function audit = test_full_matrix(rootDir,report)
%TEST_FULL_MATRIX Compare all 16 cases with the frozen independent reference.
ref=readtable(fullfile(rootDir,'validation','full_scenario_reference.csv'),'TextType','string');
assert(height(ref)==16,'Independent reference must contain exactly 16 cases.');
maxError=0; maxInitialCurrentError=0;
fprintf('Independent-reference comparison:\n');
for s=1:4
 for f=1:4
  r=report.results{s,f}; scenario=report.scenarios{s}; fault=report.faults{f};
  mask=strcmp(ref.scenario,scenario)&strcmp(ref.fault,fault); assert(nnz(mask)==1);
  z=ref(mask,:); c=r.caseData;
  for d=1:numel(c.devices)
      dev=c.devices(d); vpre=c.Vpref(dev.bus);
      expectedInitial=conj(complex(dev.P0MW,dev.Q0Mvar)/(c.baseMVA*vpre));
      maxInitialCurrentError=max(maxInitialCurrentError,abs(r.initialIibr(d)-expectedInitial));
  end
  initialResponse=full_fault_response(c,r.initialIibr);
  assert(max(abs(initialResponse.injection))<1e-14,'Full:InitialInjection', ...
      'Initial incremental injection must be zero: %s/%s.',scenario,fault);

  e=[abs(abs(r.Iseq(2))-z.I1_fault_mag_pu), ...
     abs(r.maxPhaseFaultCurrent-z.I_fault_phase_max_pu), ...
     abs(min(abs(r.Vabc),[],'all')-z.min_phase_voltage_pu)];
  for d=1:numel(c.devices)
      if strcmp(c.devices(d).id,'IBR2'), target=z.I_IBR2_system_mag_pu; else, target=z.I_IBR3_system_mag_pu; end
      e(end+1)=abs(abs(r.Iibr(d))-target); %#ok<AGROW>
  end
  maxError=max(maxError,max(e));
  fprintf('  %s/%s: max error %.3e pu, iter %d, map %.3e, boundary %.3e, KCL %.3e\n', ...
      scenario,fault,max(e),r.iterations,r.currentMapResidual,r.boundaryResidual,r.kclResidual);
 end
end
assert(maxError<1e-7,'Full:ReferenceMismatch','Independent Python reference mismatch.');
assert(maxInitialCurrentError<1e-14,'Full:InitialCurrent','Initial current differs from pre-fault P/Q/V.');
fprintf('Pre-fault initialization maximum error: %.3e pu\n',maxInitialCurrentError);

% Match the archived OpenDSS COM results for the three P50 bus-8 faults.
comFaults={'LL','SLG','LLG'}; comIf=[5.726407298053,6.376106627682,6.976194067411];
comError=0;
for k=1:3
    s=find(strcmp(report.scenarios,'P50')); f=find(strcmp(report.faults,comFaults{k}));
    comError=max(comError,abs(report.results{s,f}.maxPhaseFaultCurrent-comIf(k)));
end
fprintf('Official OpenDSS COM P50 regression maximum error: %.3e pu\n',comError);
assert(comError<1e-7,'Full:OpenDSSRegression','Validated P50 OpenDSS regression changed.');
audit=struct('maxReferenceError',maxError,'maxOpenDSSRegressionError',comError,'passed',true);
end
