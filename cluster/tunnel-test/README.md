# Tunnel test page

A static `nginx` page at `https://test.bozov-lab.com`, kept as proof that the public path works. Its route goes straight to the Service `hello` in `tunnel-test`, not through Traefik. Do not delete it without replacing its route.

Apply with `kubectl apply -k cluster/tunnel-test`.
