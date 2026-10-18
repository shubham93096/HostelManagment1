# Hostel Management System

A web-based **Hostel Management System** developed in Java (JSP/Servlets) using Apache Tomcat 9 and MySQL. The project is fully containerized using Docker, integrated with a Jenkins CI/CD pipeline, and configured for easy deployment.

---

## 📋 Features
- **Student Dashboard:** Room application, room allocation status, fee view & payment simulation, and complaint logging.
- **Warden Dashboard:** Student directory, room allocation management, fee tracking, and complaint resolution.
- **Admin Portal:** Centralized administrative controls and overall system monitoring.

---

## 🛠️ Tech Stack & Architecture
- **Frontend/UI:** JSPs, HTML, CSS, JavaScript
- **Backend:** Java 8 Servlets, JDBC (`DBConnection`)
- **Web Server:** Apache Tomcat 9.0 (packaged as `ROOT.war` at context root `/`)
- **Database:** MySQL 8.0
- **Build System:** Maven (`pom.xml`)
- **Containerization:** Docker (`Dockerfile`, `docker-compose.yml`)
- **CI/CD:** Jenkins (`Jenkinsfile`)

---

## 🚀 Local Quickstart (Docker Compose)

The easiest way to run the application locally is using **Docker Compose**, which starts the Tomcat web server and the MySQL database in a bridged network.

### Prerequisites
- Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) (includes Docker Compose).

### Launching the Application
1. Open a terminal in the project directory (`HostelManagment1`).
2. Build and start the containers in the background:
   ```bash
   docker compose up -d --build
   ```
3. Access the web application in your browser:
   - **URL:** [http://localhost:8090](http://localhost:8090)
4. Access the MySQL Database (if needed):
   - **Host:** `localhost`
   - **Port:** `3306`
   - **Database Name:** `hostelmanagement`
   - **Username:** `root`
   - **Password:** `pass`

### Stop the Application
To stop the containers and keep the data volume:
```bash
docker compose down
```
To stop the containers and delete the database volumes (resets database):
```bash
docker compose down -v
```

---

## 🔗 Jenkins CI/CD Pipeline

The project includes a multi-stage [Jenkinsfile](file:///c:/Users/Vaibh/Desktop/hostel/HostelManagment1/Jenkinsfile) to automate building, testing, and pushing Docker images to Docker Hub.

### Pipeline Stages
1. **Checkout:** Pulls the latest code from the Git repository.
2. **Test:** Runs Maven unit tests inside a temporary Maven Docker container.
3. **Build Docker Image:** Compiles the application, builds the Tomcat image via the `Dockerfile`, and tags it with the Jenkins build number and `latest`.
4. **Push to Docker Hub:** Logs into Docker Hub and pushes the tags.
5. **Deploy:** Stops existing containers and brings up the updated version using local Docker Compose.

### Jenkins Prerequisites
To run this pipeline successfully, you must configure a credential in Jenkins:
- **Credential ID:** `docker-hub-credentials`
- **Type:** Username with Password
- **Values:** Your Docker Hub username and password/access token.

---

## ☁️ AWS Deployment Guide

This guide details how to deploy the Hostel Management System to Amazon Web Services (AWS). It covers EC2-based deployment using Docker Compose, integrating the Jenkins CI/CD pipeline, and recommendations for a production-ready cloud architecture.

### Option 1: Quick Deployment on AWS EC2 (Docker Compose)
This option is ideal for development, staging, or demo environments. It runs the entire stack on a single Virtual Machine (EC2 instance).

#### Step 1: Launch an AWS EC2 Instance
1. Go to the **AWS Console** > **EC2 Dashboard** > **Launch Instance**.
2. **Name:** `hostel-management-server`
3. **OS Image (AMI):** Select **Ubuntu 22.04 LTS** or **Amazon Linux 2023**.
4. **Instance Type:** `t3.micro` or `t2.micro` (eligible for AWS Free Tier).
5. **Key Pair:** Create/select an SSH key pair (`.pem`) and download it.
6. **Network Settings (Security Group):**
   - Allow **SSH** traffic from your IP address (Port `22`).
   - Allow **Custom TCP** traffic on Port **`8090`** (the port mapped to Tomcat) from anywhere (`0.0.0.0/0`).
   - *Optional:* Allow HTTP (Port `80`) and HTTPS (Port `443`) if planning to set up a reverse proxy (Nginx).

#### Step 2: Install Docker and Docker Compose on EC2
SSH into your EC2 instance:
```bash
ssh -i /path/to/your-key.pem ubuntu@your-ec2-public-ip
```

Update packages and install Docker:

**For Ubuntu:**
```bash
sudo apt-get update -y
sudo apt-get install -y docker.io docker-compose-v2
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ubuntu
```
*Log out and log back in to apply Docker group permissions:*
```bash
exit
ssh -i /path/to/your-key.pem ubuntu@your-ec2-public-ip
```

#### Step 3: Run the Application
1. Create a directory for the deployment:
   ```bash
   mkdir -p ~/hostel-app && cd ~/hostel-app
   ```
2. Copy the `docker-compose.yml` file from this repository to your EC2 instance (you can copy-paste it or transfer it using SCP/SFTP):
   ```bash
   nano docker-compose.yml
   ```
3. Edit the `web` service in the `docker-compose.yml` on EC2 to pull the image from Docker Hub instead of building it locally:
   ```yaml
   web:
     image: your_dockerhub_username/hostel-management:latest
     container_name: hostel-web
     restart: always
     ports:
       - "8090:8080"
     environment:
       - DB_URL=jdbc:mysql://db:3306/hostelmanagement?useSSL=false&allowPublicKeyRetrieval=true
       - DB_USER=root
       - DB_PASSWORD=pass
     depends_on:
       - db
     networks:
       - hostel-network
   ```
4. Start the application:
   ```bash
   docker compose up -d
   ```
5. Open your browser and visit: `http://your-ec2-public-ip:8090/`

---

### Option 2: Automating CD to AWS via Jenkins
You can configure your Jenkins server to automatically update the application on EC2 whenever a code change is pushed.

1. **Add EC2 SSH Credentials to Jenkins:**
   - In Jenkins Dashboard, go to **Manage Jenkins** > **Credentials**.
   - Create a credential of type **SSH Username with private key**.
   - Set **ID** as `ec2-ssh-credentials`.
   - Set **Username** as `ubuntu` (or `ec2-user`).
   - Paste the contents of your EC2 private key (`.pem` file) directly.

2. **Update the `Deploy` Stage in your `Jenkinsfile`:**
   Modify the deploy stage to connect to the remote EC2 instance via SSH, pull the latest image, and restart the containers:

   ```groovy
   stage('Deploy to AWS EC2') {
       steps {
           script {
               sshagent(credentials: ['ec2-ssh-credentials']) {
                   def remoteHost = "your-ec2-public-ip"
                   sh """
                       ssh -o StrictHostKeyChecking=no ubuntu@${remoteHost} '
                           cd ~/hostel-app
                           docker compose pull web
                           docker compose down
                           docker compose up -d
                       '
                   """
               }
           }
       }
   }
   ```
   > [!NOTE]
   > Make sure the Jenkins server has the **SSH Agent Plugin** installed to use the `sshagent` block.

---

### Option 3: Production-Ready AWS Architecture (RDS + ECS Fargate)
Running MySQL and Apache Tomcat inside a single virtual machine (EC2) is not recommended for production. For high availability, scaling, and data durability, implement the following AWS architecture:

```mermaid
graph TD
    User([User Client]) -->|Port 80/443| ALB[AWS Application Load Balancer]
    ALB -->|Forward Target Group Port 8080| ECS[AWS ECS Fargate Container]
    subgraph VPC [AWS VPC]
        subgraph PublicSubnet [Public Subnets]
            ALB
        end
        subgraph PrivateSubnets [Private Subnets]
            ECS
            RDS[(AWS RDS MySQL)]
        end
    end
    ECS -->|JDBC Connection| RDS
```

#### 1. Database Layer: AWS RDS (MySQL)
Instead of running a MySQL container on EC2, launch an **AWS RDS MySQL Instance**:
- **Why?** Automates backups, patches, multi-availability-zone failover, and scales storage transparently.
- **Configuration:**
  - Launch RDS MySQL in a Private Subnet.
  - Configure the RDS Security Group to allow inbound traffic on Port `3306` *only* from your ECS task security group.
- **Connection Integration:**
  Pass the RDS endpoint to Tomcat using the `DB_URL` environment variable:
  - `DB_URL=jdbc:mysql://your-rds-endpoint.amazonaws.com:3306/hostelmanagement`
  - `DB_USER=rds_master_username`
  - `DB_PASSWORD=rds_master_password`

#### 2. Compute Layer: AWS ECS (Elastic Container Service) with Fargate
Deploy the Tomcat container serverlessly:
- **AWS ECR (Elastic Container Registry):** Set up a private registry to store your build artifact Docker images.
- **Task Definition:** Create a task definition specifying your container image URL from ECR.
  - Set CPU/Memory requirements (e.g., `0.5 vCPU` and `1 GB RAM`).
  - Configure the Port mapping (Container Port `8080` to Host Port `8080`).
  - Pass database connections (`DB_URL`, `DB_USER`, `DB_PASSWORD`) via environment variables (integrated with **AWS Systems Manager Parameter Store** or **Secrets Manager** for production security).
- **Service & Load Balancer:**
  - Place an **Application Load Balancer (ALB)** in front of the ECS service to handle incoming internet traffic (Port `80`/`443`) and forward it to Fargate containers (Port `8080`).
  - Run ECS tasks across multiple Private Subnets for high availability.

---

## 🛠️ Troubleshooting AWS Deployment

### 1. Database Connection Errors
If the Tomcat application fails to start or shows connection timeouts:
- Ensure the containers are running: `docker compose ps`
- Check logs: `docker compose logs web`
- Ensure that the `DB_URL` container hostname matches the service name of the database container in your docker compose configuration (`db` by default).

### 2. AWS Security Group Blocks
If you cannot load the page `http://your-ec2-public-ip:8090/`:
- Verify that your EC2 Security Group contains an **Inbound Rule** allowing traffic on Port `8090` from either your IP address or `0.0.0.0/0` (anywhere).
- Check if your local corporate network or host firewall (iptables/ufw) is blocking Port `8090`.

### 3. Container Logs
To inspect real-time logs from the application and database containers:
```bash
docker compose logs -f
```
To check Tomcat logs specifically:
```bash
docker compose logs web -f
```
