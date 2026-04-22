pipeline {
    agent any

    tools {
        maven 'Maven-3'   // Must match the name configured in Jenkins Global Tool Configuration
        jdk 'JDK-17'      // Must match the name configured in Jenkins Global Tool Configuration
    }

    environment {
        // ── CHANGE THESE ──────────────────────────────────────────────
        DOCKER_REGISTRY_CREDENTIALS = 'docker-registry-creds'   // Jenkins credentials ID for Docker Hub
        KUBECONFIG_CREDENTIALS_ID   = 'kubeconfig-creds'         // Jenkins credentials ID for kubeconfig
        IMAGE_NAME                  = 'your-dockerhub-username/your-app'  // e.g. harshuser/my-app
        // ──────────────────────────────────────────────────────────────
    }

    options {
        timeout(time: 15, unit: 'MINUTES')   // Abort if the build hangs
        timestamps()                          // Prefix every log line with a timestamp
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.IMAGE_TAG = env.BUILD_NUMBER
                }
                echo " Checkout complete — will tag image as ${env.IMAGE_TAG}"
            }
        }

        stage('Build JAR') {
            steps {
                echo " Building JAR with Maven..."
                sh 'mvn clean package -DskipTests'
                echo " Build complete — target/app.jar is ready"
            }
        }

        stage('Docker Build') {
            steps {
                script {
                    echo " Building Docker image ${IMAGE_NAME}:${env.IMAGE_TAG}..."
                    docker.build("${IMAGE_NAME}:${env.IMAGE_TAG}")
                    echo " Docker image created"
                }
            }
        }

        stage('Docker Push') {
            steps {
                script {
                    echo " Pushing image to Docker Hub..."
                    docker.withRegistry('https://index.docker.io/v1/', "${DOCKER_REGISTRY_CREDENTIALS}") {
                        docker.image("${IMAGE_NAME}:${env.IMAGE_TAG}").push()
                        docker.image("${IMAGE_NAME}:${env.IMAGE_TAG}").push('latest')
                    }
                    echo " Image pushed — ${IMAGE_NAME}:${env.IMAGE_TAG} + latest"
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                // Re-checkout deployment YAML so sed works on a clean copy every time
                sh 'git checkout -- k8s/deployment.yaml'

                withKubeConfig([credentialsId: "${KUBECONFIG_CREDENTIALS_ID}"]) {
                    sh """
                        echo " Injecting image tag into deployment manifest..."
                        sed -i "s|IMAGE_PLACEHOLDER|${IMAGE_NAME}:${env.IMAGE_TAG}|g" k8s/deployment.yaml

                        echo " Applying Kubernetes manifests..."
                        kubectl apply -f k8s/deployment.yaml

                        echo " Waiting for rollout to finish..."
                        kubectl rollout status deployment/my-app-deployment --timeout=120s

                        echo " Deployment complete!"
                        kubectl get pods -l app=my-app
                        kubectl get svc my-app-service
                    """
                }
            }
        }
    }

    post {
        success {
            echo ' Pipeline finished successfully! App is live on Kubernetes.'
        }
        failure {
            echo ' Pipeline failed — check the console output above for details.'
        }
        always {
            cleanWs()
        }
    }
}
