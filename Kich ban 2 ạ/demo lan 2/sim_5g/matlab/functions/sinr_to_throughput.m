function throughput_bps = sinr_to_throughput(sinr_linear, bandwidth_hz)
throughput_bps = bandwidth_hz .* log2(1.0 + sinr_linear);
end