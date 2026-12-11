#!/bin/bash
# 实验九：Jenkins 通过 wsl --cd 进来执行本脚本，$PWD 即 Jenkins 工作区（/mnt/d/...）
# 用法: lab9.sh build | run | save
set -o pipefail
ACTION="${1:-build}"
IMAGE="teedy:1.12"

case "$ACTION" in
  build)
    echo "[INFO] 构建上下文: $PWD"
    docker build -f Dockerfile.lab9 -t "$IMAGE" . || exit 1
    echo "--- images ---"
    docker images "$IMAGE"
    ;;

  run)
    echo "[INFO] 重启容器 teedy-lab9 (-p 8888:8080)"
    docker rm -f teedy-lab9 >/dev/null 2>&1
    docker run -d --name teedy-lab9 -p 8888:8080 "$IMAGE" || exit 1
    ok=0
    for i in $(seq 1 20); do
      code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://localhost:8888/src/index.html)
      echo "probe $i: HTTP ${code:-000}"
      if [ "$code" = "200" ]; then ok=1; break; fi
      sleep 2
    done
    if [ "$ok" = "1" ]; then
      echo "--- docker ps ---"
      docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
      exit 0
    fi
    echo "[ERROR] 20 次探测未拿到 200"
    docker logs --tail 30 teedy-lab9
    exit 1
    ;;

  save)
    echo "[INFO] 打标签 zjyyy11/teedy:1.12"
    docker tag "$IMAGE" zjyyy11/teedy:1.12 || exit 1
    if [ -n "$REGISTRY" ]; then
      echo "[INFO] REGISTRY=$REGISTRY，执行 push"
      docker tag "$IMAGE" "$REGISTRY/zjyyy11/teedy:1.12" && docker push "$REGISTRY/zjyyy11/teedy:1.12"
      exit $?
    fi
    echo "[INFO] 未配置 REGISTRY，跳过 push，改为 docker save 导出"
    mkdir -p target
    docker save -o target/teedy-1.12.tar zjyyy11/teedy:1.12 || exit 1
    ls -lh target/teedy-1.12.tar
    ;;

  *)
    echo "用法: $0 build|run|save"
    exit 2
    ;;
esac
