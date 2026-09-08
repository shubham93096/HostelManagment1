pipeline {
    agent any

    environment {
        IMAGE_NAME = 'hostel-management'
        DOCKER_HUB_CREDS = 'docker-hub-credentials'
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
                    echo "Building Docker image: ${IMAGE_NAME}:${BUILD_NUMBER}"
                    sh "docker build -t ${IMAGE_NAME}:${BUILD_NUMBER} ."
                    sh "docker tag ${IMAGE_NAME}:${BUILD_NUMBER} ${IMAGE_NAME}:latest"
                }
            }
        }

        stage('Push to Docker Hub') {
            steps {
                script {
                    try {
                        echo "Logging into Docker Hub with default credentials ID: ${env.DOCKER_HUB_CREDS}..."
                        withCredentials([usernamePassword(credentialsId: env.DOCKER_HUB_CREDS, usernameVariable: 'DOCKER_USER', passwordVariable: 'DOCKER_PASS')]) {
                            sh "echo \$DOCKER_PASS | docker login -u \$DOCKER_USER --password-stdin"
                            
                            def targetImage = "${DOCKER_USER}/${env.IMAGE_NAME}"
                            echo "Pushing images to Docker Hub (${targetImage})..."
                            sh "docker tag ${IMAGE_NAME}:${BUILD_NUMBER} ${targetImage}:${BUILD_NUMBER}"
                            sh "docker tag ${IMAGE_NAME}:${BUILD_NUMBER} ${targetImage}:latest"
                            sh "docker push ${targetImage}:${BUILD_NUMBER}"
                            sh "docker push ${targetImage}:latest"
                        }
                    } catch (Exception e) {
                        echo "WARNING: Docker Hub push skipped or failed: ${e.getMessage()}"
                        echo "If you want to push images, configure default credential '${env.DOCKER_HUB_CREDS}' in Jenkins (Manage Jenkins -> Credentials)."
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

                        # Stop any stray container binding to port 3307 or 8090 if found
                        OLD_DB=\$(docker ps -q --filter "publish=3307")
                        if [ -n "\$OLD_DB" ]; then
                            echo "Cleaning up container holding port 3307: \$OLD_DB"
                            docker rm -f \$OLD_DB || true
                        fi
                        OLD_WEB=\$(docker ps -q --filter "publish=8090")
                        if [ -n "\$OLD_WEB" ]; then
                            echo "Cleaning up container holding port 8090: \$OLD_WEB"
                            docker rm -f \$OLD_WEB || true
                        fi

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
                            
                            # Start MySQL Container (web connects internally via hostel-network, no host port mapping needed)
                            docker run -d --name hostel-mysql \
                                --network hostel-network \
                                --network-alias db \
                                --restart always \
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
                                ${IMAGE_NAME}:${BUILD_NUMBER}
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
