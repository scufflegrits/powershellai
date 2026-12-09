pipeline {
    agent any
    options { skipDefaultCheckout() }
    stages {
        stage('Check out Bitbucket revision') {
            steps {
                deleteDir()
                checkout scm
            }
        }
        stage('Verify and checksum') {
            steps {
                script {
                    if (isUnix()) {
                        sh './gradlew clean scriptChecksum --continue'
                    } else {
                        bat 'gradlew.bat clean scriptChecksum --continue -PpythonExecutable=python'
                    }
                }
            }
            post {
                always {
                    script {
                        if (fileExists('build/test-results/pester/results.xml')) {
                            junit 'build/test-results/pester/results.xml'
                        } else if (currentBuild.currentResult == 'SUCCESS') {
                            error 'Gradle succeeded but the Pester JUnit report is missing.'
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
