pipeline {
    agent any
    stages {
        stage('Verify and checksum') {
            steps {
                dir('build/test-results/pester') { deleteDir() }
                sh './gradlew clean scriptChecksum --continue'
            }
            post {
                always {
                    script {
                        if (fileExists('build/test-results/pester/results.xml')) {
                            junit 'build/test-results/pester/results.xml'
                        }
                    }
                }
                success {
                    archiveArtifacts artifacts: 'build/distributions/Invoke-PowerShellGuideCheck.ps1,build/distributions/Invoke-PowerShellGuideCheck.ps1.sha256'
                }
            }
        }
    }
}
