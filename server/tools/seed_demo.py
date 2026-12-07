"""Ручное заполнение своего аккаунта 25 вещами для демонстрации пагинации."""
import argparse
import getpass
import json
import urllib.error
import urllib.request


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--base-url', default='http://localhost:8080')
    parser.add_argument('--email', required=True)
    args = parser.parse_args()
    password = getpass.getpass('Пароль существующего аккаунта: ')

    def request(path, body, token=None):
        headers = {'Content-Type': 'application/json'}
        if token:
            headers['Authorization'] = 'Bearer ' + token
        req = urllib.request.Request(args.base_url.rstrip('/') + path,
            data=json.dumps(body).encode(), headers=headers, method='POST')
        try:
            with urllib.request.urlopen(req, timeout=10) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            raise SystemExit('Сервер вернул HTTP %d: %s' % (error.code, error.read().decode()))
        except urllib.error.URLError:
            raise SystemExit('Не удалось подключиться к серверу')

    auth = request('/auth/login', {'email': args.email, 'password': password})
    examples = [
        ('Хлопковая футболка', 'Верх', 'Белый'),
        ('Прямые джинсы', 'Низ', 'Индиго'),
        ('Текстильные кеды', 'Обувь', 'Белый'),
        ('Льняная рубашка', 'Верх', 'Молочный'),
        ('Брюки чинос', 'Низ', 'Бежевый'),
        ('Кожаные лоферы', 'Обувь', 'Коричневый'),
        ('Летнее платье', 'Платье', 'Белый'),
        ('Хлопковый лонгслив', 'Верх', 'Серый'),
    ]
    for i in range(25):
        name, category, color = examples[i % len(examples)]
        request('/clothes', dict(name='%s · вариант %02d' % (name, i + 1),
            category=category, color=color, season='Всесезонный', style='Повседневный',
            minTemperature=15, maxTemperature=30, colorArgb=None, imageUrl=None), auth['token'])
    print('Добавлены 25 вещей. Обновите гардероб в приложении.')


if __name__ == '__main__':
    main()
