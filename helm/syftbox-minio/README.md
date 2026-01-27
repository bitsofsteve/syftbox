# SyftBox MinIO Helm Chart

Standalone MinIO deployment for SyftBox. Deploy this once and connect multiple SyftBox servers/clients.

## Quick Start

```bash
# 1. Deploy MinIO
helm install minio ./syftbox-minio --namespace syftbox --create-namespace

# 2. Deploy SyftBox server (pointing to MinIO)
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set minio.enabled=false \
  --set blobStore.endpoint=http://minio-minio.syftbox.svc.cluster.local:9000
```

## What It Does

1. Deploys MinIO (Bitnami chart)
2. Runs an init job that:
   - Creates the `syftbox-local` bucket
   - Creates access credentials for the SyftBox server
   - Prints connection values to use with syftbox-server

## Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `syftbox.bucketName` | Bucket for SyftBox data | `syftbox-local` |
| `syftbox.region` | Bucket region | `us-east-1` |
| `syftbox.accessKey` | Access key for SyftBox | (official dev key) |
| `syftbox.secretKey` | Secret key for SyftBox | (official dev key) |
| `minio.auth.rootUser` | MinIO root user | `minioadmin` |
| `minio.auth.rootPassword` | MinIO root password | `minioadmin` |
| `minio.persistence.size` | Storage size | `20Gi` |

## Connecting SyftBox Server

After deploying MinIO, connect the server with:

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  --set minio.enabled=false \
  --set blobStore.bucketName=syftbox-local \
  --set blobStore.region=us-east-1 \
  --set blobStore.endpoint=http://minio-minio.syftbox.svc.cluster.local:9000 \
  --set blobStore.accessKey=ptSLdKiwOi2LYQFZYEZ6 \
  --set blobStore.secretKey=GMDvYrAhWDkB2DyFMn8gU8I8Bg0fT3JGT6iEB7P8
```

Or use the example values file:

```bash
helm install syftbox-server ./syftbox-server \
  --namespace syftbox \
  -f syftbox-server/examples/values-with-external-minio.yaml
```

## Accessing MinIO Console

```bash
# Port forward the console
kubectl port-forward svc/minio-minio 9001:9001 -n syftbox

# Open http://localhost:9001
# Login: minioadmin / minioadmin
```

## Production Considerations

For production:
1. Change `minio.auth.rootUser` and `minio.auth.rootPassword`
2. Change `syftbox.accessKey` and `syftbox.secretKey`
3. Use `minio.mode: distributed` for high availability
4. Configure proper storage class for persistence
