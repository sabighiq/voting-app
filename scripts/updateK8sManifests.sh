#!/bin/bash
set -euo pipefail

SERVICE=$1
IMAGE_REPO=$2
TAG=$3
SOURCES_DIR=$4
PAT=${5:-}
REGISTRY=${6:-iquyanazurecincd.azurecr.io}

if [ "$PAT" = '$(GIT_PAT)' ] || [ "$PAT" = "__NO_PAT__" ]; then
  PAT=""
fi

cd "$SOURCES_DIR"

if [ -n "$PAT" ]; then
  remote_url=$(git remote get-url origin)
  remote_url=${remote_url#https://}
  git remote set-url origin "https://anything:${PAT}@${remote_url}"
  git config --unset-all http.https://dev.azure.com/.extraheader || true
fi

echo "Updating $SERVICE to tag: $TAG"

echo "BEFORE:"
grep "image:" k8s-specifications/$SERVICE-deployment.yaml

sed -i "s|\(.*- image:\).*|\1 $REGISTRY/$IMAGE_REPO:$TAG|g" \
    k8s-specifications/$SERVICE-deployment.yaml

echo "AFTER:"
grep "image:" k8s-specifications/$SERVICE-deployment.yaml

git config user.email "azure-pipelines@local"
git config user.name "Azure Pipelines"

git add k8s-specifications/$SERVICE-deployment.yaml
if git diff --cached --quiet; then
  echo "No manifest changes to commit."
  exit 0
fi

git commit -m "Update $SERVICE image to $IMAGE_REPO:$TAG [skip ci]"
git push origin HEAD:main
