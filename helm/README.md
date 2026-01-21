# SyftBox Kubernetes Helm Charts

Deploy SyftBox on Kubernetes for scalable, privacy-preserving data collaboration.

## What is SyftBox?

SyftBox is a platform for secure, privacy-preserving data collaboration. It enables:

- **Data Owners** to keep data on their own infrastructure while allowing approved computations
- **Data Scientists** to run analyses on distributed data without direct access
- **Organizations** to collaborate on sensitive data without sharing raw information

## Architecture

```
                    ┌─────────────────────────────────────────────────────────────┐
                    │                     Kubernetes Cluster                       │
                    │                                                              │
                    │  ┌─────────────────────────────────────────────────────────┐│
                    │  │                    syftbox namespace                     ││
                    │  │                                                          ││
┌──────────────┐    │  │  ┌──────────────────┐      ┌──────────────────┐        ││
│   External   │    │  │  │  syftbox-server  │      │  syftbox-client  │        ││
│    Users     │────┼──┼──│     :8080        │◄─────│  (alice)         │        ││
│              │    │  │  │                  │      │  daemon :7938    │        ││
└──────────────┘    │  │  │  Go binary       │      └──────────────────┘        ││
                    │  │  └──────────────────┘                                   ││
                    │  │           ▲                 ┌──────────────────┐        ││
                    │  │           │                 │  syftbox-client  │        ││
                    │  │           └─────────────────│  (bob)           │        ││
                    │  │                             │  daemon :7938    │        ││
                    │  │                             └──────────────────┘        ││
                    │  └─────────────────────────────────────────────────────────┘│
                    └─────────────────────────────────────────────────────────────┘
```

## Charts

| Chart | Description | Port |
|-------|-------------|------|
| [syftbox-server](./syftbox-server/) | Central synchronization server | 8080 |
| [syftbox-client](./syftbox-client/) | Client daemon | 7938 |

## Quick Start

### Prerequisites

- Kubernetes 1.19+
- Helm 3.2+
- kubectl configured for your cluster
- Storage provisioner (for persistent volumes)

### 1. Deploy the Server

```bash
# Create namespace
kubectl create namespace syftbox

# Install server
helm install syftbox-server ./syftbox-server \
  --namespace syftbox
```

### 2. Deploy a Client

```bash
# Install client connected to server
helm install alice ./syftbox-client \
  --namespace syftbox \
  --set client.email=alice@example.com \
  --set client.server.url=http://syftbox-server-syftbox-server:8080
```

### 3. Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n syftbox

# Check services
kubectl get svc -n syftbox
```

## Building Docker Images

SyftBox is written in Go. Build images from the [syftbox repository](https://github.com/OpenMined/syftbox):

### Server Image

```bash
# Clone the repo
git clone https://github.com/OpenMined/syftbox.git
cd syftbox

# Build server image
docker build -f docker/Dockerfile.server -t myregistry/syftbox-server:latest .

# Push to registry
docker push myregistry/syftbox-server:latest
```

### Client Image

```bash
# Build client image
docker build -f docker/Dockerfile.client -t myregistry/syftbox-client:latest .

# Push to registry
docker push myregistry/syftbox-client:latest
```

### Using Different Registries

**Docker Hub:**
```bash
docker build -f docker/Dockerfile.server -t openmined/syftbox-server:latest .
docker push openmined/syftbox-server:latest
```

**GitHub Container Registry (GHCR):**
```bash
docker build -f docker/Dockerfile.server -t ghcr.io/openmined/syftbox-server:latest .
docker push ghcr.io/openmined/syftbox-server:latest
```

**Azure Container Registry (ACR):**
```bash
az acr login --name myregistry
docker build -f docker/Dockerfile.server -t myregistry.azurecr.io/syftbox-server:latest .
docker push myregistry.azurecr.io/syftbox-server:latest
```

**Amazon ECR:**
```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789.dkr.ecr.us-east-1.amazonaws.com
docker build -f docker/Dockerfile.server -t 123456789.dkr.ecr.us-east-1.amazonaws.com/syftbox-server:latest .
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/syftbox-server:latest
```

## Deployment Scenarios

### Development (Local)

```bash
# Server with auth disabled
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set server.env=DEV \
  --set server.authEnabled="0" \
  --set persistence.size=1Gi

# Client
helm install dev-client ./syftbox-client \
  --namespace syftbox \
  --set client.email=dev@example.com \
  --set client.server.url=http://syftbox-server-syftbox-server:8080 \
  --set persistence.size=1Gi
```

### Production

```bash
# Server with ingress and blob storage
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set server.env=PROD \
  --set server.domain=syftbox.example.com \
  --set ingress.enabled=true \
  --set ingress.className=nginx \
  --set ingress.hosts[0].host=syftbox.example.com \
  --set ingress.hosts[0].paths[0].path=/ \
  --set ingress.hosts[0].paths[0].pathType=Prefix \
  --set persistence.size=100Gi

# Client
helm install alice ./syftbox-client \
  --namespace syftbox \
  --set client.email=alice@example.com \
  --set client.server.url=https://syftbox.example.com \
  --set persistence.size=20Gi
```

### Multiple Clients

```bash
# Deploy multiple clients
for user in alice bob carol; do
  helm install $user ./syftbox-client \
    --namespace syftbox \
    --set client.email=${user}@example.com \
    --set client.server.url=http://syftbox-server-syftbox-server:8080
done
```

## Configuration

### Server Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `image.repository` | Image repository | `openmined/syftbox-server` |
| `server.port` | Server port | `8080` |
| `server.env` | Environment (DEV/PROD) | `PROD` |
| `server.authEnabled` | Enable authentication | `"1"` |
| `service.type` | Service type | `ClusterIP` |
| `ingress.enabled` | Enable ingress | `false` |
| `persistence.size` | Storage size | `10Gi` |
| `blobStore.enabled` | Enable S3/MinIO storage | `false` |

See [syftbox-server/values.yaml](./syftbox-server/values.yaml) for full options.

### Client Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `image.repository` | Image repository | `openmined/syftbox-client` |
| `client.email` | Client identity (required) | `user@example.com` |
| `client.server.url` | Server URL | `http://syftbox-server:8080` |
| `client.daemonPort` | Daemon API port | `7938` |
| `persistence.size` | Storage size | `5Gi` |

See [syftbox-client/values.yaml](./syftbox-client/values.yaml) for full options.

## Private Container Registry

```bash
# Create secret
kubectl create secret docker-registry my-registry-secret \
  --docker-server=myregistry.example.com \
  --docker-username=user \
  --docker-password=pass \
  -n syftbox

# Use in Helm
helm install syftbox-server ./syftbox-server \
  --set image.repository=myregistry.example.com/syftbox-server \
  --set imagePullSecrets[0].name=my-registry-secret \
  -n syftbox
```

## Upgrading

```bash
helm upgrade syftbox-server ./syftbox-server -f values.yaml -n syftbox
helm upgrade alice ./syftbox-client -f alice-values.yaml -n syftbox
```

## Uninstalling

```bash
# Uninstall releases
helm uninstall syftbox-server -n syftbox
helm uninstall alice -n syftbox

# Clean up PVCs (data will be lost)
kubectl delete pvc -l app.kubernetes.io/name=syftbox-server -n syftbox
kubectl delete pvc -l app.kubernetes.io/name=syftbox-client -n syftbox

# Delete namespace
kubectl delete namespace syftbox
```

## Development

### Linting Charts

```bash
helm lint ./syftbox-server
helm lint ./syftbox-client
```

### Testing Templates

```bash
helm template test ./syftbox-server
helm template test ./syftbox-client --set client.email=test@example.com
```

## Troubleshooting

See the troubleshooting sections in individual chart READMEs:
- [Server Troubleshooting](./syftbox-server/README.md#troubleshooting)
- [Client Troubleshooting](./syftbox-client/README.md#troubleshooting)

## License

Apache 2.0 - See [LICENSE](../LICENSE) for details.
