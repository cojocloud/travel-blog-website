#!/usr/bin/env bash

set -e

log() {
  echo "==> $1"
}

########################################
# Base packages
########################################

log "Updating system..."

sudo apt-get update -y

log "Installing base tools..."

sudo apt-get install -y \
curl wget git unzip zip jq \
build-essential software-properties-common \
ca-certificates gnupg lsb-release \
python3 python3-pip openjdk-21-jdk

########################################
# Jenkins
########################################

if ! command -v jenkins >/dev/null 2>&1; then

  log "Installing Jenkins..."

  if [ ! -f /usr/share/keyrings/jenkins-keyring.asc ]; then
    curl -fsSL https://pkg.jenkins.io/debian/jenkins.io-2026.key | \
      sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
  fi

  if [ ! -f /etc/apt/sources.list.d/jenkins.list ]; then
    echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian binary/" | \
      sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
  fi

  sudo apt-get update -y
  sudo apt-get install -y jenkins

fi

sudo systemctl enable --now jenkins

########################################
# Docker
########################################

if ! command -v docker >/dev/null 2>&1; then

  log "Installing Docker..."

  sudo install -m 0755 -d /etc/apt/keyrings

  if [ ! -f /etc/apt/keyrings/docker.gpg ]; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
      sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  fi

  if [ ! -f /etc/apt/sources.list.d/docker.list ]; then
    echo \
"deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
https://download.docker.com/linux/ubuntu \
$(lsb_release -cs) stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
  fi

  sudo apt-get update -y

  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

fi

sudo groupadd -f docker
sudo usermod -aG docker ubuntu || true
sudo usermod -aG docker jenkins || true

sudo systemctl enable --now docker

########################################
# kubectl
########################################

if ! command -v kubectl >/dev/null 2>&1; then

  log "Installing kubectl..."

  curl -LO https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl

  chmod +x kubectl
  sudo mv kubectl /usr/local/bin/

fi

########################################
# kubectx & kubens
########################################

if [ ! -d /opt/kubectx ]; then

  log "Installing kubectx/kubens..."

  sudo git clone https://github.com/ahmetb/kubectx /opt/kubectx

  sudo ln -sf /opt/kubectx/kubectx /usr/local/bin/kubectx
  sudo ln -sf /opt/kubectx/kubens /usr/local/bin/kubens

fi

########################################
# Helm
########################################

if ! command -v helm >/dev/null 2>&1; then

  log "Installing Helm..."

  curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

fi

########################################
# Terraform
########################################

if ! command -v terraform >/dev/null 2>&1; then

  log "Installing Terraform..."

  cd /tmp

  curl -LO https://releases.hashicorp.com/terraform/1.14.6/terraform_1.14.6_linux_amd64.zip

  unzip -o terraform_1.14.6_linux_amd64.zip

  sudo mv terraform /usr/local/bin/

fi

########################################
# AWS CLI
########################################

if ! command -v aws >/dev/null 2>&1; then

  log "Installing AWS CLI..."

  cd /tmp

  curl -LO https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip

  unzip -o awscli-exe-linux-x86_64.zip

  sudo ./aws/install

fi

########################################
# Node.js
########################################

if ! command -v node >/dev/null 2>&1; then

  log "Installing Node.js..."

  curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -

  sudo apt-get install -y nodejs

fi

########################################
# GitHub CLI
########################################

if ! command -v gh >/dev/null 2>&1; then

  log "Installing GitHub CLI..."

  if [ ! -f /usr/share/keyrings/githubcli-archive-keyring.gpg ]; then
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | \
      sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
  fi

  if [ ! -f /etc/apt/sources.list.d/github-cli.list ]; then
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | \
      sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
  fi

  sudo apt-get update -y
  sudo apt-get install -y gh

fi

########################################
# Trivy
########################################

if ! command -v trivy >/dev/null 2>&1; then

  log "Installing Trivy..."

  if [ ! -f /usr/share/keyrings/trivy.gpg ]; then
    wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | \
      gpg --dearmor | \
      sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
  fi

  if [ ! -f /etc/apt/sources.list.d/trivy.list ]; then
    echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | \
      sudo tee /etc/apt/sources.list.d/trivy.list
  fi

  sudo apt-get update
  sudo apt-get install -y trivy

fi

########################################
# kops
########################################

if ! command -v kops >/dev/null 2>&1; then

  log "Installing kops..."

  curl -LO https://github.com/kubernetes/kops/releases/latest/download/kops-linux-amd64

  chmod +x kops-linux-amd64
  sudo mv kops-linux-amd64 /usr/local/bin/kops

fi

########################################
# Verify installations
########################################

log "Verifying installations..."

kubectl version --client || true
kops version || true
aws --version || true
terraform --version || true
docker --version || true
trivy --version || true
kubens -h >/dev/null 2>&1 || true
kubectx -h >/dev/null 2>&1 || true
helm version || true
gh --version || true
java --version || true
node --version || true

echo "All tools verified."

########################################
# Jenkins info
########################################

if [ -f /var/lib/jenkins/secrets/initialAdminPassword ]; then
  echo
  echo "Jenkins Initial Admin Password:"
  sudo cat /var/lib/jenkins/secrets/initialAdminPassword
fi

# Install eksctl
curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp
sudo mv /tmp/eksctl /usr/local/bin
eksctl version

echo
echo "Jenkins URL:"
echo "http://$(curl -s checkip.amazonaws.com):8080"

echo "Jenkins Initial Admin Password:"
sudo cat /var/lib/jenkins/secrets/initialAdminPassword

log "Bootstrap complete."
