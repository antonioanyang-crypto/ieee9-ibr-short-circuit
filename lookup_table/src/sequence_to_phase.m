function abc = sequence_to_phase(seq)
%SEQUENCE_TO_PHASE Convert rows/order [0;1;2] to phases [a;b;c].
a=exp(1j*2*pi/3); T=[1 1 1;1 a^2 a;1 a a^2]; abc=T*seq;
end

