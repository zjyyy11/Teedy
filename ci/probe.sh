ok=0
for i in $(seq 1 20); do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://localhost:8888/src/index.html)
  echo "probe $i: HTTP $code"
  if [ "$code" = "200" ]; then ok=1; break; fi
  sleep 2
done
if [ "$ok" = "1" ]; then
  echo '--- docker ps ---'
  docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
  exit 0
fi
echo '[ERROR] no HTTP 200 after 20 probes'
docker logs --tail 30 teedy-lab9
exit 1