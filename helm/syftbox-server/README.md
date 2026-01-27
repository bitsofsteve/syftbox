# SyftBox Server Helm Chart

A Helm chart for deploying the SyftBox server on Kubernetes.

## Overview

The SyftBox server is a Go application that:
- Manages client connections and authentication
- Synchronizes data between connected clients
- Provides the API for client operations
- **Requires** S3-compatible blob storage (MinIO or AWS S3)

## Prerequisites

- Kubernetes 1.19+
- Helm 3.2+
- Persistent volume provisioner
- **S3-compatible blob storage** (MinIO or AWS S3) - REQUIRED

## Building the Docker Image

```bash
# Clone the syftbox repository
git clone https://github.com/OpenMined/syftbox.git
cd syftbox

# Build the server image
docker build -f docker/Dockerfile.server -t myregistry/syftbox-server:latest .

# Push to your registry
docker push myregistry/syftbox-server:latest
```

## Installation

### Step 1: Deploy MinIO (or use existing S3)

The SyftBox server **requires** S3-compatible blob storage.

**Option A: Use the syftbox docker-compose (simplest for local dev)**
```bash
# From the syftbox repo
cd syftbox/docker
docker-compose up minio
```

**Option B: Deploy MinIO to Kubernetes**
```bash
# Install MinIO using Bitnami chart
helm repo add bitnami https://charts.bitnami.com/bitnami
helm install minio bitnami/minio \
  --namespace syftbox \
  --create-namespace \
  --set auth.rootUser=minioadmin \
  --set auth.rootPassword=minioadmin \
  --set defaultBuckets=syftbox-local

# Then create the service account with official credentials
# (or use the minio/init.d/setup.sh script from syftbox repo)
```

**Official dev credentials** (from `syftbox/minio/init.d/setup.sh`):
```
Bucket: syftbox-local
Region: us-east-1
Access Key: ptSLdKiwOi2LYQFZYEZ6
Secret Key: GMDvYrAhWDkB2DyFMn8gU8I8Bg0fT3JGT6iEB7P8
```

### Step 2: Deploy the Server

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  -f examples/values-development.yaml
```

### Development Mode

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set server.env=DEV \
  --set server.authEnabled="0" \
  --set blobStore.bucketName=syftbox-local \
  --set blobStore.region=us-east-1 \
  --set blobStore.endpoint=http://minio:9000 \
  --set blobStore.accessKey=minioadmin \
  --set blobStore.secretKey=minioadmin
```

### Production with Ingress

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set server.env=PROD \
  --set server.domain=syftbox.example.com \
  --set ingress.enabled=true \
  --set ingress.className=nginx \
  --set ingress.hosts[0].host=syftbox.example.com \
  --set ingress.hosts[0].paths[0].path=/ \
  --set ingress.hosts[0].paths[0].pathType=Prefix \
  --set blobStore.bucketName=my-syftbox-bucket \
  --set blobStore.region=us-east-1 \
  --set blobStore.existingSecret=s3-credentials
```

## Configuration

### Key Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `image.repository` | Image repository | `openmined/syftbox-server` |
| `image.tag` | Image tag | `""` (uses appVersion) |
| `deploymentType` | `deployment` or `statefulset` | `deployment` |
| `server.port` | Server port | `8080` |
| `server.env` | Environment (DEV/PROD) | `PROD` |
| `server.authEnabled` | Enable authentication ("1"/"0") | `"1"` |
| `server.emailEnabled` | Enable email ("1"/"0") | `"0"` |
| `server.domain` | Server domain | `""` |
| `service.type` | Service type | `ClusterIP` |
| `ingress.enabled` | Enable ingress | `false` |
| `persistence.size` | Storage size | `10Gi` |

### Blob Storage Parameters (REQUIRED)

| Parameter | Description | Default |
|-----------|-------------|---------|
| `blobStore.bucketName` | S3 bucket name | `syftbox` |
| `blobStore.region` | S3 region | `us-east-1` |
| `blobStore.endpoint` | S3 endpoint (required for MinIO) | `""` |
| `blobStore.accessKey` | S3 access key | `""` |
| `blobStore.secretKey` | S3 secret key | `""` |
| `blobStore.existingSecret` | Use existing secret for credentials | `""` |

### Full Configuration

See [values.yaml](values.yaml) for all available options.

## Blob Storage (REQUIRED)

The SyftBox server **requires** S3-compatible blob storage. This is not optional.

### Option 1: MinIO (Local/Development)

Using the official dev credentials from `syftbox/minio/init.d/setup.sh`:

```yaml
blobStore:
  bucketName: "syftbox-local"
  region: "us-east-1"
  endpoint: "http://minio:9000"
  accessKey: "ptSLdKiwOi2LYQFZYEZ6"
  secretKey: "GMDvYrAhWDkB2DyFMn8gU8I8Bg0fT3JGT6iEB7P8"
```

### Option 2: AWS S3

```yaml
blobStore:
  bucketName: "my-syftbox-bucket"
  region: "us-east-1"
  # No endpoint needed for AWS S3
  existingSecret: "s3-credentials"
  accessKeyKey: "aws-access-key-id"
  secretKeyKey: "aws-secret-access-key"
```

Create the secret:
```bash
kubectl create secret generic s3-credentials \
  --from-literal=aws-access-key-id=AKIAIOSFODNN7EXAMPLE \
  --from-literal=aws-secret-access-key=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY \
  -n syftbox
```

### Environment Variables

The server uses these environment variables:

| Variable | Description |
|----------|-------------|
| `SYFTBOX_ENV` | Environment mode (DEV/PROD) |
| `SYFTBOX_HTTP_ADDR` | HTTP listen address |
| `SYFTBOX_HTTP_DOMAIN` | Server domain |
| `SYFTBOX_AUTH_ENABLED` | Enable authentication ("1"/"0") |
| `SYFTBOX_EMAIL_ENABLED` | Enable email ("1"/"0") |
| `SYFTBOX_BLOB_BUCKET_NAME` | S3 bucket name (REQUIRED) |
| `SYFTBOX_BLOB_REGION` | S3 region (REQUIRED) |
| `SYFTBOX_BLOB_ENDPOINT` | S3 endpoint (for MinIO) |
| `SYFTBOX_BLOB_ACCESS_KEY` | S3 access key (REQUIRED) |
| `SYFTBOX_BLOB_SECRET_KEY` | S3 secret key (REQUIRED) |

## Exposing the Server

### ClusterIP (Default)

For in-cluster access only. Clients use the internal service DNS:

```
http://syftbox-server-syftbox-server.syftbox.svc.cluster.local:8080
```

### LoadBalancer

```yaml
service:
  type: LoadBalancer
  port: 8080
```

### Ingress

```yaml
ingress:
  enabled: true
  className: nginx
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
  hosts:
    - host: syftbox.example.com
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: syftbox-tls
      hosts:
        - syftbox.example.com
```

## Private Container Registry

```bash
# Create secret
kubectl create secret docker-registry my-registry-secret \
  --docker-server=myregistry.example.com \
  --docker-username=user \
  --docker-password=pass \
  -n syftbox

# Use in values
helm install syftbox-server ./syftbox-server \
  --set image.repository=myregistry.example.com/syftbox-server \
  --set imagePullSecrets[0].name=my-registry-secret \
  -n syftbox
```

## Upgrading

```bash
helm upgrade syftbox-server ./syftbox-server -f my-values.yaml -n syftbox
```

## Uninstalling

```bash
helm uninstall syftbox-server -n syftbox

# Delete PVCs if no longer needed
kubectl delete pvc -l app.kubernetes.io/instance=syftbox-server -n syftbox
```

## Troubleshooting

### Server Not Starting - "bucket_name required"

This error means blob storage is not configured. The server **requires** S3-compatible storage:

```bash
# Check if blobStore values are set
helm get values syftbox-server -n syftbox

# Ensure these are configured:
# - blobStore.bucketName
# - blobStore.region
# - blobStore.accessKey
# - blobStore.secretKey
# - blobStore.endpoint (for MinIO)
```

### Server Not Starting

```bash
# Check pod status
kubectl get pods -l app.kubernetes.io/name=syftbox-server -n syftbox
kubectl describe pod -l app.kubernetes.io/name=syftbox-server -n syftbox

# Check logs
kubectl logs -l app.kubernetes.io/name=syftbox-server -n syftbox
```

### Storage Issues

```bash
# Check PVC status
kubectl get pvc -l app.kubernetes.io/instance=syftbox-server -n syftbox

# Check storage class exists
kubectl get storageclass
```

### Clients Can't Connect

```bash
# Check service
kubectl get svc -l app.kubernetes.io/instance=syftbox-server -n syftbox

# Test connectivity from within cluster
kubectl run test-curl --rm -it --restart=Never --image=curlimages/curl -- \
  curl -v http://syftbox-server-syftbox-server:8080/health
```

## Examples

See the [examples/](examples/) directory for sample configurations:
- `values-minimal.yaml` - Minimal configuration with MinIO
- `values-production.yaml` - Production-ready setup
- `values-development.yaml` - Local development
