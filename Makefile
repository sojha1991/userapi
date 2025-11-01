.PHONY: help install-curl install-docker install-minikube install-helm install-kubectl install-all setup-minikube start-minikube stop-minikube delete-minikube docker-build build-image load-image deploy undeploy status clean setup port-forward port-forward-opa 

MINIKUBE := minikube
KUBECTL := kubectl
HELM := helm
API_DIR := api
HELM_DIR := helm/userapi
IMAGE_NAME := userapi
IMAGE_TAG := latest
RELEASE_NAME := userapi
API_URL :=
TEST_TOKEN_ADMIN := superadmin
TEST_TOKEN_READER := reader123

help:
	@echo "Available targets:"
	@echo ""
	@echo "Installation setups:"
	@echo "  make install-docker        - Install Docker on Ubuntu"
	@echo "  make install-minikube      - Install Minikube on Ubuntu"
	@echo "  make install-helm        - Install Helm on Ubuntu"
	@echo "  make install-kubectl      - Install kubectl on Ubuntu"
	@echo "  make install-all          - Install Docker, Minikube, Helm, and kubectl"
	@echo ""
	@echo "Minikube setup:"
	@echo "  make setup-minikube       - Start and configure Minikube cluster"
	@echo "  make start-minikube       - Start Minikube cluster"
	@echo ""
	@echo "Deployment :"
	@echo "  make setup                - Complete setup (install tools, start minikube, build & deploy)"
	@echo "  make docker-build         - Build Docker image locally"
	@echo "  make build-image          - Build Docker image using Minikube's Docker daemon"
	@echo "  make load-image           - Load Docker image into Minikube"
	@echo "  make deploy               - Deploy application using Helm on Minikube"
	@echo "  make undeploy             - Remove Helm deployment"
	@echo ""
	@echo "Management :"
	@echo "  make port-forward         - Port forward to access service locally"
	@echo "  make port-forward-opa     - Port forward OPA service"
	@echo ""
	@echo "Cleanup :"
	@echo "  make stop-minikube        - Stop Minikube cluster"
	@echo "  make delete-minikube       - Delete Minikube cluster"
	@echo "  make clean                - Clean up resources and Minikube cluster"

install-curl:
	@echo "Checking for curl..."
	@command -v curl >/dev/null 2>&1 || { echo "curl is not installed. Installing..."; sudo apt-get update && sudo apt-get install -y curl; echo "curl installed successfully!"; } || { echo "curl is already installed"; }

install-docker: install-curl
	@echo "Installing Docker on Ubuntu..."
	@command -v docker >/dev/null 2>&1 && { echo "Docker is already installed"; docker --version; exit 0; } || true
	@echo "Removing old Docker versions (if any)..."
	@sudo apt-get remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true
	@echo "Setting up Docker repository..."
	@sudo apt-get update
	@sudo apt-get install -y ca-certificates curl gnupg lsb-release
	@sudo mkdir -p /etc/apt/keyrings
	@curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
	@echo "deb [arch=$$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $$(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
	@echo "Installing Docker Engine..."
	@sudo apt-get update
	@sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
	@echo "Adding current user to docker group..."
	@sudo usermod -aG docker $$USER || echo "Note: You may need to log out and back in for docker group changes to take effect"
	@echo "Starting Docker service..."
	@sudo systemctl start docker
	@sudo systemctl enable docker
	@echo "Docker installed successfully!"
	@sudo docker --version
	
install-minikube: install-docker
	@echo "Installing Minikube on Ubuntu..."
	@command -v $(MINIKUBE) >/dev/null 2>&1 && { echo "Minikube is already installed"; exit 0; } || true
	@echo "Downloading Minikube..."
	@curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
	@sudo install minikube-linux-amd64 /usr/local/bin/minikube
	@rm minikube-linux-amd64
	@echo "Minikube installed successfully!"
	@$(MINIKUBE) version

install-helm:
	@echo "Installing Helm on Ubuntu..."
	@command -v $(HELM) >/dev/null 2>&1 && { echo "Helm is already installed"; exit 0; } || true
	@echo "Downloading Helm..."
	@curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
	@echo "Helm installed successfully!"
	@$(HELM) version

install-kubectl:
	@echo "Installing kubectl on Ubuntu..."
	@command -v $(KUBECTL) >/dev/null 2>&1 && { echo "kubectl is already installed"; exit 0; } || true
	@echo "Downloading kubectl..."
	@curl -LO "https://dl.k8s.io/release/$$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
	@sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
	@rm kubectl
	@echo "kubectl installed successfully!"
	@$(KUBECTL) version --client

install-all: install-docker install-minikube install-helm install-kubectl
	@echo "All tools installed successfully!"

setup-minikube:
	@echo "Setting up Minikube..."
	@echo "Starting Minikube cluster..."
	@$(MINIKUBE) status 2>/dev/null | grep -q "Running" && echo "Minikube is already running" || $(MINIKUBE) start --driver=docker
	@echo "Configuring kubectl to use Minikube context..."
	@$(MINIKUBE) kubectl -- config use-context minikube || true
	@echo "Enabling Minikube addons..."
	@$(MINIKUBE) addons enable metrics-server || true
	@echo "Minikube setup complete!"
	@$(MINIKUBE) status

start-minikube:
	@echo "Starting Minikube cluster..."
	@$(MINIKUBE) start --driver=docker || $(MINIKUBE) status | grep -q "Running" && echo "Minikube is already running"

stop-minikube:
	@echo "Stopping Minikube cluster..."
	@$(MINIKUBE) stop

delete-minikube:
	@echo "Deleting Minikube cluster..."
	@$(MINIKUBE) delete

# Build Docker image locally
docker-build:
	@echo "Building Docker image locally"
	@cd $(API_DIR) && \
	docker build -t $(IMAGE_NAME):$(IMAGE_TAG) .
	@echo "Docker image built successfully."


# Build Docker image using Minikube's Docker daemon
build-image:
	@echo "Building Docker image using Minikube's Docker daemon..."
	@command -v $(MINIKUBE) >/dev/null 2>&1 || { echo "Minikube is not installed. Run 'make install-minikube' first."; exit 1; }
	@$(MINIKUBE) status 2>/dev/null | grep -q "Running" || { echo "Minikube is not running. Run 'make setup-minikube' first."; exit 1; }
	@echo "Configuring Docker to use Minikube's Docker daemon..."
	@eval $$($(MINIKUBE) docker-env) && \
	cd $(API_DIR) && \
	docker build -t $(IMAGE_NAME):$(IMAGE_TAG) .
	@echo "Docker image built successfully."

# Load image into Minikube
load-image:
	@echo "Loading Docker image into Minikube..."
	@$(MINIKUBE) image load $(IMAGE_NAME):$(IMAGE_TAG) || echo "Image not found locally. Use 'make build-image' first."

deploy: build-image
	@echo "Deploying application using Helm on Minikube..."
	@echo "Installing Helm chart..."
	@cd $(HELM_DIR)/.. && \
	$(HELM) upgrade --install $(RELEASE_NAME) ./userapi \
		--set image.repository=$(IMAGE_NAME) \
		--set image.tag=$(IMAGE_TAG) \
		--set image.pullPolicy=Never
	@echo "Waiting for deployments to be ready..."
	@$(MINIKUBE) kubectl -- wait --for=condition=available --timeout=300s deployment/$(RELEASE_NAME) || true
	@$(MINIKUBE) kubectl -- wait --for=condition=available --timeout=300s deployment/opa || true
	@echo "Deployment complete!"

undeploy:
	@echo "Removing Helm deployment..."
	@$(HELM) uninstall $(RELEASE_NAME) || echo "Release not found or already deleted"
	@echo "Undeploy complete!"

clean:
	@echo "Cleaning up resources..."
	@$(MAKE) undeploy || true
	@$(MAKE) delete-minikube || true
	@echo "Cleanup complete!"

setup: install-all setup-minikube deploy
	@echo "=== Setup Complete ==="
	@echo "Application is deployed on Minikube!"

port-forward:
	@echo "Setting up port forwarding..."
	@$(MINIKUBE) kubectl -- port-forward svc/$(RELEASE_NAME) 5000:5000

port-forward-opa:
	@echo "Setting up port forwarding for OPA..."
	@$(MINIKUBE) kubectl -- port-forward svc/$(RELEASE_NAME)-opa 8181:8181

