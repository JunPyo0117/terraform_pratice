# Grafana OSS 실습 클러스터

서울 리전의 두 퍼블릭 서브넷에 EKS를 만들고 워커는 `t3.medium` 한 대로 시작합니다. Amazon EFS를 NFS 서버로 사용하며, Kubernetes NFS CSI Driver가 PVC마다 EFS에 하위 디렉터리를 만듭니다. EFS는 워커 보안 그룹에서 오는 TCP 2049 연결을 허용합니다.

## EKS 생성

이 폴더에서 실행합니다. Git에서 제외되는 `terraform.tfvars` 파일에 `api_public_access_cidrs = ["공인IP/32"]`를 설정합니다. 접속 IP가 바뀌면 해당 값을 수정합니다.

```sh
terraform init
aws-vault exec fastcampus -- terraform apply
aws-vault exec fastcampus -- aws eks update-kubeconfig \
  --region ap-northeast-2 --name grafana-oss-lab --alias grafana-oss-lab
```

## NFS CSI Driver 설치

```sh
aws-vault exec fastcampus -- helm upgrade --install csi-driver-nfs csi-driver-nfs \
  --repo https://raw.githubusercontent.com/kubernetes-csi/csi-driver-nfs/master/charts \
  --version 4.13.6 --namespace kube-system --kube-context grafana-oss-lab --wait

terraform output -raw nfs_storage_class | \
  aws-vault exec fastcampus -- kubectl --context grafana-oss-lab apply -f -

aws-vault exec fastcampus -- kubectl --context grafana-oss-lab get storageclass nfs-csi
```

PVC에서 `storageClassName: nfs-csi`를 지정하고 공유 볼륨이 필요하면 `accessModes: [ReadWriteMany]`를 사용합니다. OpenLens에서는 kubeconfig의 `grafana-oss-lab` 컨텍스트를 선택합니다.
