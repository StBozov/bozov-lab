set -eu

credentials=$(printf '%s:%s' "$ZO_ROOT_USER_EMAIL" "$ZO_ROOT_USER_PASSWORD" | base64 | tr -d '\n')
export OPENOBSERVE_AUTHORIZATION="Basic $credentials"

envsubst '${OPENOBSERVE_AUTHORIZATION}' < /etc/gateway/nginx.conf.template > /tmp/nginx.conf
exec nginx -c /tmp/nginx.conf -g 'daemon off;'
