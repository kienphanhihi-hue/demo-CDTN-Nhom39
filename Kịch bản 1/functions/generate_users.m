function users = generate_users(num_users, radius)
theta = 2.0 .* pi .* rand(num_users, 1);
r = radius .* sqrt(rand(num_users, 1));

x = r .* cos(theta);
y = r .* sin(theta);
users = [x, y];
end