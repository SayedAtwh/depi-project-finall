pipeline {

    agent {
        label 'jenkins-node'
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
    }

    environment {
        GIT_REPO_URL = 'https://github.com/SayedAtwh/depi-project-finall.git'
        GIT_BRANCH_NAME = 'main'

        DOCKERHUB_USER = 'sayedatwhdevops'
        IMAGE_VERSION = "v${BUILD_NUMBER}"

        AWS_DEFAULT_REGION = 'eu-west-1'
        ECR_FRONTEND_REPO = 'dental-store-frontend'
        ECR_BACKEND_REPO  = 'dental-store-backend'
        ECR_DATABASE_REPO = 'dental-store-db'

        SONARQUBE_SERVER = 'SonarQube'
        SONAR_SCANNER_TOOL = 'SonarScanner'
        SONAR_PROJECT_KEY = 'sayed1234'

        TRIVY_HOST = '10.20.11.183'
        TRIVY_DB_REPOSITORY = 'ghcr.io/aquasecurity/trivy-db:2'

        ARGOCD_SERVER = 'https://10.20.10.110:31959'
        ARGOCD_APP_FRONTEND = 'myapp-argocd-frontend-app-dental-store'
        ARGOCD_APP_BACKEND = 'myapp-argocd-backend-app-dental-store'
        ARGOCD_APP_DATABASE = 'myapp-argocd-database-app-dental-store'
    }

    stages {

        stage('1. Checkout') {
            steps {
                dir('Dental-Store') {
                    git branch: "${GIT_BRANCH_NAME}", url: "${GIT_REPO_URL}"
                }
            }
        }

        stage('Code Checkout') {
            steps {
                dir('Dental-Store/Dental-Store') {
                    sh '''
                        echo "========== REPOSITORY INFO =========="

                        echo "Repository: $(git remote get-url origin)"
                        echo "Branch: $(git branch --show-current)"
                        echo "Commit: $(git rev-parse --short HEAD)"

                        echo "========== PROJECT FILES =========="

                        ls -la

                        echo "========== VALIDATING FILES =========="

                        test -f package.json
                        test -f Dockerfile.front
                        test -f Dockerfile.backend
                        test -f Dockerfile.database
                        test -f Jenkinsfile

                        echo "All required files exist successfully!"
                    '''
                }
            }
        }

        stage('Install Dependencies') {
            steps {
                dir('Dental-Store/Dental-Store') {
                    sh '''
                        echo "Installing Dependencies..."
                        node --version
                        npm --version
                        npm install
                    '''
                }
            }
        }

        stage('Unit Tests') {
            steps {
                dir('Dental-Store/Dental-Store') {
                    sh 'npm test'
                }
            }
        }

        stage('5. SonarQube Analysis') {
            steps {
                dir('Dental-Store/Dental-Store') {
                    script {
                        def scannerHome = tool "${SONAR_SCANNER_TOOL}"
                        withSonarQubeEnv("${SONARQUBE_SERVER}") {
                            sh """
                                ${scannerHome}/bin/sonar-scanner \\
                                -Dsonar.projectKey=${SONAR_PROJECT_KEY} \\
                                -Dsonar.projectName=Dental-Store \\
                                -Dsonar.sources=. \\
                                -Dsonar.sourceEncoding=UTF-8 \\
                                -Dsonar.exclusions=**/node_modules/**,**/dist/**,**/coverage/**,**/vendor/**,**/package-lock.json
                            """
                        }
                    }
                }
            }
        }

        stage('6. Quality Gate') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    script {
                        def qualityGate = waitForQualityGate()
                        echo "Quality Gate: ${qualityGate.status}"
                        if (qualityGate.status != 'OK') {
                            error 'SonarQube Quality Gate failed!'
                        }
                    }
                }
            }
        }

        stage('7. Build Docker Images') {
            steps {
                dir('Dental-Store/Dental-Store') {
                    sh '''
                        docker build -f Dockerfile.front -t $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION .
                        docker build -f Dockerfile.backend -t $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION .
                        docker build -f Dockerfile.database -t $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION .
                    '''
                }
            }
        }

        stage('8. Trivy Image Scan') {
            agent {
                label 'jenkins-node'
            }

            steps {
                sh '''
                    #!/bin/bash
                    set -euo pipefail

                    echo "========== TRIVY AUTOMATIC IMAGE TRANSFER =========="

                    TRIVY_HOST="10.20.11.183"
                    TRIVY_USER="trivy-scanner"

                    FRONTEND="$DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION"
                    BACKEND="$DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION"
                    DATABASE="$DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION"

                    echo "========== SOURCE IMAGES =========="

                    docker images | grep dental-store

                    echo "========== TRANSFERRING IMAGES TO TRIVY NODE =========="

                    docker save "$FRONTEND" "$BACKEND" "$DATABASE" \
                        | gzip -1 \
                        | ssh -o BatchMode=yes \
                            "$TRIVY_USER@$TRIVY_HOST" \
                            'gzip -dc | docker load'

                    echo "========== VERIFYING REMOTE IMAGES =========="

                    ssh -o BatchMode=yes "$TRIVY_USER@$TRIVY_HOST" \
                        'docker images | grep dental-store'

                    echo "========== RUNNING TRIVY SECURITY SCAN =========="

                    ssh -o BatchMode=yes "$TRIVY_USER@$TRIVY_HOST" \
                        bash -s -- \
                        "$DOCKERHUB_USER" \
                        "$IMAGE_VERSION" \
                        "$TRIVY_DB_REPOSITORY" <<'REMOTE_SCRIPT'

                    set -uo pipefail

                    DOCKERHUB_USER="$1"
                    IMAGE_VERSION="$2"
                    TRIVY_DB_REPOSITORY="$3"

                    echo "========== TRIVY VERSION =========="
                    trivy --version

                    scan_image() {
                        IMAGE="$1"

                        echo ""
                        echo "=========================================="
                        echo "SCANNING IMAGE: $IMAGE"
                        echo "=========================================="

                        trivy image \
                            --image-src docker \
                            --no-progress \
                            --timeout 15m \
                            --db-repository "$TRIVY_DB_REPOSITORY" \
                            --severity HIGH,CRITICAL \
                            --exit-code 0 \
                            "$IMAGE"

                        SCAN_STATUS=$?

                        if [ "$SCAN_STATUS" -eq 0 ]; then
                            echo "TRIVY SCAN COMPLETED: $IMAGE"
                        else
                            echo "WARNING: TRIVY SCAN ERROR FOR: $IMAGE"
                            echo "EXIT CODE: $SCAN_STATUS"
                        fi
                    }

                    scan_image "$DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION"
                    scan_image "$DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION"
                    scan_image "$DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION"

                    echo ""
                    echo "========== ALL IMAGE SCANS COMPLETED =========="

                    REMOTE_SCRIPT

                    echo "========== TRIVY SCAN STAGE COMPLETED =========="
                '''
            }
        }

        stage('9. Docker Login') {
            steps {
                withCredentials([
                    string(
                        credentialsId: 'DOCKER_USERNAME',
                        variable: 'DOCKER_USERNAME'
                    ),
                    string(
                        credentialsId: 'DOCKER_PASSWORD',
                        variable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    sh '''
                        #!/bin/bash
                        set -e

                        echo "========== DOCKER HUB LOGIN =========="

                        echo "$DOCKER_PASSWORD" | docker login \
                            --username "$DOCKER_USERNAME" \
                            --password-stdin

                        echo "========== DOCKER LOGIN SUCCESSFUL =========="
                    '''
                }
            }
        }

        stage('10. Push to Docker Hub') {
            steps {
                sh '''
                    docker push $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION
                    docker push $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION
                    docker push $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION
                '''
            }
        }

        stage('11. AWS Authentication') {
            steps {
                withCredentials([
                    string(credentialsId: 'AWS_ACCESS_KEY_ID', variable: 'AWS_ACCESS_KEY_ID'),
                    string(credentialsId: 'AWS_SECRET_ACCESS_KEY', variable: 'AWS_SECRET_ACCESS_KEY')
                ]) {
                    sh '''
                        set -e

                        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

                        echo "AWS Account: $ACCOUNT_ID"

                        aws ecr get-login-password --region "$AWS_DEFAULT_REGION" | \
                            docker login --username AWS --password-stdin \
                            "$ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com"

                        echo "AWS ECR Authentication Successful"
                    '''
                }
            }
        }

        stage('12. Push to Amazon ECR') {
            steps {
                withCredentials([
                    string(credentialsId: 'AWS_ACCESS_KEY_ID', variable: 'AWS_ACCESS_KEY_ID'),
                    string(credentialsId: 'AWS_SECRET_ACCESS_KEY', variable: 'AWS_SECRET_ACCESS_KEY')
                ]) {
                    sh '''
                        set -e

                        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
                        ECR_REGISTRY="$ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com"

                        echo "========== TAGGING FRONTEND =========="
                        docker tag $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION \
                            $ECR_REGISTRY/$ECR_FRONTEND_REPO:$IMAGE_VERSION

                        echo "========== TAGGING BACKEND =========="
                        docker tag $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION \
                            $ECR_REGISTRY/$ECR_BACKEND_REPO:$IMAGE_VERSION

                        echo "========== TAGGING DATABASE =========="
                        docker tag $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION \
                            $ECR_REGISTRY/$ECR_DATABASE_REPO:$IMAGE_VERSION

                        echo "========== PUSHING TO ECR =========="

                        docker push $ECR_REGISTRY/$ECR_FRONTEND_REPO:$IMAGE_VERSION
                        docker push $ECR_REGISTRY/$ECR_BACKEND_REPO:$IMAGE_VERSION
                        docker push $ECR_REGISTRY/$ECR_DATABASE_REPO:$IMAGE_VERSION

                        echo "========== ALL IMAGES PUSHED SUCCESSFULLY =========="
                    '''
                }
            }
        }
        
        stage('13. Update Kubernetes Manifest') {
            steps {
                dir('Dental-Store/Dental-Store') {
                    withCredentials([
                        string(credentialsId: 'AWS_ACCESS_KEY_ID', variable: 'AWS_ACCESS_KEY_ID'),
                        string(credentialsId: 'AWS_SECRET_ACCESS_KEY', variable: 'AWS_SECRET_ACCESS_KEY')
                    ]) {
                        sh '''
                            set -e

                            ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
                            ECR_REGISTRY="$ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com"

                            echo "========== UPDATING KUBERNETES IMAGES =========="
                            sed -i "s|image: .*dental-store-frontend:.*|image: $ECR_REGISTRY/$ECR_FRONTEND_REPO:$IMAGE_VERSION|" K8S/k8s-frontend/deployment.yaml

                            sed -i "s|image: .*dental-store-backend:.*|image: $ECR_REGISTRY/$ECR_BACKEND_REPO:$IMAGE_VERSION|" K8S/k8s-backend/deployment.yaml

                            sed -i "s|image: .*dental-store-db:.*|image: $ECR_REGISTRY/$ECR_DATABASE_REPO:$IMAGE_VERSION|" K8S/k8s-database/statefulset.yaml
                            echo "========== UPDATED IMAGE REFERENCES =========="

                            grep -n 'image:' K8S/k8s-frontend/deployment.yaml
                            grep -n 'image:' K8S/k8s-backend/deployment.yaml
                            grep -n 'image:' K8S/k8s-database/statefulset.yaml
                        '''

                        withCredentials([
                            gitUsernamePassword(
                                credentialsId: 'github-token',
                                gitToolName: 'Default'
                            )
                        ]) {
                            sh '''
                                git config user.name "Jenkins"
                                git config user.email "jenkins@sayedatwh"

                                git add K8S/k8s-frontend/deployment.yaml \
                                        K8S/k8s-backend/deployment.yaml \
                                        K8S/k8s-database/statefulset.yaml

                                git commit -m "Update Dental Store ECR images to $IMAGE_VERSION" || true

                                git push origin HEAD:$GIT_BRANCH_NAME
                            '''
                        }
                    }
                }
            }
        }

        stage('14. ArgoCD Sync') {
            steps {
                withCredentials([
                    string(credentialsId: 'argocd-token', variable: 'ARGOCD_AUTH_TOKEN')
                ]) {
                    sh '''
                        set -e

                        for APP in $ARGOCD_APP_DATABASE $ARGOCD_APP_BACKEND $ARGOCD_APP_FRONTEND; do
                            echo "========================================"
                            echo "Syncing ArgoCD Application: $APP"
                            echo "========================================"

                            curl -k --fail --silent --show-error -X POST \\
                                -H "Authorization: Bearer $ARGOCD_AUTH_TOKEN" \\
                                -H "Content-Type: application/json" \\
                                -H "Accept: application/json" \\
                                -d '{}' \\
                                "$ARGOCD_SERVER/api/v1/applications/$APP/sync"

                            echo ""
                            echo "Successfully requested sync for $APP"
                        done
                    '''
                }
            }
        }
    }
    post {
        success {
            echo "Dental Store Pipeline completed successfully: $IMAGE_VERSION"
        }

        failure {
            echo 'Dental Store Pipeline Failed! Check the Console Output.'
        }

        always {
            sh 'docker logout || true'
            echo 'Pipeline execution finished.'
        }
    }
}
