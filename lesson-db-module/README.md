# Terraform-модуль для Amazon RDS та Aurora

**Vasyl Kutsar · Гілка `lesson-db-module`**

Модуль [`modules/rds`](modules/rds) розгортає PostgreSQL або MySQL у приватних підмережах AWS. Змінна `engine` задає рушій, а `use_aurora` визначає, чи створити окремий інстанс RDS, чи кластер Aurora з одним інстансом для запису (Writer). За замовчуванням модуль обирає RDS PostgreSQL.

**Результат локальної перевірки** — обидві конфігурації пройшли `terraform validate`. Усі 6 тестів пройшли з імітацією провайдера AWS. Реальне розгортання в AWS у межах цієї перевірки не виконувалося.

[Перевірка](#local) · [Архітектура](#architecture) · [Приклад модуля](#example) · [Чотири сценарії](#modes) · [Змінні](#inputs) · [Вихідні дані](#outputs) · [Розгортання](#deploy) · [Видалення](#cleanup)

<a id="local"></a>

## 1. Локальна перевірка без ресурсів AWS

Потрібні Terraform `>= 1.10.0` і доступ до Terraform Registry для першого завантаження провайдера. Проєкт використовує `hashicorp/aws ~> 6.0`. Під час перевірки встановлено версію `6.75.0`. Обидва файли `.terraform.lock.hcl` зберігаються в Git.

Усі команди в цьому README виконуються з кореня репозиторію `linux-devops-homework`. Для перевірки достатньо виконати цей блок.

```bash
terraform -chdir=lesson-db-module fmt -check -recursive &&
terraform -chdir=lesson-db-module/bootstrap init -backend=false &&
terraform -chdir=lesson-db-module/bootstrap validate &&
terraform -chdir=lesson-db-module init -backend=false &&
terraform -chdir=lesson-db-module validate &&
terraform -chdir=lesson-db-module test
```

Прапорець `-backend=false` пропускає підключення до S3. У [тестах](tests/rds.tftest.hcl) кожен сценарій використовує `command = plan` і `mock_provider "aws"`. Після додавання нових блоків `run` із власним `module` слід повторити `init -backend=false` в основному каталозі.

| Сценарій | Що перевіряє |
|---|---|
| `rds_postgres` | Один інстанс RDS, відсутність Aurora, рушій PostgreSQL і порт 5432 |
| `rds_mysql` | Один інстанс RDS, відсутність Aurora, рушій MySQL і порт 3306 |
| `aurora_postgres` | Кластер, один Writer, відсутність окремого RDS, рушій і порт 5432 |
| `aurora_mysql` | Кластер, один Writer, відсутність окремого RDS, рушій і порт 3306 |
| `rds_security` | Закритий публічний доступ, шифрування, керування паролем, захист від видалення, резервні копії та вхідне правило для групи клієнта |
| `postgres_parameters` | Значення `150`, `ddl` та `8192` у локальній мапі параметрів PostgreSQL |

```text
Success! 6 passed, 0 failed.
```

Ці тести перевіряють логіку модуля. Доступність класу інстансу для вибраної версії рушія в регіоні, права IAM і фактичне підключення до БД потребують окремої перевірки в AWS.

<a id="architecture"></a>

## 2. Архітектура

```mermaid
flowchart TD
    V["VPC"] --> A["Приватна підмережа в зоні A"]
    V --> B["Приватна підмережа в зоні B"]
    A --> S["DB Subnet Group"]
    B --> S
    C["Дозволені групи клієнтів"] --> G["Security Group бази даних"]
    S --> M{"use_aurora"}
    G --> M
    M -->|false| R["Інстанс RDS"]
    M -->|true| K["Кластер Aurora"]
    K --> W["Один Writer"]
    P["DB Parameter Group"] --> R
    P --> W
    R --> X["AWS Secrets Manager"]
    K --> X
```

Схема показує зв’язки ресурсів і вибір режиму Terraform. За замовчуванням список дозволених груп порожній, тому вхідних правил для клієнтів немає. Щоб застосунок міг підключитися, йому потрібен мережевий маршрут до приватних підмереж і дозволена група безпеки. Модуль відкриває для неї лише TCP-порт вибраного рушія.

| Шлях | Призначення |
|---|---|
| [main.tf](main.tf), [variables.tf](variables.tf), [outputs.tf](outputs.tf) | Налаштування провайдера, виклик модулів VPC і RDS та результати |
| [backend.tf](backend.tf) | Стан основної конфігурації у S3, шифрування й блокування |
| [bootstrap/main.tf](bootstrap/main.tf) | Окрема конфігурація з локальним станом для створення сховища |
| [modules/s3-backend](modules/s3-backend) | Бакет із версіонуванням і блокуванням публічного доступу, таблиця DynamoDB |
| [modules/vpc](modules/vpc) | VPC із підтримкою DNS та приватними підмережами без публічних IP |
| [shared.tf](modules/rds/shared.tf) | Вибір версії, порту й класу, групи підмереж, безпеки та параметрів |
| [rds.tf](modules/rds/rds.tf) | Окремий інстанс RDS із зашифрованим диском gp3 |
| [aurora.tf](modules/rds/aurora.tf) | Кластер Aurora із зашифрованим сховищем та одним Writer |

<a id="example"></a>

## 3. Приклад використання модуля

Це самодостатній приклад виклику модулів для каталогу з підкаталогом `modules/` і налаштованим провайдером AWS у `eu-central-1`. У [main.tf](main.tf) ці виклики вже є. Для зміни налаштувань у готовому проєкті достатньо файлу `terraform.tfvars`.

```hcl
module "vpc" {
  source             = "./modules/vpc"
  vpc_name           = "lesson-db-vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  private_subnets    = ["10.0.1.0/24", "10.0.2.0/24"]
  availability_zones = ["eu-central-1a", "eu-central-1b"]
}

module "rds" {
  source = "./modules/rds"

  identifier     = "lesson-db"
  use_aurora     = false
  engine         = "postgres"
  engine_version = null
  instance_class = "db.t4g.micro"
  multi_az       = false

  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.private_subnet_ids
  allowed_security_group_ids = []

  db_name           = "appdb"
  master_username   = "dbadmin"
  allocated_storage = 20
  max_connections   = 100

  postgres_parameters = {
    log_statement = "none"
    work_mem      = 4096
  }

  deletion_protection       = true
  final_snapshot_identifier = null
}
```

Для наявної VPC передайте її ID та ID приватних підмереж безпосередньо в `module "rds"`. Приклад виразу для доступу застосунку в тій самій VPC — `allowed_security_group_ids = [aws_security_group.app.id]`, якщо група `app` уже описана в конфігурації.

<a id="modes"></a>

## 4. Чотири сценарії

У `lesson-db-module/terraform.tfvars` задайте значення з **одного** рядка. Якщо `instance_class = null`, модуль вибере клас із таблиці.

| Режим | `engine` | `use_aurora` | Рушій AWS | Порт | Типовий клас | Сімейство параметрів |
|---|---|---|---|---:|---|---|
| RDS PostgreSQL | `"postgres"` | `false` | `postgres` | 5432 | `db.t4g.micro` | `postgres16` |
| RDS MySQL | `"mysql"` | `false` | `mysql` | 3306 | `db.t4g.micro` | `mysql8.4` |
| Aurora PostgreSQL | `"postgres"` | `true` | `aurora-postgresql` | 5432 | `db.t4g.medium` | `aurora-postgresql16` |
| Aurora MySQL | `"mysql"` | `true` | `aurora-mysql` | 3306 | `db.t4g.medium` | `aurora-mysql8.0` |

Наприклад, щоб вибрати Aurora MySQL і явно вказати клас інстансу, збережіть у `terraform.tfvars` такий блок.

```hcl
engine         = "mysql"
use_aurora     = true
instance_class = "db.t4g.medium"
engine_version = null
```

Якщо `engine_version = null`, джерело даних `aws_rds_engine_version.selected` шукає найновішу доступну версію в заданому сімействі. Для фіксованої версії вкажіть точний рядок версії, доступної в регіоні. Тоді фільтр типового сімейства вимикається. Під час наступного планування автоматично вибрана версія може змінитися.

> **Важливо.** Зміна `use_aurora` перемикає набори ресурсів. Terraform не переносить дані між ними. Зміна рушія також може призвести до заміни БД. Для наявних даних спершу підготуйте резервну копію і план міграції, потім перевірте дії у `terraform plan`.

<a id="inputs"></a>

## 5. Вхідні змінні

### Модуль RDS

У [modules/rds/variables.tf](modules/rds/variables.tf) описано 16 змінних. Коренева конфігурація передає 14 однойменних значень із [variables.tf](variables.tf). Ще два, `vpc_id` та `subnet_ids`, отримує від модуля VPC.

| Змінна | Тип | За замовчуванням | Призначення та умови |
|---|---|---|---|
| `identifier` | `string` | `"lesson-db"` | Ідентифікатор БД до 50 символів. Починається з малої латинської літери. Дозволені малі літери, цифри та дефіси, крім подвійного чи кінцевого дефіса. |
| `use_aurora` | `bool` | `false` | `true` створює кластер Aurora та один Writer. |
| `engine` | `string` | `"postgres"` | Приймає `postgres` або `mysql` для обох режимів. |
| `engine_version` | `string` | `null` | Версія рушія. Значення `null` вмикає автоматичний вибір. |
| `instance_class` | `string` | `null` | Клас інстансу у форматі `db.t4g.micro`. Типовий клас залежить від режиму. |
| `multi_az` | `bool` | `false` | Режим Multi-AZ для звичайного RDS. В Aurora додаткові репліки не створюються. |
| `vpc_id` | `string` | обов’язкова | ID VPC, у якій створюється група безпеки БД. |
| `subnet_ids` | `list(string)` | обов’язкова | Щонайменше два унікальні ID приватних підмереж. Потрібні принаймні дві зони доступності. |
| `allowed_security_group_ids` | `list(string)` | `[]` | ID груп безпеки клієнтів. Для кожної групи додається вхідне правило TCP. |
| `db_name` | `string` | `"appdb"` | Ім’я початкової БД, від 1 до 63 малих латинських літер і цифр. Перший символ — літера. |
| `master_username` | `string` | `"dbadmin"` | Ім’я адміністратора, від 1 до 16 малих латинських літер і цифр. Перший символ — літера. |
| `allocated_storage` | `number` | `20` | Ціле число від 20 GiB для диска gp3 звичайного RDS. |
| `max_connections` | `number` | `100` | Додатне ціле число одночасних з’єднань. Зміна для PostgreSQL застосовується після перезавантаження. |
| `postgres_parameters` | `object` | `{}` | Додаткові параметри PostgreSQL, описані нижче. Для MySQL до групи надходить лише `max_connections`. |
| `deletion_protection` | `bool` | `true` | Захищає інстанс RDS або кластер Aurora від видалення. |
| `final_snapshot_identifier` | `string` | `null` | Унікальне ім’я фінального знімка. За значення `null` модуль пропускає фінальний знімок. |

Обидва поля об’єкта `postgres_parameters` необов’язкові.

| Поле | Тип | За замовчуванням | Допустимі значення |
|---|---|---|---|
| `log_statement` | `string` | `"none"` | `none`, `ddl`, `mod`, `all` |
| `work_mem` | `number` | `4096` | Ціле число від 64 KiB |

### Регіон і мережа

Ці шість змінних разом із 14 параметрами БД утворюють 20 входів кореневої конфігурації. Останні чотири також є входами [модуля VPC](modules/vpc/variables.tf).

| Змінна | Тип | За замовчуванням | Призначення |
|---|---|---|---|
| `aws_region` | `string` | `"eu-central-1"` | Регіон провайдера AWS для VPC та БД. |
| `environment` | `string` | `"dev"` | Значення тегу `Environment`. |
| `vpc_name` | `string` | `"lesson-db-vpc"` | Назва VPC і префікс назв підмереж. |
| `vpc_cidr_block` | `string` | `"10.0.0.0/16"` | Діапазон IPv4 для VPC. |
| `private_subnets` | `list(string)` | `["10.0.1.0/24", "10.0.2.0/24"]` | Неперетинні діапазони підмереж усередині VPC. |
| `availability_zones` | `list(string)` | `["eu-central-1a", "eu-central-1b"]` | По одній зоні на кожну підмережу за індексом. Потрібні щонайменше дві різні зони. |

Після зміни регіону БД також оновіть зони доступності. Регіон бакета для зберігання стану налаштовується окремо.

### Bootstrap і модуль S3

| Змінна bootstrap | Тип | За замовчуванням | Використання |
|---|---|---|---|
| `aws_region` | `string` | `"eu-central-1"` | Регіон бакета та таблиці. |
| `state_bucket_name` | `string` | обов’язкова | Унікальне ім’я бакета. Передається як `bucket_name` у `modules/s3-backend`. |
| `lock_table_name` | `string` | `"lesson-db-terraform-locks"` | Назва таблиці блокувань. Передається як `table_name` у `modules/s3-backend`. |

Обидва входи [модуля S3](modules/s3-backend/variables.tf) обов’язкові й мають тип `string`. Bootstrap повертає `state_bucket_url` із виходу `bucket_url` та `dynamodb_table_name` з однойменного виходу.

<a id="outputs"></a>

## 6. Вихідні дані

| Вихід основної конфігурації | Джерело | Значення |
|---|---|---|
| `vpc_id` | `module.vpc.vpc_id` | ID мережі |
| `private_subnet_ids` | `module.vpc.private_subnet_ids` | ID приватних підмереж |
| `db_address` | `module.rds.address` | DNS-ім’я інстансу RDS або адреса кластера Aurora для запису, без порту |
| `db_port` | `module.rds.port` | Порт підключення |
| `db_name` | `module.rds.db_name` | Початкова база даних |
| `db_engine` | `module.rds.engine` | Назва рушія в AWS |
| `db_engine_version` | `module.rds.engine_version` | Версія, яку вибрало джерело даних Terraform |
| `db_instance_class` | `module.rds.instance_class` | Вибраний клас інстансу |
| `db_security_group_id` | `module.rds.security_group_id` | ID групи безпеки бази |
| `db_subnet_group_name` | `module.rds.subnet_group_name` | Назва групи підмереж |
| `db_parameter_group_name` | `module.rds.parameter_group_name` | Назва групи параметрів інстансу |
| `db_master_user_secret_arn` | `module.rds.master_user_secret_arn` | Ідентифікатор секрету в AWS Secrets Manager |

RDS керує паролем адміністратора через `manage_master_user_password = true`. Вихід містить лише ARN секрету. Для читання значення секрету потрібні окремі права.

<a id="deploy"></a>

## 7. Розгортання в AWS за потреби

> **Витрати.** Команди `apply` створюють платні ресурси. Для запуску шести тестів розгортання не потрібне.

### 7.1. Підготовка сховища стану

Потрібні AWS CLI, налаштований профіль із відповідними правами та `uuidgen`. Замініть `admin-tf` назвою свого профілю. Перед створенням ресурсів перевірте ID облікового запису й роль.

```bash
export AWS_PROFILE=admin-tf
export AWS_REGION=eu-central-1
aws sts get-caller-identity --no-cli-pager
```

Для першого розгортання створіть файл із назвою бакета. Команда не перезаписує наявний файл. Для повторного запуску збережіть попереднє ім’я.

```bash
if [ ! -e lesson-db-module/bootstrap/terraform.tfvars ]; then
  printf 'state_bucket_name = "lesson-db-tfstate-%s"\n' \
    "$(uuidgen | tr '[:upper:]' '[:lower:]')" \
    > lesson-db-module/bootstrap/terraform.tfvars
fi

terraform -chdir=lesson-db-module/bootstrap init &&
terraform -chdir=lesson-db-module/bootstrap plan -out=bootstrap.tfplan
```

Для нового середовища очікуються бакет, версіонування, блокування публічного доступу та таблиця DynamoDB. Перегляньте план перед застосуванням. Збережений план застосовується без додаткового запиту підтвердження.

```bash
terraform -chdir=lesson-db-module/bootstrap apply bootstrap.tfplan
```

Стан bootstrap зберігається локально у `bootstrap/terraform.tfstate`. Збережіть його захищену копію до завершення роботи. Файли стану, змінних і планів виключені з Git.

### 7.2. Підключення основної конфігурації

[backend.tf](backend.tf) задає ключ `lesson-db-module/terraform.tfstate`, шифрування і блокування. Назву бакета передаємо через `-backend-config`. Вихід `state_bucket_url` має префікс `s3://`, який потрібно прибрати.

```bash
STATE_URI=$(terraform -chdir=lesson-db-module/bootstrap output -raw state_bucket_url) &&
LOCK_TABLE=$(terraform -chdir=lesson-db-module/bootstrap output -raw dynamodb_table_name) &&
terraform -chdir=lesson-db-module init -reconfigure \
  -backend-config="bucket=${STATE_URI#s3://}" \
  -backend-config="dynamodb_table=$LOCK_TABLE"
```

Цей приклад призначений для нового середовища після локальної перевірки. Якщо стан уже містить ресурси, спершу перевірте його розташування та зробіть резервну копію. Прапорець `-reconfigure` не переносить стан. Якщо бакет створено в іншому регіоні, передайте його регіон через `-backend-config="region=..."`.

Для завдання використано таблицю DynamoDB із рядковим ключем `LockID` та блокування S3 через `use_lockfile = true`. HashiCorp позначив `dynamodb_table` як застарілий параметр, тому під час ініціалізації можливе попередження. [Документація S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3#state-locking) описує одночасне використання обох механізмів під час переходу.

### 7.3. Створення та перевірка БД

Виберіть один сценарій із розділу 4 або залиште типові значення для RDS PostgreSQL.

```bash
terraform -chdir=lesson-db-module plan -out=db.tfplan
```

Перевірте рушій, версію, клас, правила доступу й перелік ресурсів. Для RDS має бути один `aws_db_instance`. Для Aurora очікуються `aws_rds_cluster` та `aws_rds_cluster_instance.writer`. Після перевірки застосуйте збережений план.

```bash
terraform -chdir=lesson-db-module apply db.tfplan &&
terraform -chdir=lesson-db-module output
```

Адреса та порт доступні окремо.

```bash
terraform -chdir=lesson-db-module output -raw db_address
terraform -chdir=lesson-db-module output db_port
```

<a id="cleanup"></a>

## 8. Видалення ресурсів

Якщо виконувалися лише локальні тести з розділу 1, видаляти ресурси в AWS не потрібно. Після реального розгортання спочатку видаліть основну інфраструктуру, потім сховище стану.

### 8.1. База даних і VPC

1. Перевірте обліковий запис, регіон і стан командою `terraform -chdir=lesson-db-module state list`.
2. У `lesson-db-module/terraform.tfvars` задайте `deletion_protection = false`. Збережіть решту налаштувань розгорнутого середовища.
3. Якщо дані потрібні, задайте унікальне ім’я `final_snapshot_identifier` і перевірте резервну копію. За типового значення `null` фінального знімка не буде. Для RDS конфігурація також вмикає видалення автоматичних резервних копій. Збережений знімок може спричиняти подальші витрати.
4. Застосуйте зміну захисту окремо. Перевірте, що план не передбачає заміни БД чи інших небажаних змін.

```bash
terraform -chdir=lesson-db-module apply
```

Після успішного оновлення перегляньте план видалення основної інфраструктури.

```bash
terraform -chdir=lesson-db-module plan -destroy -out=destroy-db.tfplan
```

Якщо перелік ресурсів правильний, застосуйте план і перевірте, що список стану порожній.

```bash
terraform -chdir=lesson-db-module apply destroy-db.tfplan &&
terraform -chdir=lesson-db-module state list
```

### 8.2. Бакет S3 і таблиця DynamoDB

Виконуйте цей крок лише для окремого навчального бакета, якщо жодна конфігурація більше його не використовує та історія стану вже не потрібна.

```bash
terraform -chdir=lesson-db-module/bootstrap output -raw state_bucket_url
```

Звірте ім’я з бакетом у консолі S3. Після збереження потрібних резервних копій скористайтеся дією **Empty** для цього бакета. Вона безповоротно видаляє всі версії об’єктів і маркери видалення. Звичайне видалення поточної версії не очищає історію. Див. [інструкцію AWS для версіонованого бакета](https://docs.aws.amazon.com/AmazonS3/latest/userguide/empty-bucket.html).

```bash
terraform -chdir=lesson-db-module/bootstrap plan -destroy -out=destroy-backend.tfplan
```

Перевірте, що план стосується лише чотирьох ресурсів bootstrap. Після перевірки застосуйте його.

```bash
terraform -chdir=lesson-db-module/bootstrap apply destroy-backend.tfplan &&
terraform -chdir=lesson-db-module/bootstrap state list
```

На завершення перевірте в AWS, чи залишилися створені для цього завдання знімки БД. Зберігайте лише ті, які потрібні для відновлення.
