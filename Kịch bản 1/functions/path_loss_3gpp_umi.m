function path_loss_db = path_loss_3gpp_umi(distance_2d_m, frequency_hz, is_los, gnb_height_m, ue_height_m)
% 3GPP TR 38.901 UMi Street Canyon path loss model.

fc_ghz = frequency_hz ./ 1e9;
d2d = max(distance_2d_m, 10.0);
d3d = sqrt(d2d.^2 + (gnb_height_m - ue_height_m).^2);

pl_los = 32.4 + 21.0 .* log10(d3d) + 20.0 .* log10(fc_ghz);
pl_nlos_raw = 22.4 + 35.3 .* log10(d3d) + 21.3 .* log10(fc_ghz) - 0.3 .* (ue_height_m - 1.5);
pl_nlos = max(pl_los, pl_nlos_raw);

path_loss_db = pl_los;
path_loss_db(~is_los) = pl_nlos(~is_los);
end