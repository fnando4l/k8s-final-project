#!/usr/bin/env bash
# Task 10: check the manifests, start Minikube and deploy everything automatically.
# Usage:  ./deploy.sh            (deploy everything, then open port-forwards)
#         ./deploy.sh --no-forward   (deploy only)
set -euo pipefail
cd "$(dirname "$0")"

GREEN=$'\033[0;32m'; RED=$'\033[0;31m'; YELLOW=$'\033[1;33m'; NC=$'\033[0m'
ok()   { echo "${GREEN}[ OK ]${NC} $*"; }
fail() { echo "${RED}[FAIL]${NC} $*"; exit 1; }
info() { echo "${YELLOW}[INFO]${NC} $*"; }

CONFIGMAPS=(mysql-config)
DEPLOYMENTS=(mysql jenkins nexus webapp)
SERVICES=(mysql jenkins nexus webapp)
FILES=(mysql-configmap.yaml pv.yaml pvc.yaml mysql-deployment.yaml jenkins-deployment.yaml \
       nexus-deployment.yaml webapp-deployment.yaml service.yaml Dockerfile)

echo "== Step 1: required tools and files =="
for tool in docker minikube kubectl; do
  command -v "$tool" >/dev/null 2>&1 && ok "$tool found" || fail "$tool is not installed"
done
for f in "${FILES[@]}"; do
  [ -f "$f" ] && ok "file $f" || fail "missing file $f"
done

echo "== Step 2: start Minikube =="
# Jenkins + Nexus + MySQL need about 6 GB. Colima defaults to 2 GB, so check first.
MEM_GB=$(( $(docker info --format '{{.MemTotal}}') / 1024 / 1024 / 1024 ))
if [ "$MEM_GB" -lt 6 ]; then
  fail "Docker VM has only ${MEM_GB} GB RAM. Run: minikube delete && colima stop && colima start --cpu 4 --memory 8 --disk 40  (then re-run ./deploy.sh)"
fi
ok "Docker VM has ${MEM_GB} GB RAM"
if minikube status >/dev/null 2>&1; then
  ok "Minikube already running"
else
  info "starting Minikube (4 CPUs, 6 GB RAM)"
  minikube start --cpus=4 --memory=6144
fi
kubectl config use-context minikube >/dev/null
kubectl wait --for=condition=Ready node/minikube --timeout=180s
ok "Kubernetes node is Ready"

echo "== Step 3: validate manifests =="
for f in mysql-configmap.yaml pv.yaml pvc.yaml mysql-deployment.yaml jenkins-deployment.yaml \
         nexus-deployment.yaml webapp-deployment.yaml service.yaml; do
  kubectl apply --dry-run=client -f "$f" >/dev/null && ok "valid: $f" || fail "invalid: $f"
done

echo "== Step 4: build the web app image inside Minikube =="
eval "$(minikube docker-env)"
docker build -t hello-webapp:1.0 .
ok "image hello-webapp:1.0 built"

echo "== Step 5: deploy =="
kubectl apply -f mysql-configmap.yaml
kubectl apply -f pv.yaml
kubectl apply -f pvc.yaml
kubectl apply -f mysql-deployment.yaml
kubectl apply -f jenkins-deployment.yaml
kubectl apply -f nexus-deployment.yaml
kubectl apply -f webapp-deployment.yaml
kubectl apply -f service.yaml

echo "== Step 6: check ConfigMaps, Deployments and Services =="
for c in "${CONFIGMAPS[@]}";  do kubectl get configmap "$c" >/dev/null 2>&1 && ok "configmap/$c exists" || fail "configmap/$c missing"; done
for d in "${DEPLOYMENTS[@]}"; do kubectl get deployment "$d" >/dev/null 2>&1 && ok "deployment/$d exists" || fail "deployment/$d missing"; done
for s in "${SERVICES[@]}";    do kubectl get service "$s" >/dev/null 2>&1 && ok "service/$s exists" || fail "service/$s missing"; done

echo "== Step 7: wait for pods =="
for d in "${DEPLOYMENTS[@]}"; do
  info "waiting for deployment/$d"
  kubectl rollout status "deployment/$d" --timeout=600s
done

echo "== Step 8: status =="
kubectl get configmap,pv,pvc,deployments,services,pods

if [ "${1:-}" != "--no-forward" ]; then
  echo "== Step 9: port-forwards (Mac + Docker driver) =="
  pkill -f "kubectl port-forward" 2>/dev/null || true
  nohup kubectl port-forward svc/jenkins 8080:8080 >/tmp/pf-jenkins.log 2>&1 &
  nohup kubectl port-forward svc/nexus   8081:8081 >/tmp/pf-nexus.log   2>&1 &
  nohup kubectl port-forward svc/webapp  8082:8080 >/tmp/pf-webapp.log  2>&1 &
  sleep 3
  ok "Jenkins  -> http://localhost:8080"
  ok "Nexus    -> http://localhost:8081"
  ok "Web app  -> http://localhost:8082"
fi
echo "${GREEN}Deployment finished.${NC}"
