# Terraform 실습

| 디렉터리 | 내용 |
| --- | --- |
| `eks/` | EKS 클러스터와 관리형 노드 그룹 실습 |
| `monitoring/` | EC2 기반 Prometheus, Node Exporter, Pushgateway와 Federation 실습용 인프라 |
| `thanos/` | 전용 EKS 클러스터와 S3에 Prometheus 블록을 저장하는 Thanos Sidecar 실습 |

## Thanos 실습

Prometheus가 메트릭을 수집해 로컬 TSDB 블록으로 만들면 같은 Pod의 Thanos Sidecar가 완성된 블록을 S3에 업로드합니다. Grafana는 차트가 구성한 Prometheus 데이터 소스를 사용합니다.

- 서울 리전(`ap-northeast-2`)에 `demo-thanos` EKS 클러스터와 전용 VPC를 생성합니다. 관리형 노드 그룹은 기본 워커 노드 1대로 시작합니다.
- Sidecar는 EKS 노드 IAM 역할에 연결된 `AmazonS3FullAccess`로 기본 버킷 `demo-thanos-73948216`에 접근합니다. 버킷 공개 접근은 차단됩니다.
- 실습용 TSDB 블록 크기는 1분이고 로컬 보존 기간은 10분입니다. `environment=demo` 외부 라벨로 소스를 식별합니다.

### 1. AWS 인프라 생성

AWS CLI 인증과 Terraform, kubectl, Helm을 준비한 뒤 저장소 루트에서 실행합니다. EKS, NAT 게이트웨이, EC2, 로드밸런서 등에는 AWS 요금이 발생합니다.

```bash
terraform -chdir=thanos init
terraform -chdir=thanos plan
terraform -chdir=thanos apply

aws eks update-kubeconfig --region ap-northeast-2 --name demo-thanos
kubectl get nodes
```

기본 버킷 이름을 이미 사용 중이면 Terraform의 `bucket_name` 변수와 `thanos/values.yaml`의 `config.bucket`에 같은 새 이름을 지정합니다.

### 2. Helm 설치

Prometheus, Grafana, Thanos Sidecar는 `LoadBalancer` 서비스를 사용합니다. 외부 접속 전에 `thanos/values.yaml`의 실습용 Grafana 비밀번호 `admin`을 변경하세요. 아래 명령은 `blockSize` 필드를 포함하는 CRD와 함께 확인한 차트 버전을 사용합니다.

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update prometheus-community

helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --version 96.9.3 \
  --namespace monitoring \
  --create-namespace \
  -f thanos/values.yaml
```

기존 설치를 업데이트할 때는 처음 설치한 릴리스 이름과 네임스페이스를 사용합니다. 이전 차트에서 업그레이드하는 경우에는 설치된 Prometheus CRD가 `spec.thanos.blockSize`를 지원하는지 확인합니다.

### 3. 접속 및 S3 업로드 확인

```bash
kubectl -n monitoring get pods,svc
aws s3 ls "s3://$(terraform -chdir=thanos output -raw bucket_name)/"
```

`EXTERNAL-IP` 열의 주소와 서비스 포트로 접속합니다. 해당 열이 `<pending>`이면 로드밸런서가 생성 중입니다. 첫 S3 블록은 메트릭 수집, 블록 생성, Sidecar 업로드가 끝난 뒤 표시됩니다.
