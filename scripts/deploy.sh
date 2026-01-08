#!/bin/bash
set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
cd "$PROJECT_ROOT"

if ! minikube status > /dev/null 2>&1; then
    minikube start --cpus=4 --memory=8192
fi

minikube addons enable ingress

docker buildx build --platform=linux/amd64 -t targets-web:latest --load -f Dockerfile .

minikube image load targets-web:latest

kubectl delete deployment targets-web -n targets-app 2>/dev/null || true

helm upgrade --install targets-app ./helm-chart \
  --namespace targets-app \
  --create-namespace \
  --set web.image.repository=targets-web \
  --set web.image.tag=latest \
  --set web.image.pullPolicy=IfNotPresent \
  --wait \
  --timeout 5m

kubectl wait --for=condition=ready pod --all -n targets-app --timeout=300s

MINIKUBE_IP=$(minikube ip)
if ! grep -q "target.example.com" /etc/hosts; then
    echo "$MINIKUBE_IP target.example.com" | sudo tee -a /etc/hosts > /dev/null
fi

echo "Deployed. Access: kubectl port-forward -n targets-app svc/targets-web 8080:80"
