# ДЗ 5 — IaC з Terraform

Terraform розгортає інфраструктуру в AWS у регіоні `us-west-2`.

## Структура проєкту

| Файл або каталог | Призначення |
|---|---|
| `main.tf` | Налаштовує провайдер AWS і підключає три модулі |
| `backend.tf` | Зберігає state у S3 та використовує DynamoDB для блокування |
| `outputs.tf` | Виводить адресу бакета, ім'я таблиці DynamoDB, ID VPC і підмереж та URL ECR |
| `modules/s3-backend` | Створює приватний S3-бакет із версіюванням і таблицю DynamoDB з ключем `LockID` |
| `modules/vpc` | Створює VPC, три публічні та три приватні підмережі, Internet Gateway, NAT Gateway і таблиці маршрутів |
| `modules/ecr` | Створює репозиторій зі скануванням образів під час завантаження та політикою доступу для свого AWS-акаунта |

## Перший запуск

Команди виконуються з каталогу `lesson-5`. Потрібен налаштований профіль AWS із правами на створення ресурсів.

1. Виберіть глобально унікальне ім'я S3-бакета. Задайте його в `TF_VAR_state_bucket_name` та використайте те саме ім'я в `backend.tf`.
2. Тимчасово перейменуйте `backend.tf` на `backend.tf.disabled`, щоб почати з локального state.
3. Ініціалізуйте Terraform і створіть ресурси бeкенду:

   ```bash
   export AWS_PROFILE=admin-tf
   export TF_VAR_state_bucket_name="<ім'я-вашого-бакета>"

   terraform init
   terraform plan -target=module.s3_backend
   terraform apply -target=module.s3_backend
   ```

4. Поверніть назву `backend.tf`, перенесіть state в S3 і розгорніть решту ресурсів:

   ```bash
   terraform init -migrate-state
   terraform plan
   terraform apply
   terraform plan
   ```

   Підтвердьте копіювання наявного state під час міграції. Після розгортання останній `plan` має показати `No changes`.

`terraform init` ініціалізує провайдери, модулі та бекенд. `terraform plan` показує заплановані зміни, `terraform apply` застосовує їх, а `terraform destroy` видаляє ресурси, які відстежує поточний state.

## Видалення ресурсів

Перед повним видаленням перенесіть актуальний state із S3 до локального бекенду за допомогою `terraform init -migrate-state` після тимчасового вимкнення `backend.tf`. Перевірте локальний state командою `terraform state list`.

Після успішної міграції очистьте виділений для цього завдання S3-бакет, включно з усіма версіями об'єктів і маркерами видалення. Перевірте план через `terraform plan -destroy`, а потім виконайте `terraform destroy`. NAT Gateway нараховує плату, доки його не видалено.