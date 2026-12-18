pipeline {

    agent any

    options {
        skipDefaultCheckout(true)
        timestamps()
    }

    stages {

        stage('Checkout GitHub') {
            steps {
                echo 'Downloading source code from GitHub'
                checkout scm
            }
        }

        stage('Verify Project Files') {
            steps {
                sh '''
                    echo "Checking project structure"

                    test -f terraform/main.tf
                    test -f terraform/inventory.tf
                    test -f ansible/jenkins.yml
                    test -f ansible/master.yml
                    test -f ansible/worker.yml
                    test -f ansible/monitoring.yml

                    echo "Project files verified"
                '''
            }
        }

        stage('Terraform Format Check') {
            steps {
                sh '''
                    command -v terraform >/dev/null || {
                        echo "Terraform is not installed on this Jenkins agent"
                        exit 1
                    }

                    terraform fmt -check -recursive terraform/
                '''
            }
        }

        stage('Ansible Syntax Check') {
            steps {
                sh '''
                    command -v ansible-playbook >/dev/null || {
                        echo "Ansible is not installed on this Jenkins agent"
                        exit 1
                    }

                    for playbook in \
                        ansible/jenkins.yml \
                        ansible/master.yml \
                        ansible/worker.yml \
                        ansible/monitoring.yml
                    do
                        ansible-playbook -i 'localhost,' --syntax-check "$playbook"
                    done
                '''
            }
        }

    }

    post {

        success {
            echo 'Infrastructure code validation successful!'
        }

        failure {
            echo 'Pipeline failed. Check the console output.'
        }

    }

}
