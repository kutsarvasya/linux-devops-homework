# ДЗ 7 — Django в Amazon EKS з Helm

Django з уроку 4 працює в Amazon EKS у регіоні `us-west-2`. Мережу відтворено з Terraform-модуля уроку 5. Кластер має два керовані EC2-вузли в приватних підмережах.

## Структура

- `main.tf`, `backend.tf`, `outputs.tf` — конфігурація Terraform, віддалений state і вихідні дані.
- `modules/s3-backend` — приватний S3-бакет із версіюванням і таблиця DynamoDB для блокування state.
- `modules/vpc` — VPC, публічні та приватні підмережі, Internet Gateway і NAT Gateway.
- `modules/ecr` — репозиторій для образів Django.
- `modules/eks` — кластер, група вузлів, IAM-ролі та Metrics Server.
- `charts/django-app` — Helm-чарт із Deployment, Service, ConfigMap і HPA.
- `postgres.yaml` — навчальна база PostgreSQL 16 із тимчасовим сховищем. Дані видаляються при заміні пода бази.
- `Dockerfile` і `config/` у корені репозиторію — вихідний код і збірка Django.

## Розгортання інфраструктури

Потрібні Terraform, AWS CLI, Docker Buildx, kubectl і Helm. Команди нижче виконуються з кореня репозиторію.

Для першого запуску виберіть унікальне ім’я бакета й укажіть його в `lesson-7/backend.tf` та `TF_VAR_state_bucket_name`. Тимчасово перейменуйте `backend.tf` на `backend.tf.disabled`.

```bash
export AWS_PROFILE=admin-tf
export TF_VAR_state_bucket_name="<ім’я-бакета>"
public_ip=$(curl -4fsS https://checkip.amazonaws.com)
export TF_VAR_kubectl_cidr="${public_ip}/32"

terraform -chdir=lesson-7 init
terraform -chdir=lesson-7 plan -target=module.s3_backend
terraform -chdir=lesson-7 apply -target=module.s3_backend
```

Поверніть назву `backend.tf` і підтвердьте копіювання локального state в S3.

```bash
terraform -chdir=lesson-7 init -migrate-state
terraform -chdir=lesson-7 plan
terraform -chdir=lesson-7 apply

aws eks update-kubeconfig --region us-west-2 --name lesson-7-eks \
  --profile "$AWS_PROFILE" --alias lesson-7-eks
kubectl --context lesson-7-eks get nodes
kubectl --context lesson-7-eks top nodes
```

## Збірка образу та встановлення чарта

```bash
ecr_url=$(terraform -chdir=lesson-7 output -raw ecr_repository_url)
aws ecr get-login-password --region us-west-2 |
  docker login --username AWS --password-stdin "${ecr_url%%/*}"
docker buildx build --platform linux/amd64 --load -t "${ecr_url}:v2" .
docker push "${ecr_url}:v2"

kubectl --context lesson-7-eks create namespace lesson-7
kubectl --context lesson-7-eks -n lesson-7 create secret generic django-app-secrets \
  --from-literal=POSTGRES_PASSWORD="$(openssl rand -hex 24)" \
  --from-literal=DJANGO_SECRET_KEY="$(openssl rand -hex 32)"

kubectl --context lesson-7-eks -n lesson-7 apply -f lesson-7/postgres.yaml
kubectl --context lesson-7-eks -n lesson-7 rollout status deployment/db --timeout=180s

helm lint lesson-7/charts/django-app
helm upgrade --install django-app lesson-7/charts/django-app \
  --kube-context lesson-7-eks --namespace lesson-7 \
  --set-string "image.repository=$ecr_url"

kubectl --context lesson-7-eks -n lesson-7 get svc django-app --watch
```

Коли Service отримає DNS-ім’я балансувальника, вийдіть із перегляду через `Ctrl+C` і виконайте:

```bash
lb_host=$(kubectl --context lesson-7-eks -n lesson-7 get svc django-app \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

helm upgrade django-app lesson-7/charts/django-app \
  --kube-context lesson-7-eks --namespace lesson-7 \
  --set-string "image.repository=$ecr_url" \
  --set-string "config.DJANGO_ALLOWED_HOSTS=$lb_host"

kubectl --context lesson-7-eks -n lesson-7 rollout status deployment/django-app --timeout=180s
kubectl --context lesson-7-eks -n lesson-7 exec deployment/django-app -- \
  python manage.py migrate --noinput

curl -sSL -o /dev/null -w 'HTTP %{http_code}\n' "http://${lb_host}/admin/"
kubectl --context lesson-7-eks -n lesson-7 get pods,svc,hpa
```

## Результати перевірки

- Обидва вузли EKS були в стані `Ready`.
- Образ Django з тегом `v2` завантажено в ECR. Міграції PostgreSQL виконано.
- `/admin/` через публічний балансувальник повернув HTTP 200 після переходу на сторінку входу.
- HPA використовує ціль `70%` CPU та межі 2–6 подів. Під час двохвилинного тесту запитами до внутрішнього Service кількість реплік зросла з 2 до 4, а потім до 6.

## Видалення ресурсів

Спочатку видаліть Helm-реліз і дочекайтеся видалення балансувальника AWS. Потім видаліть namespace `lesson-7` і очистьте навчальний репозиторій ECR від образів. Перевірте план видалення EKS, ECR та VPC і видаліть ці модулі, поки Terraform використовує S3 і DynamoDB.

Для видалення самого бекенду вимкніть `backend.tf`, перенесіть актуальний state на локальний диск через `terraform init -migrate-state` і перевірте його через `terraform state list`. Після цього очистьте навчальний S3-бакет від усіх версій об’єктів і маркерів видалення. Перевірте `terraform plan -destroy` і запустіть `terraform destroy`.