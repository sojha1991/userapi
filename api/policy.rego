package userapi.policy

# Default deny
default allow = false

# Allow users with reader role to read users list
allow {
    input.action == "read"
    input.method == "GET"
    input.path == "/users"
    input.role == "reader"
}

# Allow users with admin role to read users list
allow {
    input.action == "read"
    input.method == "GET"
    input.path == "/users"
    input.role == "admin"
}

# Allow authenticated users to create users
allow {
    input.action == "create"
    input.method == "POST"
    input.path == "/users"
    input.role == "admin"
}

# Allow admin users to perform any action
allow {
    input.role == "admin"
}

