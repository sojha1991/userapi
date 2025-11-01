# User API with OPA Authorization

A Flask-based REST API for managing users with GET and POST endpoints, 
Implemented Open Policy Agent (OPA) for fine-grained authorization.

## Features

- **GET /users** - Retrieve all users (requires authentication)
- **POST /users** - Create a new user (admin only)

## Setup

### Prerequisites

- Python 3.7 or higher
- pip (Python package installer)
- Docker, Helm, Minikube (for Kubernetes deployment)
- Ubuntu or similar Linux distribution (for automated installation)

### Installation

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd userapi
   ```

2. **Install Python dependencies:**
   ```bash
   cd api
   pip install -r requirements.txt
   ```

## Deployment with Minikube

This project includes a Makefile with convenient commands for deploying to Minikube using Helm.

### Minikube Prerequisites

- Ubuntu (or similar Linux distribution)
- sudo access
- Internet connection

### Quick Start - Complete Setup

Run the complete setup to install all tools, start Minikube, build, and deploy:

```bash
make setup
```

This above command will:
1. Install Docker, Minikube, Helm, and kubectl
2. Start and configure Minikube cluster
3. Build Docker image
4. Deploy application using Helm

### Step-by-Step Deployment

#### 1. Install Required Tools

Install all tools at once:
```bash
make install-all
```

Or install individually:
```bash
make install-docker      # Install Docker
make install-minikube    # Install Minikube
make install-helm        # Install Helm
make install-kubectl     # Install kubectl
```

#### 2. Setup Minikube

Start and configure Minikube cluster:
```bash
make setup-minikube
```

#### 3. Build Docker Image

Build locally (not using Minikube's Docker):
```bash
make docker-build
```

Or build the Docker image using Minikube's Docker daemon:
```bash
make build-image
```


#### 4. Deploy Application

Deploy the application using Helm:
```bash
make deploy
```

The `deploy` target automatically builds the image and deploys both the API and OPA using Helm.

### Accessing the Application

#### Option 1: Port Forwarding

In one terminal, set up port forwarding:
```bash
make port-forward
```

This forwards the API service to `http://localhost:5000`.

In another terminal, set up OPA port forwarding:
```bash
make port-forward-opa
```

This forwards the OPA service to `http://localhost:8181`.

#### Option 2: Minikube Service URL

Get the service URL:
```bash
minikube service userapi --url
```

Use the returned URL to access the API.

## Testing the API

### Test Authentication and Authorization

1. **Create a user(role admin) for first time using superadmin as bearer token(admin only):**
   ```bash
   curl -X POST http://localhost:5000/users \
     -H "Authorization: Bearer superadmin" \
     -H "Content-Type: application/json" \
     -d '{"name": "John Doe", "email": "john@example.com", "role": "admin"}'
   ```

2. **Get all users (with admin token):**
   ```bash
   curl -H "Authorization: Bearer superadmin" http://localhost:5000/users
   ```
   this will give user id aswell.

3. **Create a user(role reader) using userid of a admin user as bearer token(admin token):**
   ```bash
   curl -X POST http://localhost:5000/users \
     -H "Authorization: Bearer adminuserid" \
     -H "Content-Type: application/json" \
     -d '{"name": "John Doe", "email": "john@example.com", "role": "reader"}'
   ```
4. **Get all users (with reader token):**
   ```bash
   curl -H "Authorization: Bearer readeruserid" http://localhost:5000/users
   ```
  this will give only username and email.

5. **Create a user (admin only):**
   ```bash
   curl -X POST http://localhost:5000/users \
     -H "Authorization: Bearer superadmin" \
     -H "Content-Type: application/json" \
     -d '{"name": "John Doe", "email": "john@example.com", "role": "reader"}'
   ```

### Cleanup

Stop Minikube:
```bash
make stop-minikube
```

Delete Minikube cluster:
```bash
make delete-minikube
```

Undeploy application:
```bash
make undeploy
```

Complete cleanup (undeploy and delete Minikube):
```bash
make clean
```

## Running Manually (Local Development)

For local development without Kubernetes:

1. **Start OPA Server:**
   ```bash
   docker run -p 8181:8181 -v $(pwd)/api/policy.rego:/policy.rego \
     openpolicyagent/opa:latest run --server \
     --set=decision_logs.console=true /policy.rego
   ```

2. **Install Python dependencies:**
   ```bash
   cd api
   pip install -r requirements.txt
   ```

3. **Start Flask API:**
   ```bash
   python app.py
   ```

## Example Usage

### Using curl

1. **Create a user(role admin) for first time using superadmin as bearer token(admin only):**
   ```bash
   curl -X POST http://localhost:5000/users \
     -H "Authorization: Bearer superadmin" \
     -H "Content-Type: application/json" \
     -d '{"name": "John Doe", "email": "john@example.com", "role": "admin"}'
   ```

2. **Get all users (with admin token):**
   ```bash
   curl -H "Authorization: Bearer superadmin" http://localhost:5000/users
   ```
   this will give user id aswell.

3. **Create a user(role reader) using userid of a admin user as bearer token(admin token):**
   ```bash
   curl -X POST http://localhost:5000/users \
     -H "Authorization: Bearer adminuserid" \
     -H "Content-Type: application/json" \
     -d '{"name": "John Doe", "email": "john@example.com", "role": "reader"}'
   ```
4. **Get all users (with reader token):**
   ```bash
   curl -H "Authorization: Bearer readeruserid" http://localhost:5000/users
   ```
  this will give only username and email.

5. **Create a user (admin only):**
   ```bash
   curl -X POST http://localhost:5000/users \
     -H "Authorization: Bearer superadmin" \
     -H "Content-Type: application/json" \
     -d '{"name": "John Doe", "email": "john@example.com", "role": "reader"}'
   ```
## OPA Policy

The authorization policies are defined in `api/policy.rego` and loaded via Helm ConfigMap. Key policies include:

- **Readers** can read the users list (GET /users)
- **Admins** can read list of users with UserIDand create users (GET /users, POST /users)
- **superadmin users** (token: "superadmin") have full access to all endpoints
- Default deny for all other requests

### Updating the Policy

To modify policies:

1. Edit the policy in `helm/userapi/values.yaml` under `policy.rego`
2. Or edit `api/policy.rego` and update the Helm values
3. Redeploy:
   ```bash
   make deploy
   ```

The policy is loaded as a ConfigMap and mounted into the OPA pod automatically.

## Makefile Reference

### Installation Targets
- `make install-docker` - Install Docker on Ubuntu
- `make install-minikube` - Install Minikube on Ubuntu
- `make install-helm` - Install Helm on Ubuntu
- `make install-kubectl` - Install kubectl on Ubuntu
- `make install-all` - Install all tools

### Deployment Targets
- `make setup` - Complete setup (install tools, start minikube, build & deploy)
- `make docker-build` - Build Docker image locally
- `make build-image` - Build Docker image using Minikube's Docker daemon
- `make deploy` - Deploy application using Helm on Minikube
- `make undeploy` - Remove Helm deployment

### Management Targets
- `make port-forward` - Port forward to access service locally (port 5000)
- `make port-forward-opa` - Port forward OPA service (port 8181)
- `make setup-minikube` - Start and configure Minikube cluster
- `make start-minikube` - Start Minikube cluster
- `make stop-minikube` - Stop Minikube cluster
- `make delete-minikube` - Delete Minikube cluster
- `make clean` - Clean up resources and Minikube cluster

### Help
- `make help` - Show all available targets
