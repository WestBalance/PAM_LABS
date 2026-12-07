"""Собственные HTTP-проверки. Это НЕ официальный набор conformance из kit-а."""
import base64
import json
import http.client
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import unittest
import urllib.error
import urllib.parse
import urllib.request
import uuid


class BackendTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        cls.root = Path(cls.temp.name)
        shutil.copytree(Path(__file__).resolve().parents[1] / 'app', cls.root / 'app',
                        ignore=shutil.ignore_patterns('__pycache__'))
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', 0))
            cls.port = sock.getsockname()[1]
        cls.base = 'http://127.0.0.1:%d' % cls.port
        cls.secret = 'integration-test-secret'
        cls.start_server()

    @classmethod
    def start_server(cls):
        cls.log = open(cls.root / 'server-test.log', 'a')
        env = dict(os.environ, PORT=str(cls.port), JWT_SECRET=cls.secret)
        cls.process = subprocess.Popen([sys.executable, '-m', 'app.main'], cwd=cls.root,
                                       env=env, stdout=cls.log, stderr=cls.log)
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            try:
                if urllib.request.urlopen(cls.base + '/health', timeout=1).status == 200:
                    return
            except (urllib.error.URLError, TimeoutError):
                pass
            time.sleep(0.05)
        raise RuntimeError((cls.root / 'server-test.log').read_text())

    @classmethod
    def stop_server(cls):
        cls.process.terminate()
        cls.process.wait(timeout=10)
        cls.log.close()

    @classmethod
    def tearDownClass(cls):
        cls.stop_server()
        cls.temp.cleanup()

    def request(self, method, path, body=None, token=None, headers=None):
        h = dict(headers or {})
        if token:
            h['Authorization'] = 'Bearer ' + token
        if body is not None and not isinstance(body, bytes):
            body = json.dumps(body).encode()
            h['Content-Type'] = 'application/json'
        req = urllib.request.Request(self.base + path, data=body, headers=h, method=method)
        try:
            response = urllib.request.urlopen(req, timeout=10)
        except urllib.error.HTTPError as exc:
            response = exc
        raw = response.read()
        data = json.loads(raw) if raw and 'application/json' in response.headers.get('Content-Type', '') else raw
        return response.status, data, response.headers

    def account(self):
        body = {'email': uuid.uuid4().hex + '@test.md', 'password': 'parola123', 'name': 'Анна Тест'}
        status, data, _ = self.request('POST', '/auth/register', body)
        self.assertEqual(status, 201)
        return data['token'], body

    def clothing(self, token, **extra):
        body = dict(name='Белая рубашка', category='Верх', color='Белый', season='Лето',
                    style='Повседневный', minTemperature=15, maxTemperature=30,
                    colorArgb=0xFFFFFFFF, imageUrl=None)
        body.update(extra)
        status, item, _ = self.request('POST', '/clothes', body, token)
        self.assertEqual(status, 201, item)
        return item

    def test_01_health_auth_errors_and_login(self):
        self.assertEqual(self.request('GET', '/health')[:2], (200, {'status': 'ok'}))
        for path in ['/notes', '/clothes', '/outfits', '/profile', '/me']:
            status, body, _ = self.request('GET', path)
            self.assertEqual(status, 401)
            self.assertEqual(body['error']['code'], 'UNAUTHORIZED')
        token, account = self.account()
        self.assertEqual(self.request('POST', '/auth/register', account)[0], 409)
        self.assertEqual(self.request('POST', '/auth/login', dict(account, password='wrong'))[0], 401)
        self.assertEqual(self.request('POST', '/auth/login', account)[0], 200)
        self.assertEqual(self.request('GET', '/me', token=token)[1]['email'], account['email'])
        self.assertEqual(self.request('GET', '/profile', token=token)[1]['name'], account['name'])

    def test_02_original_notes_contract(self):
        token, _ = self.account()
        self.assertEqual(self.request('POST', '/notes', {}, token)[0], 400)
        status, note, _ = self.request('POST', '/notes', {'title': 'Покупки', 'content': 'Молоко'}, token)
        self.assertEqual(status, 201)
        self.assertIsInstance(note['id'], int)
        self.assertIn('createdAt', note)
        query = urllib.parse.urlencode({'search': 'Покуп'})
        page = self.request('GET', '/notes?' + query, token=token)[1]
        self.assertEqual((page['page'], page['limit'], page['total']), (1, 20, 1))
        self.assertEqual(len(page['items']), 1)
        self.assertEqual(self.request('PUT', '/notes/' + str(note['id']), {'title': 'Новый', 'content': ''}, token)[0], 200)
        other, _ = self.account()
        self.assertEqual(self.request('GET', '/notes/' + str(note['id']), token=other)[0], 404)
        self.assertEqual(self.request('DELETE', '/notes/' + str(note['id']), token=token)[:2], (204, b''))
        self.assertEqual(self.request('GET', '/notes/' + str(note['id']), token=token)[0], 404)

    def test_03_clothes_crud_and_validation(self):
        token, _ = self.account()
        item = self.clothing(token)
        path = '/clothes/' + str(item['id'])
        self.assertEqual(self.request('GET', path, token=token)[1]['name'], item['name'])
        changed = dict(item, name='Льняная рубашка')
        self.assertEqual(self.request('PUT', path, changed, token)[1]['name'], changed['name'])
        for patch in [dict(category='Unknown'), dict(minTemperature=40, maxTemperature=10),
                      dict(colorArgb=True), dict(minTemperature='warm'), dict(imageUrl='/files/999999')]:
            self.assertEqual(self.request('PUT', path, dict(item, **patch), token)[0], 400)
        self.assertEqual(self.request('DELETE', path, token=token)[:2], (204, b''))
        self.assertEqual(self.request('DELETE', path, token=token)[0], 404)
        self.assertEqual(self.request('GET', '/clothes/not-an-id', token=token)[0], 404)

    def test_04_clothes_pagination_and_unicode_search(self):
        token, _ = self.account()
        for number in range(25):
            self.clothing(token, name='Рубашка %02d' % number)
        first = self.request('GET', '/clothes?page=1&limit=20', token=token)[1]
        second = self.request('GET', '/clothes?page=2&limit=20', token=token)[1]
        self.assertEqual((first['total'], len(first['items']), len(second['items'])), (25, 20, 5))
        self.assertFalse({x['id'] for x in first['items']} & {x['id'] for x in second['items']})
        q = urllib.parse.urlencode({'search': 'РУБАШКА 24'})
        found = self.request('GET', '/clothes?' + q, token=token)[1]
        self.assertEqual(found['total'], 1)

    def test_05_cross_user_objects_are_404(self):
        owner, _ = self.account()
        stranger, _ = self.account()
        item = self.clothing(owner)
        path = '/clothes/' + str(item['id'])
        for method in ['GET', 'PUT', 'DELETE']:
            self.assertEqual(self.request(method, path, item if method == 'PUT' else None, stranger)[0], 404)
        self.assertEqual(self.request('GET', '/clothes', token=stranger)[1]['total'], 0)
        body = dict(name='Чужая вещь', occasion='Работа', season='Лето', weather='24 °C', itemIds=[item['id']])
        self.assertEqual(self.request('POST', '/outfits', body, stranger)[0], 400)

    def test_06_outfits_relations_update_and_delete(self):
        token, _ = self.account()
        top = self.clothing(token)
        shoes = self.clothing(token, name='Белые кеды', category='Обувь')
        body = dict(name='Летний образ', occasion='Прогулка', season='Лето', weather='24 °C', itemIds=[top['id'], shoes['id']])
        status, outfit, _ = self.request('POST', '/outfits', body, token)
        self.assertEqual(status, 201)
        path = '/outfits/' + str(outfit['id'])
        self.assertEqual(len(outfit['items']), 2)
        self.request('PUT', '/clothes/' + str(top['id']), dict(top, name='Обновлённая рубашка'), token)
        fresh = self.request('GET', path, token=token)[1]
        self.assertIn('Обновлённая рубашка', [x['name'] for x in fresh['items']])
        self.assertEqual(self.request('PUT', path, dict(body, name='Изменённый образ'), token)[0], 200)
        stranger, _ = self.account()
        for method in ['GET', 'PUT', 'DELETE']:
            self.assertEqual(self.request(method, path, body if method == 'PUT' else None, stranger)[0], 404)
        self.request('DELETE', '/clothes/' + str(top['id']), token=token)
        self.assertEqual(len(self.request('GET', path, token=token)[1]['items']), 1)
        self.assertEqual(self.request('DELETE', path, token=token)[:2], (204, b''))

    def test_07_files_contract_and_photo_reference(self):
        token, _ = self.account()
        image = base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=')
        boundary = 'test-boundary'
        body = (b'--test-boundary\r\nContent-Disposition: form-data; name="file"; filename="photo.png"\r\n'
                b'Content-Type: image/png\r\n\r\n' + image + b'\r\n--test-boundary--\r\n')
        status, uploaded, _ = self.request('POST', '/files', body, token,
                                          {'Content-Type': 'multipart/form-data; boundary=' + boundary})
        self.assertEqual(status, 201)
        status, raw, headers = self.request('GET', uploaded['url'])
        self.assertEqual((status, raw), (200, image))
        self.assertEqual(headers['Content-Type'], 'image/png')
        self.assertEqual(headers['Content-Disposition'], 'attachment')
        self.assertIn('sandbox', headers['Content-Security-Policy'])
        item = self.clothing(token, imageUrl=uploaded['url'])
        self.assertEqual(item['imageUrl'], uploaded['url'])
        stranger, _ = self.account()
        bad = dict(item, imageUrl=uploaded['url'])
        self.assertEqual(self.request('POST', '/clothes', bad, stranger)[0], 400)
        self.assertEqual(self.request('POST', '/files', b'broken', token,
          {'Content-Type': 'multipart/form-data; boundary=missing'})[0], 400)
        # Сервер отклоняет большой Content-Length до чтения тела. Отправляем
        # заголовки отдельно: urllib при раннем ответе получает BrokenPipe,
        # хотя сервер уже корректно вернул 400.
        connection = http.client.HTTPConnection('127.0.0.1', self.port, timeout=5)
        connection.putrequest('POST', '/files')
        connection.putheader('Authorization', 'Bearer ' + token)
        connection.putheader('Content-Type', 'multipart/form-data; boundary=test')
        connection.putheader('Content-Length', str(5 * 1024 * 1024 + 1))
        connection.endheaders()
        response = connection.getresponse()
        self.assertEqual(response.status, 400)
        self.assertEqual(json.loads(response.read())['error']['code'], 'VALIDATION_ERROR')
        connection.close()

    def test_08_restart_keeps_database_and_token(self):
        token, _ = self.account()
        item = self.clothing(token)
        self.stop_server()
        self.start_server()
        self.assertEqual(self.request('GET', '/clothes/' + str(item['id']), token=token)[0], 200)

    def test_09_changed_jwt_secret_invalidates_token(self):
        token, _ = self.account()
        self.stop_server()
        self.__class__.secret = 'changed-integration-secret'
        self.start_server()
        self.assertEqual(self.request('GET', '/clothes', token=token)[0], 401)


if __name__ == '__main__':
    unittest.main(verbosity=2)
