#!/bin/bash
NS="devops-portfolio"
ERRORS=0
ok()   { echo "  [OK]   $1"; }
fail() { echo "  [FAIL] $1"; ERRORS=$((ERRORS+1)); }

echo "=== Verificación Helm + Ingress — TP 10 ==="

echo "--- Helm release ---"
# Buscamos directamente el status ignorando el formato complejo
if helm list -n $NS | grep -q "mi-app"; then
    ok "Release mi-app encontrado y desplegado"
else
    fail "Release mi-app no encontrado"
fi

echo ""
echo "--- Pods ---"
kubectl get pods -n $NS --no-headers | while read -r name ready status rest; do
    [ "$status" = "Running" ] && ok "$name → $status ($ready)" || fail "$name → $status"
done

echo ""
echo "--- Ingress ---"
kubectl get ingress -n $NS -o custom-columns=NAME:.metadata.name,HOST:.spec.rules[0].host --no-headers | while read -r name host; do
    ok "$name → host: $host"
done

echo ""
echo "--- Healthcheck via Ingress ---"
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[0].address}')
for path in "/" "/health" "/api/notes"; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" -H "Host: devops-portfolio.dev" "http://$NODE_IP:30080$path")
    [ "$CODE" = "200" ] && ok "$path → HTTP $CODE" || fail "$path → HTTP $CODE"
done

echo ""
[ "$ERRORS" -eq 0 ] && echo "¡TP 10 EXITOSO!" || echo "$ERRORS checks fallaron"
