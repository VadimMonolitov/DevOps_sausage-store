pipeline {
    agent any 

    triggers {
        pollSCM('H/5 * * * *') 
    }

    tools {
        maven 'maven-3.8.1'  
        nodejs 'node-16' 
    }

    stages {
        stage('Build & Test backend') {
            steps {
                dir("backend") { 
                    sh 'mvn package' 
                }
            }

            post {
                success {
                    junit 'backend/target/surefire-reports/**/*.xml' 
                }
            }
        }

        stage('Build frontend') {
            steps {
                dir("frontend") {
                    sh 'npm install' 
                    sh 'npm run build' 
                }
            }
        }
        
        stage('Save artifacts') {
            steps {
                archiveArtifacts(artifacts: 'backend/target/sausage-store-0.0.1-SNAPSHOT.jar')
                archiveArtifacts(artifacts: 'frontend/dist/frontend/*')
            }
            
            post {
                success {
                    script {
                        def chatId = '-1002676216568'
                        def botToken = '5933756043:AAE8JLL5KIzgrNBeTP5e-1bkbJy4YRoeGjs'
                        def yourName = 'Вадим Полторака'
                        def message = "${yourName} собрал приложение"

                        sh """
                            curl -X POST -H 'Content-type: application/json' \\
                            --data '{\\"chat_id\\": \\"${chatId}\\", \\"text\\": \\"${message}\\" }' \\
                            https://api.telegram.org/bot${botToken}/sendMessage
                        """
                    }
                }
            }
        }
    }
}