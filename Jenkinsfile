pipeline {
    agent any

    parameters {
        string(name: 'DOCKER_HUB_USER', defaultValue: 'vaibhavvv85', description: 'Your Docker Hub username')
        string(name: 'IMAGE_NAME', defaultValue: 'hostel-management', description: 'Name of the repository/image')
        string(name: 'DOCKER_HUB_CREDS_ID', defaultValue: 'docker-hub-credentials', description: 'Jenkins Credentials ID for Docker Hub')
        booleanParam(name: 'PUSH_TO_DOCKER_HUB', defaultValue: true, description: 'Push built image to Docker Hub')
    }

    environment {
        DOCKER_HUB_CREDS = "${params.DOCKER_HUB_CREDS_ID ?: 'docker-hub-credentials'}"
        FULL_IMAGE_NAME = "${params.DOCKER_HUB_USER}/${params.IMAGE_NAME}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Test') {
            steps {
                script {
                    echo "Running Maven tests..."
                    // Runs tests inside a maven docker container so no local maven is needed on Jenkins host
                    sh "docker run --rm -v ${WORKSPACE}:/app -w /app maven:3-eclipse-temurin-8 mvn test"
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    echo "Building Docker image: ${FULL_IMAGE_NAME}:${BUILD_NUMBER}"
                    sh "docker build -t ${FULL_IMAGE_NAME}:${BUILD_NUMBER} ."
                    sh "docker tag ${FULL_IMAGE_NAME}:${BUILD_NUMBER} ${FULL_IMAGE_NAME}:latest"
                }
            }
        }

        stage('Push to Docker Hub') {
            when {
                expression { return params.PUSH_TO_DOCKER_HUB == true }
            }
            steps {
                script {
                    try {
                        echo "Logging into Docker Hub with credentials ID: ${env.DOCKER_HUB_CREDS}..."
                        withCredentials([usernamePassword(credentialsId: env.DOCKER_HUB_CREDS, usernameVariable: 'DOCKER_USER', passwordVariable: 'DOCKER_PASS')]) {
                            sh "echo \$DOCKER_PASS | docker login -u \$DOCKER_USER --password-stdin"
                            echo "Pushing images to Docker Hub..."
                            sh "docker push ${FULL_IMAGE_NAME}:${BUILD_NUMBER}"
                            sh "docker push ${FULL_IMAGE_NAME}:latest"
                        }
                    } catch (Exception e) {
                        echo "WARNING: Docker Hub push skipped or failed: ${e.getMessage()}"
                        echo "If you want to push images, configure '${env.DOCKER_HUB_CREDS}' in Jenkins (Manage Jenkins -> Credentials)."
                    }
                }
            }
        }

        stage('Deploy') {
            steps {
                script {
                    echo "Deploying application and database using Docker Compose..."
                    // Force clean up of any conflicting containers with the same names
                    sh "docker rm -f hostel-mysql || true"
                    sh "docker rm -f hostel-web || true"
                    
                    // Stop and remove existing containers defined in compose file
                    sh "docker compose down || true"
                    
                    // Build the web app image locally and start both services in the background
                    sh "docker compose up -d --build"
                    
                    // Wait for MySQL to start and initialize the schema
                    sh """
                        echo "Waiting for database to be ready..."
                        until docker exec hostel-mysql mysqladmin ping -h localhost -uroot -ppass --silent; do
                            sleep 2
                        done
                        echo "Database is ready! Initializing schema..."
                        docker exec -i hostel-mysql mysql -uroot -ppass < schema.sql
                    """
                }
            }
        }
    }

    post {
        always {
            // Log out from Docker registry for security
            sh 'docker logout || true'
            // Clean up workspace files to free up space
            cleanWs()
        }
        success {
            echo "Pipeline finished successfully! Application deployed at http://localhost:8090"
        }
        failure {
            echo "Pipeline failed. Check build logs for details."
        }
    }
}
