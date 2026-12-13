// Task 5: check out code, build the JAR and push it to the Nexus server.
// Nexus is reached inside the cluster through the "nexus" Service (Task 9).
pipeline {
    agent any

    environment {
        NEXUS_URL = 'http://nexus:8081/repository/maven-snapshots/'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Build JAR') {
            steps {
                sh 'chmod +x mvnw'
                sh './mvnw -B clean package -DskipTests'
                sh 'ls -l target/*.jar'
            }
        }

        stage('Archive JAR') {
            steps {
                archiveArtifacts artifacts: 'target/*.jar', fingerprint: true
            }
        }

        stage('Push JAR to Nexus') {
            steps {
                // Jenkins credential with id "nexus-creds" (username + password of a Nexus user)
                withCredentials([usernamePassword(credentialsId: 'nexus-creds',
                                                  usernameVariable: 'NEXUS_USER',
                                                  passwordVariable: 'NEXUS_PASS')]) {
                    writeFile file: 'nexus-settings.xml', text: '''<settings>
  <servers>
    <server>
      <id>nexus</id>
      <username>${env.NEXUS_USER}</username>
      <password>${env.NEXUS_PASS}</password>
    </server>
  </servers>
</settings>'''
                    sh './mvnw -B -s nexus-settings.xml deploy -DskipTests -DaltDeploymentRepository=nexus::default::$NEXUS_URL'
                }
            }
        }
    }

    post {
        always {
            sh 'rm -f nexus-settings.xml'
        }
        success {
            echo 'JAR built and pushed to Nexus.'
        }
    }
}
