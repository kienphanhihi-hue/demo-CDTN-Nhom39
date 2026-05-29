function fairness = compute_jain_fairness(values)
numerator = sum(values).^2;
denominator = numel(values) .* sum(values.^2);
if denominator <= 0
    fairness = 0.0;
else
    fairness = numerator ./ denominator;
end
end