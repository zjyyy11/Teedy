pipeline {
    agent any

    options {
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
                // 排除两类用例：TestFileResource（依赖 tesseract/ffmpeg，单类 900 秒）、*IT（UI 用例需先起站点，单独 Job 跑）
                bat '"%MAVEN%" -B -Dmaven.test.failure.ignore=true -Dsurefire.failIfNoSpecifiedTests=false "-Dtest=!TestFileResource,!*IT" clean package'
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
                archiveArtifacts artifacts: '**/target/*.jar, **/target/*.war', allowEmptyArchive: true, fingerprint: true
                archiveArtifacts artifacts: '**/target/site/jacoco/**, **/target/reports/**, **/target/site/apidocs/**, **/target/site/pmd.html', allowEmptyArchive: true
            }
        }

        // ---- 实验九：Docker 三个阶段 ----
        // Jenkins 跑在 Windows 上，容器运行时在 WSL2 的 Ubuntu22 里，三个 ps1 负责跨过这层边界。
        stage('Docker 构建镜像') {
            steps {
                bat '"%WINDIR%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File ci\\docker-build.ps1'
            }
        }

        stage('Docker 运行容器') {
            steps {
                bat '"%WINDIR%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File ci\\docker-run.ps1'
            }
        }

        stage('Docker 镜像发布') {
            steps {
                bat '"%WINDIR%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File ci\\docker-save.ps1'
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
