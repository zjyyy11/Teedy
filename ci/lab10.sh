#!/bin/bash
# 实验十：把 Teedy 部署到 minikube，并做滚动更新 / 扩缩容 / 服务暴露
set -e
export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
export KUBECONFIG=/root/.kube/config
cd "$(dirname "$0")/.."

STEP=${1:-all}

echo "== 集群状态 =="
minikube status || { echo "集群未运行，先启动"; minikube start --driver=docker --force --cpus=2 --memory=3500mb --cni=bridge --image-mirror-country=cn; }

if ! minikube image ls 2>/dev/null | grep -q 'teedy:1.12'; then
  echo "== 把 teedy:1.12 载入节点 =="
  minikube image load teedy:1.12
fi

echo "== apply 清单 =="
kubectl apply -f k8s/teedy-deployment.yaml
kubectl apply -f k8s/teedy-service.yaml

echo "== 等待滚动完成 =="
kubectl rollout status deployment/teedy --timeout=300s

echo "== 资源清单 =="
kubectl get deploy,pods,svc -o wide

PORT=$(kubectl get svc teedy-svc -o jsonpath='{.spec.ports[0].nodePort}')
NODEIP=$(minikube ip)
echo "== 访问校验 http://$NODEIP:$PORT/src/index.html =="
for i in 1 2 3 4 5 6 7 8 9 10; do
  CODE=$(curl -s -o /dev/null -w '%{http_code}' -m 10 "http://$NODEIP:$PORT/src/index.html" || true)
  echo "probe $i -> HTTP $CODE"
  [ "$CODE" = "200" ] && break
  sleep 5
done
[ "$CODE" = "200" ] || { echo "访问失败"; exit 1; }

echo "== 滚动更新演练（改环境变量触发新 ReplicaSet） =="
kubectl set env deployment/teedy LAB10_REV="$STEP-$(date +%H%M%S)"
kubectl rollout status deployment/teedy --timeout=300s
kubectl rollout history deployment/teedy | tail -3

echo "== 扩缩容演练 =="
kubectl scale deployment/teedy --replicas=2
kubectl rollout status deployment/teedy --timeout=300s
kubectl get pods -l app=teedy
kubectl scale deployment/teedy --replicas=1
kubectl rollout status deployment/teedy --timeout=300s

echo "== 最终状态 =="
kubectl get pods -l app=teedy -o wide
kubectl get svc teedy-svc
echo "LAB10 OK"
