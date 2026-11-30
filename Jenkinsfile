pipeline {
  agent { label 'rootless-docker' }

  environment {
    COMPOSE_PROJECT_NAME = 'ucm'
    // Secrets stored in Jenkins (Manage Jenkins -> Credentials), not in Git
    MYSQL_ROOT_PASSWORD = credentials('ucm-mysql-root-password')
    JWT_SECRET          = credentials('ucm-jwt-secret')
    BACKEND_URL  = 'http://localhost:5001/health'
    FRONTEND_URL = 'http://localhost:3000'
  }

  triggers {
    pollSCM('H/5 * * * *')
  }

  options {
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '10'))
  }

  stages {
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
