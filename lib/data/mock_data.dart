import 'clothing_item.dart';
import 'outfit.dart';
import 'user_profile.dart';

const mockClothes = [
  ClothingItem(1, 'Льняная рубашка свободного кроя', 'Верх', 'Молочный', 'Лето', 'Повседневный', minTemperature: 18, maxTemperature: 32),
  ClothingItem(2, 'Прямые джинсы с высокой посадкой', 'Низ', 'Индиго', 'Всесезонный', 'Повседневный', minTemperature: 5, maxTemperature: 26),
  ClothingItem(3, 'Шерстяной жакет в мелкую клетку', 'Верхняя одежда', 'Серый', 'Осень', 'Деловой', minTemperature: 5, maxTemperature: 18),
  ClothingItem(4, 'Кожаные лоферы на плоской подошве', 'Обувь', 'Коричневый', 'Весна / осень', 'Деловой', minTemperature: 8, maxTemperature: 24),
  ClothingItem(5, 'Хлопковая футболка с круглым вырезом', 'Верх', 'Белый', 'Всесезонный', 'Повседневный', minTemperature: 15, maxTemperature: 32),
  ClothingItem(6, 'Широкие брюки со стрелками', 'Низ', 'Бежевый', 'Весна / осень', 'Деловой', minTemperature: 10, maxTemperature: 26),
  ClothingItem(7, 'Тренч с поясом и отложным воротником', 'Верхняя одежда', 'Песочный', 'Весна / осень', 'Классический', minTemperature: 5, maxTemperature: 19),
  ClothingItem(8, 'Кеды из текстиля', 'Обувь', 'Белый', 'Лето', 'Повседневный', minTemperature: 15, maxTemperature: 30),
];

// Начальные сохранённые образы; новые создаёт алгоритм в services/.
final mockOutfits = [
  Outfit(1, 'Утро в городе', 'Прогулка', 'Лето', '+24 °C · ясно', [mockClothes[0], mockClothes[1], mockClothes[7]]),
  Outfit(2, 'Спокойный офисный день', 'Работа', 'Осень', '+16 °C · облачно', [mockClothes[2], mockClothes[5], mockClothes[3]]),
  Outfit(3, 'Кофе на террасе', 'Встреча с друзьями', 'Лето', '+22 °C · ясно', [mockClothes[0], mockClothes[5], mockClothes[7]]),
  Outfit(4, 'Выходные без спешки', 'Прогулка', 'Весна', '+19 °C · облачно', [mockClothes[4], mockClothes[1], mockClothes[7]]),
  Outfit(5, 'Вечерняя встреча в центре', 'Ужин', 'Осень', '+14 °C · облачно', [mockClothes[2], mockClothes[1], mockClothes[3]]),
  Outfit(6, 'Деловая встреча', 'Работа', 'Весна', '+17 °C · ясно', [mockClothes[0], mockClothes[5], mockClothes[3]]),
  Outfit(7, 'Прогулка по набережной', 'Прогулка', 'Осень', '+15 °C · ветер', [mockClothes[6], mockClothes[1], mockClothes[3]]),
  Outfit(8, 'Поездка на выходные', 'Путешествие', 'Весна', '+18 °C · облачно', [mockClothes[6], mockClothes[4], mockClothes[1], mockClothes[7]]),
];

const mockProfile = UserProfile('Анна Санду', 'anna.sandu@example.com', 'Кишинёв', 'Повседневный');
