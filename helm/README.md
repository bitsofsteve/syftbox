# SyftBox Kubernetes Helm Charts

Deploy SyftBox on Kubernetes for scalable, privacy-preserving data collaboration.

## Charts

| Chart | Description | Port |
|-------|-------------|------|
| [syftbox-server](./syftbox-server/) | Central synchronization server | 8080 |
| [syftbox-client](./syftbox-client/) | Client daemon | 7938 |
| [syftbox-minio](./syftbox-minio/) | MinIO object storage (required by server) | 9000 |

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           Kubernetes Cluster                                 │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │                          syftbox namespace                              │ │
│  │                                                                         │ │
│  │  ┌─────────────┐     ┌──────────────────┐     ┌──────────────────┐    │ │
│  │  │   MinIO     │◄────│  syftbox-server  │◄────│  syftbox-client  │    │ │
│  │  │   :9000     │     │     :8080        │     │  (alice) :7938   │    │ │
│  │  │             │     │                  │     └──────────────────┘    │ │
│  │  │  S3 Bucket  │     │  Go binary       │                              │ │
│  │  └─────────────┘     └──────────────────┘     ┌──────────────────┐    │ │
│  │                               ▲               │  syftbox-client  │    │ │
│  │                               └───────────────│  (bob) :7938     │    │ │
│  │                                               └──────────────────┘    │ │
│  └────────────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Prerequisites

- Kubernetes 1.19+
- Helm 3.2+
- kubectl configured for your cluster
- Storage provisioner (for persistent volumes)

## Quick Start

### Option A: Separate MinIO (Recommended for Production)

Deploy MinIO separately, then connect the server:

```bash
# 1. Create namespace
kubectl create namespace syftbox

# 2. Deploy MinIO
helm dependency update ./syftbox-minio
helm install minio ./syftbox-minio --namespace syftbox

# 3. Deploy server (connects to MinIO)
helm dependency update ./syftbox-server
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  -f syftbox-server/examples/values-with-external-minio.yaml

# 4. Deploy client
helm install alice ./syftbox-client \
  --namespace syftbox \
  --set client.email=alice@example.com
```

### Option B: Built-in MinIO (Quick Testing)

Deploy everything together (MinIO as subchart):

```bash
# 1. Create namespace
kubectl create namespace syftbox

# 2. Deploy server with built-in MinIO
helm dependency update ./syftbox-server
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  -f syftbox-server/examples/values-with-builtin-minio.yaml

# 3. Deploy client
helm install alice ./syftbox-client \
  --namespace syftbox \
  --set client.email=alice@example.com
```

### Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n syftbox

# Check services
kubectl get svc -n syftbox

# View server logs
kubectl logs -l app.kubernetes.io/name=syftbox-server -n syftbox
```

## Building Docker Images

SyftBox is written in Go. Build images from the [syftbox repository](https://github.com/OpenMined/syftbox):

```bash
# Clone the repo
git clone https://github.com/OpenMined/syftbox.git
cd syftbox

# Build server image
docker build -f docker/Dockerfile.server -t myregistry/syftbox-server:latest .

# Build client image
docker build -f docker/Dockerfile.client -t myregistry/syftbox-client:latest .

# Push to registry
docker push myregistry/syftbox-server:latest
docker push myregistry/syftbox-client:latest
```

## Configuration

### Server Key Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `server.env` | Environment (DEV/PROD) | `PROD` |
| `server.authEnabled` | Enable authentication | `"1"` |
| `minio.enabled` | Deploy MinIO as subchart | `false` |
| `blobStore.endpoint` | MinIO/S3 endpoint | (required) |
| `blobStore.bucketName` | S3 bucket name | `syftbox-local` |
| `blobStore.accessKey` | S3 access key | (official dev key) |

### Client Key Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `client.email` | Client identity (required) | `user@example.com` |
| `client.server.url` | Server URL | `http://syftbox-server:8080` |
| `client.daemonPort` | Daemon API port | `7938` |

See individual chart READMEs for full configuration options.

## Deployment Scenarios

### Development

```bash
# Server with auth disabled
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  -f syftbox-server/examples/values-with-builtin-minio.yaml \
  --set server.env=DEV \
  --set server.authEnabled="0"

# Client
helm install dev-client ./syftbox-client \
  --namespace syftbox \
  --set client.email=dev@example.com
```

### Production

```bash
# Deploy MinIO separately with proper storage
helm install minio ./syftbox-minio \
  --namespace syftbox \
  --set minio.persistence.size=100Gi \
  --set minio.auth.rootPassword=CHANGE_ME

# Server with ingress
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  -f syftbox-server/examples/values-with-external-minio.yaml \
  --set server.env=PROD \
  --set server.domain=syftbox.example.com \
  --set ingress.enabled=true \
  --set ingress.className=nginx

# Clients
helm install alice ./syftbox-client \
  --namespace syftbox \
  --set client.email=alice@example.com \
  --set client.server.url=https://syftbox.example.com
```

### Multiple Clients

```bash
for user in alice bob carol; do
  helm install $user ./syftbox-client \
    --namespace syftbox \
    --set client.email=${user}@example.com
done
```

## Using External S3 (AWS)

To use AWS S3 instead of MinIO:

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set minio.enabled=false \
  --set blobStore.bucketName=my-syftbox-bucket \
  --set blobStore.region=us-east-1 \
  --set blobStore.endpoint="" \
  --set blobStore.existingSecret=aws-credentials
```

## Troubleshooting

### Server shows "bucket_name required" error

MinIO/S3 is not configured. Either:
1. Enable built-in MinIO: `--set minio.enabled=true`
2. Or deploy syftbox-minio separately and configure `blobStore.endpoint`

### Server can't connect to MinIO

Check the MinIO service is running:
```bash
kubectl get svc -n syftbox | grep minio
kubectl logs -l app.kubernetes.io/name=minio -n syftbox
```

### Clients can't connect to server

```bash
# Check server is running
kubectl get pods -l app.kubernetes.io/name=syftbox-server -n syftbox

# Test connectivity from within cluster
kubectl run test-curl --rm -it --restart=Never --image=curlimages/curl -- \
  curl -v http://syftbox-server-syftbox-server:8080/health
```

## Uninstalling

```bash
# Uninstall releases
helm uninstall syftbox-server -n syftbox
helm uninstall alice -n syftbox
helm uninstall minio -n syftbox

# Clean up PVCs (data will be lost)
kubectl delete pvc --all -n syftbox

# Delete namespace
kubectl delete namespace syftbox
```

## License

Apache 2.0
