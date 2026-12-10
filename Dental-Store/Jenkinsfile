pipeline {

    agent {
        label 'sonarqube-trivy-node'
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
        ECR_BACKEND_REPO = 'dental-store-backend'
        ECR_DATABASE_REPO = 'dental-store-mysql'

        SONARQUBE_SERVER = 'SonarQube'
        SONAR_SCANNER_TOOL = 'SonarScanner'
        SONAR_PROJECT_KEY = 'sayed1234'

        TRIVY_HOST = '10.20.11.183'
        TRIVY_DB_REPOSITORY = 'ghcr.io/aquasecurity/trivy-db:2'

        ARGOCD_SERVER = 'https://CHANGE-ME-ARGOCD-SERVER'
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

        stage('2. Code Checkout') {
            steps {
                dir('Dental-Store') {
                    sh '''
                        echo "Repository: $(git remote get-url origin)"
                        echo "Branch: $(git branch --show-current)"
                        echo "Commit: $(git rev-parse --short HEAD)"
                        test -f package.json
                        test -f Dockerfile.front
                        test -f Dockerfile.backend
                        test -f Dockerfile.database
                    '''
                }
            }
        }

        stage('3. Install Dependencies') {
            steps {
                dir('Dental-Store') {
                    sh '''
                        node --version
                        npm --version
                        npm ci
                    '''
                }
            }
        }

        stage('4. Unit Tests') {
            steps {
                dir('Dental-Store') {
                    sh '''
                        if npm run | grep -qE '^[[:space:]]+test([[:space:]]|$)'; then
                            npm test -- --run
                        else
                            echo "No test script found. Running ESLint instead."
                            npm run lint
                        fi
                    '''
                }
            }
        }

        stage('5. SonarQube Analysis') {
            steps {
                dir('Dental-Store') {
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
                dir('Dental-Store') {
                    sh '''
                        docker build -f Dockerfile.front -t $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION .
                        docker build -f Dockerfile.backend -t $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION .
                        docker build -f Dockerfile.database -t $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION .
                    '''
                }
            }
        }

        stage('8. Trivy Image Scan') {
            steps {
                withCredentials([
                    sshUserPrivateKey(
                        credentialsId: 'trivy-ssh-key',
                        keyFileVariable: 'TRIVY_SSH_KEY',
                        usernameVariable: 'TRIVY_SSH_USER'
                    )
                ]) {
                    sh '''
                        SSH_OPTIONS="-i $TRIVY_SSH_KEY -o BatchMode=yes -o StrictHostKeyChecking=yes"

                        scan_image() {
                            IMAGE="$1"
                            IMAGE_FILE="/tmp/$(echo "$IMAGE" | tr '/:' '__').tar"

                            docker save "$IMAGE" | ssh $SSH_OPTIONS $TRIVY_SSH_USER@$TRIVY_HOST "cat > $IMAGE_FILE"

                            ssh $SSH_OPTIONS $TRIVY_SSH_USER@$TRIVY_HOST \
                                "trivy image --input $IMAGE_FILE --no-progress --timeout 15m \
                                --db-repository $TRIVY_DB_REPOSITORY \
                                --severity HIGH,CRITICAL --exit-code 1; \
                                RESULT=\\$?; rm -f $IMAGE_FILE; exit \\$RESULT"
                        }

                        scan_image $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION
                        scan_image $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION
                        scan_image $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION
                    '''
                }
            }
        }

        stage('9. Docker Login') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    sh '''
                        echo "$DOCKER_PASSWORD" | docker login \\
                            -u "$DOCKER_USERNAME" --password-stdin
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
                    usernamePassword(
                        credentialsId: 'aws-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_DEFAULT_REGION
                        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

                        aws ecr get-login-password --region $AWS_DEFAULT_REGION | \\
                            docker login --username AWS --password-stdin \\
                            $ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com
                    '''
                }
            }
        }

        stage('12. Push to Amazon ECR') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_DEFAULT_REGION
                        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
                        ECR_REGISTRY=$ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com

                        docker tag $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION $ECR_REGISTRY/$ECR_FRONTEND_REPO:$IMAGE_VERSION
                        docker tag $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION $ECR_REGISTRY/$ECR_BACKEND_REPO:$IMAGE_VERSION
                        docker tag $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION $ECR_REGISTRY/$ECR_DATABASE_REPO:$IMAGE_VERSION

                        docker push $ECR_REGISTRY/$ECR_FRONTEND_REPO:$IMAGE_VERSION
                        docker push $ECR_REGISTRY/$ECR_BACKEND_REPO:$IMAGE_VERSION
                        docker push $ECR_REGISTRY/$ECR_DATABASE_REPO:$IMAGE_VERSION
                    '''
                }
            }
        }

        stage('13. Update Kubernetes Manifest') {
            steps {
                dir('Dental-Store') {
                    sh '''
                        sed -i "s|image: .*dental-store-frontend:.*|image: $DOCKERHUB_USER/dental-store-frontend:$IMAGE_VERSION|" K8S/k8s-frontend/deployment.yaml
                        sed -i "s|image: .*dental-store-backend:.*|image: $DOCKERHUB_USER/dental-store-backend:$IMAGE_VERSION|" K8S/k8s-backend/deployment.yaml
                        sed -i "s|image: .*dental-store-mysql:.*|image: $DOCKERHUB_USER/dental-store-mysql:$IMAGE_VERSION|" K8S/k8s-database/statefulset.yaml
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

                            git add K8S/k8s-frontend/deployment.yaml \\
                                    K8S/k8s-backend/deployment.yaml \\
                                    K8S/k8s-database/statefulset.yaml

                            git commit -m "Update Dental Store images to $IMAGE_VERSION" || true
                            git push origin HEAD:$GIT_BRANCH_NAME
                        '''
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
                        for APP in $ARGOCD_APP_DATABASE $ARGOCD_APP_BACKEND $ARGOCD_APP_FRONTEND; do
                            echo "Syncing $APP"
                            curl --fail --silent --show-error -X POST \\
                                -H "Authorization: Bearer $ARGOCD_AUTH_TOKEN" \\
                                $ARGOCD_SERVER/api/v1/applications/$APP/sync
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
