pipeline {
    agent any

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
    }

    environment {
        JAVA_HOME = 'C:\\Program Files\\Amazon Corretto\\jdk21.0.11_10'
        MAVEN = 'C:\\apache-maven-3.8.8\\bin\\mvn.cmd'
        SONAR_HOST = 'http://localhost:9100'
    }

    stages {
        stage('检出代码') {
            steps {
                checkout scm
                bat 'git log -1 --pretty=format:"%%h %%s" && git status --short'
            }
        }

        stage('构建与单元测试') {
            steps {
                // 测试失败不中断构建，留给后面的 junit 步骤汇总；覆盖率由 jacoco 在 test 阶段产出。
                // TestFileResource 依赖本机 tesseract/ffmpeg，单类要 900 秒，CI 上先排除，本地全量仍可跑。
                bat '"%MAVEN%" -B -Dmaven.test.failure.ignore=true -Dsurefire.failIfNoSpecifiedTests=false "-Dtest=!TestFileResource" clean package'
            }
        }

        stage('PMD 静态检查') {
            steps {
                bat '"%MAVEN%" -B pmd:pmd'
            }
        }

        stage('SonarQube 质量扫描') {
            steps {
                withCredentials([string(credentialsId: 'sonar-token', variable: 'SONAR_TOKEN')]) {
                    bat '''
                        "%MAVEN%" -B -DskipTests sonar:sonar ^
                          -Dsonar.host.url=%SONAR_HOST% ^
                          -Dsonar.token=%SONAR_TOKEN% ^
                          -Dsonar.projectKey=teedy ^
                          -Dsonar.projectName=Teedy ^
                          -Dsonar.projectVersion=1.12-SNAPSHOT ^
                          -Dsonar.sourceEncoding=UTF-8 ^
                          -Dsonar.java.source=11 "-Dsonar.exclusions=**/target/**,**/*.js,**/*.css,**/*.html" ^
                          "-Dsonar.coverage.jacoco.xmlReportPaths=D:\\project\\teedy\\docs-core\\target\\site\\jacoco\\jacoco.xml,D:\\project\\teedy\\docs-web\\target\\site\\jacoco\\jacoco.xml"
                    '''
                }
            }
        }

        stage('生成测试报告') {
            steps {
                bat '"%MAVEN%" -B surefire-report:report -DskipTests'
            }
        }

        stage('归档产物') {
            steps {
                junit allowEmptyResults: true, testResults: '**/target/surefire-reports/*.xml'
                archiveArtifacts artifacts: '**/target/*.jar, **/target/*.war', allowEmptyArchive: true, fingerprint: true
                archiveArtifacts artifacts: '**/target/site/jacoco/**, **/target/reports/**, **/target/site/apidocs/**, **/target/site/pmd.html', allowEmptyArchive: true
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: true, testResults: '**/target/surefire-reports/*.xml'
            echo "本次构建结果: ${currentBuild.currentResult}，耗时 ${currentBuild.durationString}"
        }
        success {
            echo '流水线全绿：编译 → 测试 → PMD → SonarQube → 报告 → 归档 全部完成'
        }
        unstable {
            echo '构建不稳定：存在失败的测试用例，请看 Test Result 与 surefire 报告'
        }
    }
}
