function power_watt = dbm_to_watt(power_dbm)
power_watt = 10.^((power_dbm - 30.0) ./ 10.0);
end