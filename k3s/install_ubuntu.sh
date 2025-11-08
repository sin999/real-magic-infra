# 1. Обновите систему
sudo apt update && sudo apt upgrade -y

# 2. Запустите установку
curl -sfL https://get.k3s.io | sh -

# 3. Настройте доступ
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown $USER:$USER ~/.kube/config

# 4. Проверьте
kubectl get nodes