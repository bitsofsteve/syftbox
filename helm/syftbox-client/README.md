# SyftBox Client Helm Chart

A Helm chart for deploying SyftBox clients on Kubernetes.

## Overview

The SyftBox client is a Go application that:
- Connects to a SyftBox server
- Maintains a local data directory synced with the server
- Runs as a daemon with API on port 7938

## Prerequisites

- Kubernetes 1.19+
- Helm 3.2+
- A running SyftBox server (see [syftbox-server](../syftbox-server/README.md))

## Building the Docker Image

```bash
# Clone the syftbox repository
git clone https://github.com/OpenMined/syftbox.git
cd syftbox

# Build the client image
docker build -f docker/Dockerfile.client -t myregistry/syftbox-client:latest .

# Push to your registry
docker push myregistry/syftbox-client:latest
```

## Installation

### Quick Start

```bash
helm install my-client ./syftbox-client \
  --namespace syftbox \
  --create-namespace \
  --set client.email=alice@example.com \
  --set client.server.url=http://syftbox-server-syftbox-server:8080
```

### Using Custom Values

```bash
cat > my-values.yaml <<EOF
client:
  email: "alice@example.com"
  server:
    url: "http://syftbox-server-syftbox-server.syftbox.svc.cluster.local:8080"

persistence:
  size: 10Gi
EOF

helm install alice-client ./syftbox-client -f my-values.yaml -n syftbox
```

## Connecting to the Server

### In-Cluster Connection

When both server and client are in the same Kubernetes cluster:

```yaml
client:
  server:
    # Pattern: http://<release-name>-syftbox-server.<namespace>.svc.cluster.local:8080
    url: "http://syftbox-server-syftbox-server.syftbox.svc.cluster.local:8080"
```

### External Server Connection

When connecting to a server outside the cluster:

```yaml
client:
  server:
    url: "https://syftbox.example.com"
```

## Configuration

### Required Parameters

| Parameter | Description |
|-----------|-------------|
| `client.email` | Client identity email address |

### Key Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `image.repository` | Image repository | `openmined/syftbox-client` |
| `image.tag` | Image tag | `""` (uses appVersion) |
| `deploymentType` | `deployment` or `statefulset` | `deployment` |
| `client.server.url` | SyftBox server URL | `http://syftbox-server:8080` |
| `client.daemonPort` | Client daemon API port | `7938` |
| `persistence.enabled` | Enable persistent storage | `true` |
| `persistence.size` | Storage size | `5Gi` |

### Full Configuration

See [values.yaml](values.yaml) for all available options.

### Environment Variables

The client uses these environment variables:

| Variable | Description |
|----------|-------------|
| `SYFTBOX_SERVER_URL` | Server URL to connect to |

## Multiple Clients

To deploy multiple clients, install the chart multiple times with different release names:

```bash
# Client 1
helm install alice ./syftbox-client \
  --set client.email=alice@example.com \
  --set client.server.url=http://syftbox-server-syftbox-server:8080 \
  -n syftbox

# Client 2
helm install bob ./syftbox-client \
  --set client.email=bob@example.com \
  --set client.server.url=http://syftbox-server-syftbox-server:8080 \
  -n syftbox
```

## Private Container Registry

```bash
# Create secret
kubectl create secret docker-registry my-registry-secret \
  --docker-server=myregistry.example.com \
  --docker-username=user \
  --docker-password=pass \
  -n syftbox

# Reference in values
helm install my-client ./syftbox-client \
  --set image.repository=myregistry.example.com/syftbox-client \
  --set imagePullSecrets[0].name=my-registry-secret \
  -n syftbox
```

## Upgrading

```bash
helm upgrade my-client ./syftbox-client -f my-values.yaml -n syftbox
```

## Uninstalling

```bash
helm uninstall my-client -n syftbox

# Note: PVCs are not automatically deleted
kubectl delete pvc -l app.kubernetes.io/instance=my-client -n syftbox
```

## Troubleshooting

### Client Can't Connect to Server

```bash
# Check pod logs
kubectl logs -l app.kubernetes.io/instance=my-client -n syftbox

# Check server URL is reachable
kubectl run test-curl --rm -it --restart=Never --image=curlimages/curl -- \
  curl -v http://syftbox-server-syftbox-server:8080/health
```

### Pod Not Starting

```bash
# Check pod events
kubectl describe pod -l app.kubernetes.io/instance=my-client -n syftbox

# Check PVC is bound
kubectl get pvc -l app.kubernetes.io/instance=my-client -n syftbox
```

## Examples

See the [examples/](examples/) directory for sample configurations.
