# Instructions

## Prerequisites

Install the following:
- Docker
- Kubernetes (minikube or Docker Desktop)
- Helm 3.x
- kubectl

## Deployment Steps

### 1. Start Minikube

```bash
minikube start --cpus=4 --memory=8192
```

### 2. Enable Ingress

```bash
minikube addons enable ingress
```

### 3. Build Docker Image

```bash
docker build -t targets-web:latest .
```

### 4. Load Image into Minikube

```bash
minikube image load targets-web:latest
```

### 5. Deploy with Helm

```bash
helm install targets-app ./helm-chart \
  --namespace targets-app \
  --create-namespace \
  --set web.image.repository=targets-web \
  --set web.image.tag=latest \
  --set web.image.pullPolicy=IfNotPresent
```

### 6. Wait for Pods

```bash
kubectl wait --for=condition=ready pod --all -n targets-app --timeout=300s
```

### 7. Verify Deployment

```bash
kubectl get pods -n targets-app
kubectl get svc -n targets-app
kubectl get ingress -n targets-app
```

## Access the Application

### Option 1: Port Forward

```bash
kubectl port-forward -n targets-app svc/targets-web 8080:80
```

Then open: http://localhost:8080

### Option 2: Ingress

In a separate terminal:

```bash
minikube tunnel
```

Add to /etc/hosts:

```bash
echo "$(minikube ip) target.example.com" | sudo tee -a /etc/hosts
```

Then open: https://target.example.com

## Update Deployment

If you make changes to the code:

```bash
docker build -t targets-web:latest .
minikube image load targets-web:latest
kubectl rollout restart deployment/targets-web -n targets-app
```

## View Logs

```bash
kubectl logs -n targets-app -l app=targets-web --tail=50 -f
```

## Clean Up

```bash
helm uninstall targets-app -n targets-app
kubectl delete namespace targets-app
```

## Troubleshooting

### Pods not starting

```bash
kubectl describe pod -n targets-app -l app=targets-web
kubectl logs -n targets-app -l app=targets-web
```

### MySQL connection issues

```bash
kubectl exec -it -n targets-app deployment/mysql -- mysql -u targets -ppassword targets
```

### Image not found

Ensure image is loaded in minikube:

```bash
minikube image ls | grep targets-web
```

If not present, reload:

```bash
minikube image load targets-web:latest
```

## CI/CD Pipelines

Two pipeline configurations are provided:

### GitLab CI

File: .gitlab-ci.yml

Required CI/CD variables:
- CI_REGISTRY
- CI_REGISTRY_USER
- CI_REGISTRY_PASSWORD
- KUBE_CONFIG_STAGING (base64 encoded)
- KUBE_CONFIG_PROD (base64 encoded)

### GitHub Actions

File: .github/workflows/ci-cd.yml

Required secrets:
- GITHUB_TOKEN (auto-provided)
- KUBE_CONFIG_STAGING (base64 encoded)
- KUBE_CONFIG_PROD (base64 encoded)

## Architecture

The application consists of:
- Flask web application (Python)
- MySQL database
- NGINX Ingress for external access

Helm chart deploys:
- 2 web application replicas
- 1 MySQL instance with persistent storage
- Services for internal communication
- Ingress for external access
- ConfigMap with database seed data
- Secrets for database credentials

