pipeline {
  agent { label 'rootless-docker' }

  environment {
    COMPOSE_PROJECT_NAME = 'ucm'
    // Secrets stored in Jenkins (Manage Jenkins -> Credentials), not in Git
    MYSQL_ROOT_PASSWORD = credentials('ucm-mysql-root-password')
    JWT_SECRET          = credentials('ucm-jwt-secret')
    BACKEND_URL  = 'http://localhost:5001/health'
    FRONTEND_URL = 'http://localhost:3000'
    DOCKERHUB_REPO = 'dulsaranimhan'
    // Azure VM created by the ucm-infra job (terraform output public_ip)
    AZURE_VM_IP  = '20.214.139.51'
    DEPLOY_DIR   = 'ucm-deploy'   // folder in the VM user's home
  }

  triggers {
    // Check GitHub for new commits every ~5 minutes
    pollSCM('H/5 * * * *')
  }

  options {
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '10'))
  }

  stages {
    stage('Checkout') {
      steps {
        // Runs on the rootless agent (as user), which can reach GitHub.
        // DisableRemotePoll = "Force polling using workspace": the 5-minute
        // check also runs on the agent, not on the main Jenkins server.
        checkout([$class: 'GitSCM',
          branches: [[name: '*/frontend']],
          userRemoteConfigs: [[url: 'https://github.com/dulsaranimhan/ucm_devops.git']],
          extensions: [[$class: 'DisableRemotePoll']]
        ])
      }
    }

    stage('Verify environment') {
      steps {
        sh '''
          whoami
          docker context show
          docker info | grep -i rootless
          docker compose version
          docker compose config --services
        '''
      }
    }

    stage('Build images') {
      steps {
        sh 'docker compose build'
      }
    }

    stage('Deploy') {
      steps {
        sh '''
          docker compose down --remove-orphans || true
          docker compose up -d
          docker compose ps
        '''
      }
    }

    stage('Smoke test') {
      steps {
        sh '''
          echo "Waiting for backend (MySQL can take a minute on first start)..."
          for i in $(seq 1 40); do
            if curl -fsS "$BACKEND_URL"; then echo; echo "Backend OK"; break; fi
            [ "$i" -eq 40 ] && { echo "Backend did not respond"; exit 1; }
            sleep 3
          done

          echo "Waiting for frontend..."
          for i in $(seq 1 20); do
            if curl -fsSI "$FRONTEND_URL" | head -n 1; then echo "Frontend OK"; break; fi
            [ "$i" -eq 20 ] && { echo "Frontend did not respond"; exit 1; }
            sleep 3
          done
        '''
      }
    }

    // Runs after the smoke test, so only images that started and responded are pushed
    stage('Push to Docker Hub') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'dockerhub-creds',
                                          usernameVariable: 'DH_USER',
                                          passwordVariable: 'DH_PASS')]) {
          sh '''
            echo "$DH_PASS" | docker login -u "$DH_USER" --password-stdin
            trap 'docker logout' EXIT

            # docker compose names the built images <project>-<service>, e.g. ucm-backend
            for service in database backend frontend; do
              local_image="${COMPOSE_PROJECT_NAME}-${service}"
              remote_image="${DOCKERHUB_REPO}/${COMPOSE_PROJECT_NAME}-${service}"

              docker image inspect "$local_image" > /dev/null

              docker tag "$local_image" "$remote_image:latest"
              docker tag "$local_image" "$remote_image:${BUILD_NUMBER}"
              docker push "$remote_image:latest"
              docker push "$remote_image:${BUILD_NUMBER}"
            done
          '''
        }
      }
    }

    // Continuous deployment: the VM pulls the images pushed above and restarts the app
    stage('Deploy to Azure') {
      steps {
        withCredentials([sshUserPrivateKey(credentialsId: 'azure-vm-ssh',
                                           keyFileVariable: 'SSH_KEY',
                                           usernameVariable: 'SSH_USER')]) {
          sh '''
            SSH_OPTS="-i $SSH_KEY -o StrictHostKeyChecking=accept-new -o ConnectTimeout=20"
            TARGET="$SSH_USER@$AZURE_VM_IP"

            ssh $SSH_OPTS "$TARGET" "mkdir -p $DEPLOY_DIR && docker --version && docker compose version"
            scp $SSH_OPTS deploy/compose.deploy.yaml "$TARGET:$DEPLOY_DIR/compose.yaml"

            # Secrets are sent over SSH stdin (never on a command line) into a private .env file
            set +x
            printf "MYSQL_ROOT_PASSWORD='%s'\\nJWT_SECRET='%s'\\nDOCKERHUB_REPO=%s\\nIMAGE_TAG=%s\\n" \\
              "$MYSQL_ROOT_PASSWORD" "$JWT_SECRET" "$DOCKERHUB_REPO" "$BUILD_NUMBER" \\
              | ssh $SSH_OPTS "$TARGET" "umask 077 && cat > $DEPLOY_DIR/.env"

            # Same project name as the first cloud-init start, so the old containers are replaced
            # and the existing database volume is kept
            # If a container does not become healthy, print its logs so the cause shows in Jenkins
            ssh $SSH_OPTS "$TARGET" "cd $DEPLOY_DIR && \\
              docker compose -p ucm_devops pull && \\
              { docker compose -p ucm_devops up -d --remove-orphans || \\
                { docker compose -p ucm_devops ps -a; \\
                  docker compose -p ucm_devops logs --tail=80 backend; \\
                  exit 1; }; } && \\
              docker compose -p ucm_devops ps && \\
              docker image prune -f"
          '''
        }
      }
    }

    stage('Verify Azure deployment') {
      steps {
        sh '''
          echo "Waiting for backend on the Azure VM..."
          for i in $(seq 1 40); do
            if curl -fsS "http://$AZURE_VM_IP:5001/health"; then echo; echo "Azure backend OK"; break; fi
            [ "$i" -eq 40 ] && { echo "Azure backend did not respond"; exit 1; }
            sleep 5
          done

          for i in $(seq 1 20); do
            if curl -fsSI "http://$AZURE_VM_IP:3000" | head -n 1; then echo "Azure frontend OK: http://$AZURE_VM_IP:3000"; break; fi
            [ "$i" -eq 20 ] && { echo "Azure frontend did not respond"; exit 1; }
            sleep 5
          done
        '''
      }
    }
  }

  post {
    failure {
      sh 'docker compose ps -a || true; docker compose logs --tail=100 || true'
    }
    always {
      sh 'docker image prune -f || true'
    }
  }
}
