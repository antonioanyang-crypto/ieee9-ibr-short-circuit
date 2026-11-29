function Y = add_series_branch(Y,fromBus,toBus,r,x)
%ADD_SERIES_BRANCH Add a series branch without shunt admittance.
y=1/complex(r,x); i=fromBus; j=toBus;
Y(i,i)=Y(i,i)+y; Y(j,j)=Y(j,j)+y;
Y(i,j)=Y(i,j)-y; Y(j,i)=Y(j,i)-y;
end
