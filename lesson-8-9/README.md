# Домашнє завдання 8–9 · CI/CD для Django в Amazon EKS

Після коміту в гілку `lesson-8-9` Jenkins збирає образ Django, публікує його в Amazon ECR і змінює тег у GitOps-репозиторії. Argo CD відстежує гілку `main` цього репозиторію та оновлює застосунок у кластері `lesson-8-9-eks`. Регіон AWS — Франкфурт (`eu-central-1`).

| Репозиторій | Призначення |
| --- | --- |
| [linux-devops-homework · lesson-8-9](https://github.com/kutsarvasya/linux-devops-homework/tree/lesson-8-9) | Код Django і Dockerfile у корені, Terraform, [Jenkinsfile](Jenkinsfile) та [опис пода агента](jenkins-agent.yaml) у `lesson-8-9/` |
| [django-gitops · main](https://github.com/kutsarvasya/django-gitops/tree/main/charts/django-app) | Джерело Helm-чарту для Argo CD. Jenkins змінює `image.tag` у `charts/django-app/values.yaml` |

## Схема розгортання

```mermaid
flowchart TD
    A["GitHub · lesson-8-9"] -->|pollSCM| B["Jenkins · django-ci-cd"]
    B --> C["Агент у Kubernetes"]
    C -->|Kaniko| D["Amazon ECR"]
    C -->|Git після публікації образу| E["django-gitops · main"]
    E -->|Helm chart і values.yaml| F["Argo CD · django-app"]
    F -->|Автоматична синхронізація| G["Deployment у EKS"]
    G --> H["Поди Django"]
    D -->|Образ із новим тегом| H
    H --> I["PostgreSQL · db"]
```

[Terraform](main.tf) створює мережу, ECR та EKS. У приватних підмережах працюють два вузли `t3.medium`. Jenkins зберігає дані на зашифрованому томі EBS `gp3` обсягом 10 GiB. Агент отримує права на публікацію образів через [EKS Pod Identity](jenkins_agent.tf). Окремий контейнер Git записує зміни в GitHub. Завдяки двом репозиторіям коміт Jenkins із новим тегом не запускає повторну збірку коду.

## Результат перевірки 12 грудня 2026 року

Для перевірки я виправив завантаження стилів Django Admin. До зміни запит до `/static/admin/css/base.css` повертав HTTP 404. Я додав WhiteNoise і крок `collectstatic` у [Dockerfile](../Dockerfile). Після автоматичного оновлення той самий запит повернув **HTTP 200** з вимкненим режимом налагодження.

| Етап | Що вдалося перевірити |
| --- | --- |
| Jenkins | Після першої ручної збірки опитування Git виявило [зміну коду 0da7e1b](https://github.com/kutsarvasya/linux-devops-homework/commit/0da7e1b72b57197c202c89aa7cf18ca90a87bda2). Збірка №2 завершилася успішно |
| ECR | Тег змінився з `b818b0743e1c-1` на `0da7e1b72b57-2`. Формат — перші 12 символів SHA коду та номер збірки |
| GitOps | Jenkins CI оновив [values.yaml у коміті 224f3ab](https://github.com/kutsarvasya/django-gitops/blob/224f3ab9d1f3999ab0bb3a4392b4eaaea7531af6/charts/django-app/values.yaml) |
| Argo CD | `Synced` до `main (224f3ab)`, `Healthy`, `Sync OK`. Автоматичну синхронізацію ввімкнено |
| Kubernetes | Deployment отримав тег збірки №2. Два поди нової ревізії мали стан `Running`, готовність `1/1` і 0 перезапусків |

<details>
<summary>Jenkins — виявлення коміту та дві успішні збірки</summary>

![Журнал опитування SCM та збірка №2](docs/jenkins-scm.png)

</details>

<details>
<summary>Argo CD — коміт Jenkins CI та дерево ресурсів</summary>

![Ревізія 224f3ab, новий ReplicaSet і два готові поди](docs/argocd-tree.png)

</details>

## 1. Підготовка

Команди виконуються з кореня `linux-devops-homework`. Потрібні Git, AWS CLI, Terraform, kubectl, Helm, curl та OpenSSL. Для прикладів копіювання паролів використано macOS. Створення EKS, вузлів, NAT Gateway і дисків передбачає витрати в AWS.

Для власного розгортання підготуйте два репозиторії. Скопіюйте [початковий чарт](charts/django-app) до `charts/django-app` у гілці `main` другого репозиторію. У [main.tf](main.tf) та [Jenkinsfile](Jenkinsfile) задайте його адресу. Для іншого AWS-акаунта оновіть `ECR_REPOSITORY` у Jenkinsfile та `image.repository` у чарті GitOps. Збережіть зміни в потрібних гілках до запуску завдання Jenkins.

```bash
export AWS_PROFILE=admin-tf
export AWS_REGION=eu-central-1
export AWS_DEFAULT_REGION="$AWS_REGION"
export CTX=lesson-8-9-eks
aws sts get-caller-identity
public_ip=$(curl -4fsS https://checkip.amazonaws.com) &&
  export TF_VAR_kubectl_cidr="${public_ip}/32"
```

Профіль має відповідати вашому обліковому запису. Доступ до публічного API EKS обмежено поточною IPv4-адресою. У новому терміналі відновіть змінні середовища.

## 2. Сховище стану Terraform

**Лише для нового середовища.** Виберіть унікальне ім’я бакета для `TF_VAR_state_bucket_name` і вкажіть його також у полі `bucket` у [backend.tf](backend.tf). Перші чотири ресурси створюються з локальним станом.

```bash
export TF_VAR_state_bucket_name="lesson-8-9-tfstate-$(uuidgen | tr '[:upper:]' '[:lower:]')"
echo "$TF_VAR_state_bucket_name"
```

Після оновлення `backend.tf` виконайте команди нижче. Під час міграції підтвердьте копіювання стану в S3.

```bash
mv -n lesson-8-9/backend.tf lesson-8-9/backend.tf.disabled
terraform -chdir=lesson-8-9 init
terraform -chdir=lesson-8-9 validate
terraform -chdir=lesson-8-9 apply -target=module.s3_backend
mv -n lesson-8-9/backend.tf.disabled lesson-8-9/backend.tf
terraform -chdir=lesson-8-9 init -migrate-state
terraform -chdir=lesson-8-9 state list
```

Для наявного середовища використовуйте ім’я чинного бакета та звичайний `terraform -chdir=lesson-8-9 init`. У конфігурації увімкнено `use_lockfile`. Terraform також попереджає про застарілий параметр `dynamodb_table`, залишений для навчальної таблиці блокувань.

## 3. Кластер і сервіси

Спочатку створіть інфраструктуру AWS, далі встановіть сервіси в готовий кластер. Перед кожним `apply` перевірте план. Параметр `-target` використано для поетапного створення. Наприкінці виконується повний план.

```bash
terraform -chdir=lesson-8-9 plan -target=module.vpc -target=module.ecr \
  -target=module.eks -out=infra.tfplan
terraform -chdir=lesson-8-9 apply infra.tfplan
aws eks update-kubeconfig --region "$AWS_REGION" --profile "$AWS_PROFILE" \
  --name "$CTX" --alias "$CTX"
kubectl --context "$CTX" get nodes
kubectl --context "$CTX" -n kube-system get pods
terraform -chdir=lesson-8-9 output -raw ecr_repository_url
```

Коли обидва вузли мають стан `Ready`, перевірте URL репозиторію ECR і запустіть другий етап.

```bash
terraform -chdir=lesson-8-9 plan -target=module.jenkins \
  -target=module.argo_cd.helm_release.argocd \
  -target=aws_eks_pod_identity_association.jenkins_agent -out=services.tfplan
terraform -chdir=lesson-8-9 apply services.tfplan
kubectl --context "$CTX" -n jenkins get pods,pvc
kubectl --context "$CTX" -n argocd get pods
```

[Модуль Jenkins](modules/jenkins/jenkins.tf) встановлює чарт `5.15.8`, [модуль Argo CD](modules/argo_cd/argo_cd.tf) — `10.20.9`. Очікуваний стан PVC Jenkins — `Bound`.

## 4. Завдання Jenkins

В окремому терміналі запустіть перенаправлення порту. Залиште процес активним.

```bash
kubectl --context lesson-8-9-eks -n jenkins port-forward svc/jenkins 8080:8080
```

В іншому терміналі скопіюйте пароль. Увійдіть у [Jenkins](http://localhost:8080) як `admin`.

```bash
kubectl --context lesson-8-9-eks -n jenkins get secret jenkins \
  -o jsonpath='{.data.jenkins-admin-password}' | base64 -D | pbcopy
```

1. Створіть у GitHub токен із доступом лише до `django-gitops` та правами **Contents → Read and write**.
2. У **Manage Jenkins → Credentials → System → Global** додайте **Username with password**. Вкажіть логін GitHub, токен у полі пароля та ID `github-gitops`.
3. У **New Item** створіть Pipeline `django-ci-cd`. Заповніть поля за таблицею та збережіть.

| Поле | Значення |
| --- | --- |
| Definition | Pipeline script from SCM |
| SCM | Git |
| Repository URL | `https://github.com/kutsarvasya/linux-devops-homework.git` |
| Credentials для читання публічного коду | `none` |
| Branch Specifier | `*/lesson-8-9` |
| Script Path | `lesson-8-9/Jenkinsfile` |

Першу збірку запустіть через **Build Now**. У **Console Output** перевірте тег образу, публікацію в ECR, коміт у GitOps та `Finished: SUCCESS`. Далі `pollSCM('H/5 * * * *')` перевіряє зміни кожні п’ять хвилин. У журналі опитування Git видно ревізію гілки та результат перевірки.

```bash
aws ecr list-images --repository-name lesson-8-9-ecr --filter tagStatus=TAGGED \
  --query 'imageIds[].imageTag' --output table
git ls-remote https://github.com/kutsarvasya/django-gitops.git refs/heads/main
```

## 5. PostgreSQL та застосунок Argo CD

До першої синхронізації створіть простір імен, спільний Secret і базу даних. Пароль PostgreSQL і ключ Django генеруються один раз. Не додавайте їх до Git.

```bash
kubectl --context "$CTX" create namespace django-app
kubectl --context "$CTX" -n django-app create secret generic django-app-secrets \
  --from-literal=POSTGRES_PASSWORD="$(openssl rand -hex 24)" \
  --from-literal=DJANGO_SECRET_KEY="$(openssl rand -hex 32)"
kubectl --context "$CTX" -n django-app apply -f lesson-8-9/postgres.yaml
kubectl --context "$CTX" -n django-app rollout status deployment/db --timeout=180s
```

Перевірте повний план. У тестовому середовищі залишалося створити лише реліз `argocd-applications`.

```bash
helm lint lesson-8-9/modules/argo_cd/charts
helm lint lesson-8-9/charts/django-app
terraform -chdir=lesson-8-9 plan -out=gitops.tfplan
terraform -chdir=lesson-8-9 apply gitops.tfplan
kubectl --context "$CTX" -n argocd get applications
```

Локальний чарт реєструє [репозиторій](modules/argo_cd/charts/templates/repository.yaml) та створює [Application](modules/argo_cd/charts/templates/application.yaml). Argo CD стежить за `main` і шляхом `charts/django-app`. Параметр `prune` прибирає ресурси, вилучені з бажаного стану, а `selfHeal` виправляє розбіжності в кластері. Тег `v2` у локальній копії чарта є початковим значенням. Робочий тег визначає GitOps-репозиторій.

Після створення Deployment дочекайтеся готовності подів і застосуйте міграції.

```bash
kubectl --context "$CTX" -n django-app rollout status deployment/django-app --timeout=300s
kubectl --context "$CTX" -n django-app exec deployment/django-app -- \
  python manage.py migrate --noinput
kubectl --context "$CTX" -n django-app get pods,svc,hpa
```

У цьому навчальному середовищі міграції виконуються вручну. PostgreSQL зберігає дані в `emptyDir`, тому видалення його пода призведе до втрати даних. Django працює через `runserver`. HPA керує 2–6 репліками з цільовим використанням CPU 70%.

## 6. Перевірка автоматичного оновлення

Для кожної команди `port-forward` відкрийте окремий термінал.

```bash
kubectl --context lesson-8-9-eks -n argocd port-forward svc/argocd-server 8443:443
```

```bash
kubectl --context lesson-8-9-eks -n django-app port-forward svc/django-app 8000:80
```

Скопіюйте початковий пароль Argo CD та відкрийте [Argo CD](https://localhost:8443) під користувачем `admin`. Облікові записи Jenkins, Argo CD і Django незалежні.

```bash
kubectl --context lesson-8-9-eks -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -D | pbcopy
```

Після наступного push у `lesson-8-9` дочекайтеся автоматичної збірки Jenkins. У **Applications → django-app** перевірте **Auto sync is enabled**, автора `Jenkins CI` та ревізію GitOps. Під час оновлення статус може перейти в `Progressing`. Коли ревізія збігається з `main`, дочекайтеся `Healthy` та `Synced`.

```bash
kubectl --context "$CTX" -n argocd get application django-app \
  -o custom-columns='SYNC:.status.sync.status,HEALTH:.status.health.status,REVISION:.status.sync.revision'
kubectl --context "$CTX" -n django-app get deployment django-app \
  -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl --context "$CTX" -n django-app get pods
curl -sSL -o /dev/null -w 'Admin HTTP %{http_code}\n' http://127.0.0.1:8000/admin/
curl -sS -o /dev/null -w 'CSS HTTP %{http_code}\n' http://127.0.0.1:8000/static/admin/css/base.css
```

Порівнюйте ревізію Argo CD із SHA коміту **GitOps**, а тег Deployment — із тегом у **Jenkins**. Після заміни пода може знадобитися повторний запуск `port-forward`. Відкрийте [сторінку входу Django Admin](http://127.0.0.1:8000/admin/) і перевірте завантаження стилів.

## 7. Видалення навчального середовища

Перед видаленням перевірте профіль через `aws sts get-caller-identity`, контекст кластера, вміст `terraform -chdir=lesson-8-9 state list` та кожен план. Збережіть потрібні дані. Цей порядок передбачає окреме середовище для завдання.

1. Вимкніть завдання Jenkins, дочекайтеся завершення збірок і відкличте виділений токен GitHub. Зупиніть локальні процеси `port-forward`.
2. Спочатку видаліть реліз із застосунком Argo CD. Після цього можна видалити простір імен Django разом із навчальною базою даних.

```bash
terraform -chdir=lesson-8-9 destroy -target=module.argo_cd.helm_release.argocd_applications
kubectl --context "$CTX" delete namespace django-app --wait=true
```

3. Поки кластер доступний, видаліть Jenkins, Argo CD та роль агента. Перевірте, що PVC Jenkins і відповідний том EBS видалені. Якщо PVC залишився, перевірте його власника та збережіть потрібні дані перед видаленням.

```bash
terraform -chdir=lesson-8-9 destroy -target=module.jenkins -target=module.argo_cd \
  -target=aws_eks_pod_identity_association.jenkins_agent \
  -target=aws_iam_role_policy.jenkins_ecr -target=aws_iam_role.jenkins_agent
kubectl --context "$CTX" -n jenkins get pvc
kubectl --context "$CTX" get pv
```

4. В ECR очистьте лише репозиторій `lesson-8-9-ecr` від усіх образів, зокрема без тегів. Видаліть кластер, мережу та порожній репозиторій. Перевірте, що залишився лише модуль `s3_backend`.

```bash
terraform -chdir=lesson-8-9 destroy -target=module.eks -target=module.vpc -target=module.ecr
terraform -chdir=lesson-8-9 state list
```

5. Для видалення окремого навчального бакета спочатку перенесіть стан із S3 локально. Підтвердьте копіювання, перевірте локальний стан і збережіть резервну копію за межами Git.

```bash
mv -n lesson-8-9/backend.tf lesson-8-9/backend.tf.disabled
terraform -chdir=lesson-8-9 init -migrate-state
terraform -chdir=lesson-8-9 state list
```

6. Лише після перевірки локальної копії очистьте у своєму бакеті всі версії об’єктів і маркери видалення. Перевірте, що фінальний план містить тільки ресурси сховища стану. Після успішного видалення перевірте порожній стан і поверніть файл конфігурації.

```bash
terraform -chdir=lesson-8-9 plan -destroy
terraform -chdir=lesson-8-9 destroy
terraform -chdir=lesson-8-9 state list
mv -n lesson-8-9/backend.tf.disabled lesson-8-9/backend.tf
```

Окремо перевірте в AWS залишкові ресурси цього завдання у Франкфурті, зокрема томи EBS, NAT Gateway та Elastic IP. Порожній стан Terraform сам по собі не підтверджує відсутність витрат.
