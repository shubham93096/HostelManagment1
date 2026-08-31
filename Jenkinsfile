pipeline {
    agent any

    parameters {
        string(name: 'DOCKER_HUB_USER', defaultValue: 'rutwik02', description: 'Your Docker Hub username')
        string(name: 'IMAGE_NAME', defaultValue: 'hostel-management', description: 'Name of the repository/image')
        string(name: 'DOCKER_HUB_CREDS_ID', defaultValue: 'DOCKER_HUB_CREDS', description: 'Jenkins Credentials ID for Docker Hub')
        booleanParam(name: 'PUSH_TO_DOCKER_HUB', defaultValue: true, description: 'Push built image to Docker Hub')
    }

    environment {
        DOCKER_HUB_CREDS = "${params.DOCKER_HUB_CREDS_ID ?: 'DOCKER_HUB_CREDS'}"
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
                            
                            // Ensure image is tagged with the authenticated user
                            def TARGET_IMAGE = "${DOCKER_USER}/${params.IMAGE_NAME}"
                            if (TARGET_IMAGE != FULL_IMAGE_NAME) {
                                sh "docker tag ${FULL_IMAGE_NAME}:${BUILD_NUMBER} ${TARGET_IMAGE}:${BUILD_NUMBER}"
                                sh "docker tag ${FULL_IMAGE_NAME}:${BUILD_NUMBER} ${TARGET_IMAGE}:latest"
                            }
                            
                            echo "Pushing images to Docker Hub (${TARGET_IMAGE})..."
                            sh "docker push ${TARGET_IMAGE}:${BUILD_NUMBER}"
                            sh "docker push ${TARGET_IMAGE}:latest"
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
                    echo "Deploying application and database..."
                    sh """
                        # Remove existing containers if running
                        docker rm -f hostel-mysql || true
                        docker rm -f hostel-web || true

                        # Check available tool: docker compose (v2) vs docker-compose (v1) vs docker run
                        if docker compose version >/dev/null 2>&1; then
                            echo "Deploying using 'docker compose'..."
                            docker compose down || true
                            docker compose up -d --build
                        elif command -v docker-compose >/dev/null 2>&1; then
                            echo "Deploying using 'docker-compose'..."
                            docker-compose down || true
                            docker-compose up -d --build
                        else
                            echo "docker-compose not found. Deploying containers directly with Docker..."
                            docker network create hostel-network || true
                            
                            # Start MySQL Container (bound to port 3307 to avoid conflict on host)
                            docker run -d --name hostel-mysql \
                                --network hostel-network \
                                --network-alias db \
                                --restart always \
                                -p 3307:3306 \
                                -e MYSQL_DATABASE=hostelmanagement \
                                -e MYSQL_ROOT_PASSWORD=pass \
                                -v mysql_data:/var/lib/mysql \
                                mysql:8.0
                            
                            # Start Web App Container
                            docker run -d --name hostel-web \
                                --network hostel-network \
                                --restart always \
                                -p 8090:8080 \
                                -e DB_URL='jdbc:mysql://db:3306/hostelmanagement?useSSL=false&allowPublicKeyRetrieval=true' \
                                -e DB_USER='root' \
                                -e DB_PASSWORD='pass' \
                                ${FULL_IMAGE_NAME}:${BUILD_NUMBER}
                        fi

                        # Wait for MySQL to accept authentication and become ready
                        echo "Waiting for MySQL database to initialize and accept connections..."
                        for i in \$(seq 1 30); do
                            if docker exec hostel-mysql mysql -uroot -ppass -e "SELECT 1;" >/dev/null 2>&1; then
                                echo "Database authenticated successfully!"
                                break
                            fi
                            echo "MySQL is still initializing... waiting 2s (\$i/30)"
                            sleep 2
                        done

                        # Initialize schema (idempotent, safe fallback)
                        echo "Applying database schema..."
                        docker exec -i hostel-mysql mysql -uroot -ppass < schema.sql || echo "Schema already initialized."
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
