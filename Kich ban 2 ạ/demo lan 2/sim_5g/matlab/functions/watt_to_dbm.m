function power_dbm = watt_to_dbm(power_watt)
power_dbm = 10.0 .* log10(max(power_watt, 1e-20)) + 30.0;
end