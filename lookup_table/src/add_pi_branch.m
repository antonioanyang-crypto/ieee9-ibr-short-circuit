function Y = add_pi_branch(Y, fromBus, toBus, r, x, bTotal)
%ADD_PI_BRANCH Add one untapped pi branch to a nodal admittance matrix.
y = 1 / complex(r, x);
ySh = 1j * bTotal / 2;
Y(fromBus, fromBus) = Y(fromBus, fromBus) + y + ySh;
Y(toBus, toBus) = Y(toBus, toBus) + y + ySh;
Y(fromBus, toBus) = Y(fromBus, toBus) - y;
Y(toBus, fromBus) = Y(toBus, fromBus) - y;
end

