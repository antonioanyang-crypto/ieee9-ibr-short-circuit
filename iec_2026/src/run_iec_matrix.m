function report = run_iec_matrix(rootDir)
%RUN_IEC_MATRIX Calculate all 16 IEC controlled-comparison cases.
data=load_iec_data(rootDir); scenarios={'P0','P26','P50','P76'};
faults={'3PH','LL','SLG','LLG'}; rows=repmat(calculate_iec_case(data,'P0','3PH'),16,1); n=0;
for s=1:4
    for f=1:4
        n=n+1; rows(n)=calculate_iec_case(data,scenarios{s},faults{f});
        assert(isfinite(rows(n).I_total_pu)&&rows(n).I_total_pu>0,'IEC:InvalidResult');
        assert(abs(rows(n).I_total_pu-rows(n).I_PFO_pu-rows(n).I_PF_pu)<1e-12,'IEC:Decomposition');
    end
end
report=struct('rows',rows,'caseCount',n,'passed',true, ...
    'scenarios',{scenarios},'faults',{faults},'dataVersion',data.params.archive.version, ...
    'parametricProvenance',data.parametricProvenance);
end
