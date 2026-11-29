function report = run_full_matrix(rootDir)
%RUN_FULL_MATRIX Calculate and validate all 16 primary study cases.
data=load_v62_data(rootDir); scenarios={'P0','P26','P50','P76'};
faults={'3PH','LL','SLG','LLG'}; results=cell(4,4); n=0;
for s=1:4
    for f=1:4
        c=full_case_components(data,scenarios{s},faults{f}); r=solve_full_fault(c);
        assert(r.converged,'%s/%s did not converge.',scenarios{s},faults{f});
        assert(r.currentMapResidual<1e-8,'%s/%s current-map residual failed.',scenarios{s},faults{f});
        assert(r.boundaryResidual<1e-8,'%s/%s boundary residual failed.',scenarios{s},faults{f});
        assert(r.kclResidual<1e-8,'%s/%s KCL residual failed.',scenarios{s},faults{f});
        for d=1:numel(r.currents)
            assert(r.currents{d}.ImagDevice<=c.model.Imax+1e-8,'%s/%s IBR limit failed.',scenarios{s},faults{f});
        end
        n=n+1; results{s,f}=r;
    end
end
report=struct('results',{results},'scenarios',{scenarios},'faults',{faults}, ...
    'caseCount',n,'passed',true,'dataVersion',data.params.archive.version);
end
