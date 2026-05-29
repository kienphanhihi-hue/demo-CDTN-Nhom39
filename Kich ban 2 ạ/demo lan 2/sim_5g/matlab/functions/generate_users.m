function users = generate_users(num_users, radius, distribution)
if nargin < 3 || isempty(distribution)
    distribution = 'random';
end

if strcmpi(distribution, 'fixed_grid')
    % Vogel's model (Fibonacci spiral) for perfectly equidistant packing in a circle
    n = (1:num_users)';
    theta = pi .* (1.0 + sqrt(5.0)) .* n; % Golden angle
    r = radius .* sqrt((n - 0.5) ./ num_users);
    
    x = r .* cos(theta);
    y = r .* sin(theta);
    users = [x, y];
else
    % Random layout
    theta = 2.0 .* pi .* rand(num_users, 1);
    r = radius .* sqrt(rand(num_users, 1));

    x = r .* cos(theta);
    y = r .* sin(theta);
    users = [x, y];
end
end