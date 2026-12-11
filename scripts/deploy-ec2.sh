
#!/bin/bash
set -Eeuo pipefail

AWS_REGION="$1"
AWS_ACCOUNT_ID="$2"
ECR_REPOSITORY="$3"
IMAGE_TAG="$4"

ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_URI="${ECR_REGISTRY}/${ECR_REPOSITORY}:${IMAGE_TAG}"

echo "Starting deployment..."
echo "Image: ${IMAGE_URI}"

aws ecr get-login-password --region "$AWS_REGION" |
  docker login --username AWS --password-stdin "$ECR_REGISTRY"

docker pull "$IMAGE_URI"

docker rm -f devops-flask-previous 2>/dev/null || true

if docker container inspect devops-flask-app >/dev/null 2>&1; then
    docker stop devops-flask-app
    docker rename devops-flask-app devops-flask-previous
fi

if docker run -d \
    --name devops-flask-app \
    --restart unless-stopped \
    -p 80:5000 \
    -e APP_VERSION="$IMAGE_TAG" \
    "$IMAGE_URI"; then

    for attempt in $(seq 1 15); do
        if curl -fsS http://localhost/health >/dev/null; then
            echo "New deployment is healthy."
            docker rm -f devops-flask-previous 2>/dev/null || true
            exit 0
        fi
        sleep 2
    done
fi

echo "Deployment failed. Attempting rollback."

docker rm -f devops-flask-app 2>/dev/null || true

if docker container inspect devops-flask-previous >/dev/null 2>&1; then
    docker rename devops-flask-previous devops-flask-app
    docker start devops-flask-app
    echo "Previous version restored."
fi

exit 1
