# SyftBox Server Helm Chart

A Helm chart for deploying the SyftBox server on Kubernetes.

## Overview

The SyftBox server is a Go application that:
- Manages client connections and authentication
- Synchronizes data between connected clients
- Provides the API for client operations
- Supports optional S3/MinIO blob storage

## Prerequisites

- Kubernetes 1.19+
- Helm 3.2+
- Persistent volume provisioner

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

### Quick Start

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --create-namespace
```

### Development Mode

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set server.env=DEV \
  --set server.authEnabled="0"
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
  --set ingress.hosts[0].paths[0].pathType=Prefix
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
| `blobStore.enabled` | Enable S3/MinIO storage | `false` |

### Full Configuration

See [values.yaml](values.yaml) for all available options.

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

## Blob Storage (S3/MinIO)

For production, configure external blob storage:

```yaml
blobStore:
  enabled: true
  endpoint: "http://minio:9000"
  bucket: "syftbox"
  existingSecret: "minio-credentials"
  accessKeyKey: "access-key"
  secretKeyKey: "secret-key"
```

### Environment Variables

The server uses these environment variables:

| Variable | Description |
|----------|-------------|
| `SYFTBOX_ENV` | Environment mode (DEV/PROD) |
| `SYFTBOX_HTTP_ADDR` | HTTP listen address |
| `SYFTBOX_AUTH_ENABLED` | Enable authentication ("1"/"0") |
| `SYFTBOX_EMAIL_ENABLED` | Enable email ("1"/"0") |
| `SYFTBOX_DOMAIN` | Server domain |
| `SYFTBOX_BLOB_STORE_S3_ENDPOINT` | S3 endpoint |
| `SYFTBOX_BLOB_STORE_S3_BUCKET` | S3 bucket |
| `SYFTBOX_BLOB_STORE_S3_ACCESS_KEY` | S3 access key |
| `SYFTBOX_BLOB_STORE_S3_SECRET_KEY` | S3 secret key |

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
- `values-minimal.yaml` - Minimal configuration
- `values-production.yaml` - Production-ready setup
- `values-development.yaml` - Local development
