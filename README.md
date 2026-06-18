# Kubernetes Flask Demo

A minimal production-style Flask application stack deployed on Kind with PostgreSQL, Docker, and GitHub Actions.

## Architecture

![Architecture](architecture.png)

The stack consists of:
- Flask backend container
- PostgreSQL database container
- ClusterIP services for app and database
- Namespace isolation for production
- Readiness and liveness probes for reliability

## Local setup

### Prerequisites

- Docker
- Kind
- kubectl
- GitHub CLI or Git

### Create the cluster

```bash
kind create cluster --config kind-config.yaml
```

### Build and load the app image for Kind

```bash
docker build -t app:latest app
kind load docker-image app:latest
```

### Installed local CLI helpers

If `kubectl` or `kind` are not in your PATH, the repository includes local binaries in `tools/`.

If Docker Desktop is installed but not on your PATH, the helper scripts will use `C:\Program Files\Docker\Docker\resources\bin\docker.exe`.

### Deploy the application

```bash
kubectl apply -f k8s/
```

### Confirm resources

```bash
kubectl get pods -n production
kubectl get svc -n production
```

### Access the app

```bash
kubectl port-forward svc/flask-app 8080:8080 -n production
curl http://127.0.0.1:8080/health
curl http://127.0.0.1:8080/users
```

## Kubernetes resources

- `k8s/namespace.yaml` creates a dedicated namespace.
- `k8s/postgres-secret.yaml` stores database credentials.
- `k8s/postgres-deployment.yaml` runs PostgreSQL with probes and resource limits.
- `k8s/postgres-service.yaml` exposes the database internally.
- `k8s/app-deployment.yaml` runs the Flask app and injects secrets.
- `k8s/app-service.yaml` exposes the app internally.
- `k8s/ingress.yaml` defines an ingress rule for `flask.local`.

## Probes

The Flask app and PostgreSQL both use readiness and liveness probes:

- Readiness probes verify the service can serve requests before traffic is accepted.
- Liveness probes detect hung or failed containers so Kubernetes can restart them.

### Why these probes

Probes prevent traffic from reaching an unhealthy pod and allow Kubernetes to recover failed processes automatically.

### Tradeoffs

- Probes add startup latency and require the application to respond correctly.
- Misconfigured probes can cause premature restarts or delay availability.
- The chosen values balance fast recovery with stability on a low-resource laptop.

## CI/CD

The GitHub Actions workflow in `.github/workflows/deploy.yml`:

1. Checks out the repository.
2. Builds the Docker image from `app/Dockerfile`.
3. Logs in to Docker Hub using secrets.
4. Pushes the image to `DOCKERHUB_USER/flask-k8s-demo:latest`.
5. Applies Kubernetes manifests and updates the app image.

### Required secrets

- `DOCKERHUB_USER`
- `DOCKERHUB_TOKEN`
- `KUBECONFIG_BASE64`

## Failure simulation

### Scenario: wrong PostgreSQL password

1. Deploy the stack normally.
2. Introduce a bad password:

```bash
kubectl set env deployment/flask-app POSTGRES_PASSWORD=badpass -n production
```

3. Observe the application failure:

```bash
kubectl get pods -n production
kubectl logs -l app=flask-app -n production
kubectl describe pod -l app=flask-app -n production
```

### Root cause

The Flask app fails to connect to PostgreSQL because the database password in the deployment does not match the secret used by PostgreSQL.

### Fix

```bash
kubectl set env deployment/flask-app POSTGRES_PASSWORD=strongpassword -n production
kubectl rollout restart deployment/flask-app -n production
kubectl get pods -n production
```

### Expected result

The app should become ready and return `200 OK` for `/health` and a JSON list for `/users`.

## Scaling limitations

- Single replica for PostgreSQL and Flask limits high availability.
- No persistent volume is configured for PostgreSQL in this demo.
- Ingress is defined, but Kind requires an ingress controller to be installed.

## Production improvements

- Add a `PersistentVolumeClaim` for PostgreSQL storage.
- Use a managed database or separate database cluster.
- Add a deployment strategy with multiple replicas for the app.
- Add secrets management and TLS for ingress.
- Use separate namespaces or clusters per environment.
