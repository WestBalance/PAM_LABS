# Backend StyleMatch — Python / FastAPI

Основа — предоставленный учебный Python-порт. `auth.py`, `notes.py`, `files.py`
и стандартные конверты ошибок сохранены. Добавлены `clothes.py`, `outfits.py`,
`profile.py` и таблицы темы. Это локальная лабораторная конфигурация.

## Windows PowerShell

Из папки проекта:

```powershell
cd server
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m app.main
```

Python >= 3.9. Активация venv не нужна. После установки зависимостей для
следующих запусков достаточно последней команды. Остановка — Ctrl+C.

Сервер слушает `0.0.0.0:8080`. Проверка с ноутбука:

```powershell
curl.exe http://localhost:8080/health
```

Ожидается `{"status":"ok"}`. База `server/app.db` и `server/uploads/` создаются
автоматически и не входят в Git. Не удаляйте их, если хотите сохранить данные.
Переменные: `PORT` (8080), `JWT_SECRET` (значение по умолчанию из шаблона).

Linux/macOS: `python3 -m venv .venv`, `.venv/bin/python -m pip install -r requirements.txt`,
затем `.venv/bin/python -m app.main` из `server/`.

## Маршруты

Базовые маршруты шаблона:

- `GET /health`;
- `POST /auth/register`, `POST /auth/login`, `GET /me`;
- `GET/POST /notes`, `GET/PUT/DELETE /notes/{id}`;
- `POST /files` — multipart, поле `file`, максимум 5 МиБ;
- `GET /files/{id}` — публичная выдача байтов, как в исходном шаблоне.

Добавлены для StyleMatch:

- `GET/POST /clothes`, `GET/PUT/DELETE /clothes/{id}`;
- `GET/POST /outfits`, `GET/PUT/DELETE /outfits/{id}`;
- `GET /profile` — имя и e-mail настоящего аккаунта, дополнительные поля профиля.

Все данные темы принадлежат текущему пользователю. Нужен заголовок
`Authorization: Bearer <token>`. Чужие объекты, как отсутствующие, дают 404.
Списки: `?page=1&limit=20&search=...`, ответ `{items,page,limit,total}`.
Создание — 201, изменение — 200, удаление — 204 БЕЗ JSON-тела.

JSON вещи (id и createdAt назначает сервер):

```json
{
  "name": "Льняная рубашка", "category": "Верх", "color": "Белый",
  "season": "Лето", "style": "Повседневный",
  "minTemperature": 18, "maxTemperature": 30,
  "colorArgb": 4294967295, "imageUrl": null
}
```

`imageUrl` — относительный путь `/files/7`, полученный после загрузки.
Вещь может ссылаться только на файл этого пользователя.

JSON образа:

```json
{
  "name": "Летняя прогулка", "occasion": "Прогулка", "season": "Лето",
  "weather": "24 °C", "itemIds": [1, 2, 3]
}
```

В ответе `items` содержит актуальные объекты вещей. Связи хранятся в
`outfit_items`; после изменения вещи обновляется её состав, после удаления
вещи её связь с образом удаляется. Транзакция защищает целостность записи.

## Проверки

Из корня Flutter-проекта:

```powershell
.\server\.venv\Scripts\python.exe -m unittest discover -s server/tests -v
```

Набор сам поднимает сервер на свободном локальном порту, использует временную
базу и останавливает процесс. Пользовательская `server/app.db` не меняется.
Проверяются auth, notes, CRUD темы, права, поиск/пагинация 25 вещей, multipart,
лимит файлов, перезапуск с сохранением данных и смена JWT_SECRET.
Фактический результат в рабочей среде: **9 тестов, OK**.

Это собственные интеграционные проверки, не официальный conformance.
В предоставленных `python.zip` и `dart.zip` нет `openapi.yaml` и `conformance/`.
Официальные 37 проверок не запускались; при получении kit-а их нужно
выполнить отдельно по инструкции L5 с Dart SDK.

## 25 записей для защиты

Сначала зарегистрируйтесь в приложении. Затем из `server/`:

```powershell
.\.venv\Scripts\python.exe tools/seed_demo.py --email YOUR_EMAIL
```

Пароль вводится скрыто и нигде не сохраняется. Скрипт добавляет 25 вещей
через настоящий API в ваш аккаунт; каждый повтор добавляет ещё 25.
Это ручной инструмент демонстрации, не seed при регистрации и не mock в UI.

## Curl-сессия (Git Bash)

```bash
curl -i http://localhost:8080/clothes
# 401 без token

curl -X POST http://localhost:8080/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"anna@example.com","password":"parola123","name":"Анна"}'
# 201; скопировать token в переменную lab_token своего терминала

curl -X POST http://localhost:8080/clothes \
  -H "Authorization: Bearer $lab_token" \
  -H 'Content-Type: application/json' \
  -d '{"name":"Льняная рубашка","category":"Верх","color":"Белый","season":"Лето","style":"Повседневный","minTemperature":18,"maxTemperature":30,"colorArgb":4294967295,"imageUrl":null}'

curl -G http://localhost:8080/clothes \
  -H "Authorization: Bearer $lab_token" --data-urlencode 'search=рубашка'
```

## Проверка 401 со сменой секрета

Остановите сервер, затем в PowerShell:

```powershell
$env:JWT_SECRET = "another-lab-secret"
.\.venv\Scripts\python.exe -m app.main
```

В приложении нажмите обновление: старый token получит 401, будет удалён из
prefs, откроется login. Войдите снова — сервер выдаст новый token.
