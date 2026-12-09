#!/bin/bash -e
# Print the digest a public Docker Hub image tag currently points at.

repo=${1%%:*}
tag=${1#*:}
token=$(curl -fsS "https://auth.docker.io/token?service=registry.docker.io&scope=repository:$repo:pull" | sed -E 's/.*"token":"([^"]+)".*/\1/')
digest=$(curl -fsSI -H "Authorization: Bearer $token" \
  -H "Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json" \
  "https://registry-1.docker.io/v2/$repo/manifests/$tag" | tr -d '\r' | awk 'tolower($1) == "docker-content-digest:" {print $2}')
if [[ "$digest" != sha256:* ]]; then
  echo "Couldn't find the digest of $1" >&2
  exit 1
fi
echo "$digest"
