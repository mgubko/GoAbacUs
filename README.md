# Nochmalix! Abacus (formerly GoAbacUs)

**A learning abacus for kids 6+.** A realistic wooden school abacus (Russian *schoty*) with
real physics and sound, step-by-step examples and school exercises in addition and subtraction.
Fully offline: no accounts, no ads, no tracking.

Android first, iOS next. Built with Flutter.
UI languages: English, Deutsch, Français, Español, Русский.

<p>
  <img src="docs/screenshots/abacus.jpg" alt="The abacus" height="420">
  <img src="docs/screenshots/tutorial.jpg" alt="Tutorial: carrying a ten" height="420">
</p>
<img src="docs/screenshots/exercises.jpg" alt="Exercises: task, reward, mistake, solution">

## Features

- **Feels like a real abacus.** 10 wires of 10 beads with two dark beads in the middle.
  Beads have inertia and friction, knock against each other and the frame with real recorded
  clicks, and get heavier the more of them you push. Tilt the tablet and they slide.
  Gentle vibration when beads hit the frame.
- **Live notation.** The number on the abacus and each row's digit are read from the beads;
  every change you make is written down as an expression: `3 + 20 − 3 = 20`.
- **Watch an example.** Type an example and an invisible finger solves it on the abacus,
  digit by digit, carrying and borrowing the school way (`+ 7 = + 10 − 3`), with a comment on every move.
- **Tutorial** with four rules: adding, carrying, subtracting, borrowing.
- **Exercises**: addition, subtraction or both; easy (up to 99, no carry) or harder (up to 999,
  with carry). Stars and confetti for a right answer, the worked solution for a wrong one.

## Install

- **Google Play:** closed testing. To join now (Android), join the
  [testers group](https://accounts.google.com/ServiceLogin?continue=https%3A%2F%2Fgroups.google.com%2Fg%2Fsmartsolutions-testers%2Fabout), then tap
  “Become a tester” on the [Play test page](https://play.google.com/apps/testing/com.goabacus.app)
  with the same Google account and install the app from
  [Google Play](https://play.google.com/store/apps/details?id=com.goabacus.app).
- **Website:** [abacus.nochmalix.com](https://abacus.nochmalix.com/).
- **iPad / iPhone:** unsigned `.ipa` from the
  [iOS build](https://github.com/mgubko/GoAbacUs/actions/workflows/ios.yml) workflow,
  to sideload with Sideloadly or AltStore.

## Build from source

```bash
flutter pub get
flutter test
flutter run            # on a connected tablet or phone
```

CI (`.github/workflows/android.yml`) analyzes and tests every push. Store builds are manual:
*Actions → Deploy to Google Play → Run workflow*, track `int` (internal testing) or `main`
(production). It builds a signed AAB and uploads it with the Play Developer API.
Installed from Google Play, the app offers new versions itself (`packages/play_update`, Play
In-App Updates): Play asks, downloads in the background, then the app offers a restart. It
never interrupts an exercise, an example or the tutorial. Setup is
described in Russian below (*Подпись релиза*).

## Privacy

Nochmalix! Abacus collects no data and has no Internet access in release builds.
See the [Privacy Policy](https://abacus.nochmalix.com/privacy/).

## License

Code is released under the [MIT License](LICENSE).

Assets: bead and wood textures (`assets/images/`) and the app icon were generated for this
project; `success.wav` and `fail.wav` are synthesized by `tool/gen_cues.py`.
The bead click, slide and spin sounds (`assets/sounds/bone_*`, `wood_*`, `slide`, `rattle`,
`spin_*`) are cut by `tool/cut_sounds.py` from a recording of a wooden abacus,
the YouTube video [0fO-HlM-gLU](https://www.youtube.com/watch?v=0fO-HlM-gLU) by
**SV DATA** ([youtube.com/@svdataSound](https://www.youtube.com/@svdataSound)), published as
“Sounds, music, videos, no copyright.” Thank you, SV DATA!

## Credits

- Abacus sounds: [SV DATA](https://www.youtube.com/@svdataSound), video
  [0fO-HlM-gLU](https://www.youtube.com/watch?v=0fO-HlM-gLU).
- Built with [Flutter](https://flutter.dev) and the packages listed in `pubspec.yaml`
  (`sensors_plus`, `audioplayers`, `vibration`, `shared_preferences`, `intl`).

---

## По-русски

Учебные счёты для младших школьников: планшет и телефон (Android, затем iOS), без интернета.
Ребёнок двигает костяшки пальцами и наклоном устройства, а приложение показывает число.

### Что уже есть

- 10 спиц по 10 костяных костяшек, две чёрные в середине; единицы на нижней спице.
- Физика (`lib/physics/abacus_physics.dart`, единицы СИ): инерция, трение покоя и скольжения,
  упругие удары кость–кость и кость–рамка, палец как пружина с ограниченной силой
  (чем больше костяшек толкаешь, тем они тяжелее и медленнее), гравитация от наклона.
- Звуки ударов вырезаны из записи настоящих деревянных счётов (видео
  [0fO-HlM-gLU](https://www.youtube.com/watch?v=0fO-HlM-gLU) канала
  [SV DATA](https://www.youtube.com/@svdataSound), «no copyright»): `tool/cut_sounds.py`.
  Громкость зависит от скорости удара, звук только при новом ударе.
- Вибрация при ударе о рамку, сила по импульсу движущейся группы.
- Вертикальный взмах пальцем по рядам крутит костяшки на спицах: звук из той же записи
  (`spin_*.wav`), громкость растёт как log(f·n), f — скорость в спицах в секунду, n — число задетых спиц.
- Текстуры дерева и кости сгенерированы Gemini: `assets/images/`.
- Число на счётах и цифра каждого ряда считываются по положению костяшек.
- **Запись** (`lib/arith/tape.dart`): когда костяшки замирают на новом числе на 1,5 с,
  изменение записывается в ленту: `3 + 20 − 3 = 20`.
- **Показ примера** (`lib/arith/plan.dart`, `lib/arith/player.dart`): пример с клавиатуры
  (кнопка-калькулятор) или из ленты проигрывается «невидимым пальцем» через ту же физику,
  со звуком. Разряды от старшего к младшему, перенос и заём по-школьному:
  `+ 7 = + 10 − 3`, `− 7 = − 10 + 3`; подпись к каждому шагу и подсветка ряда.
- **Задания** (`lib/arith/exercise.dart`, `lib/ui/exercise_ui.dart`): сложение, вычитание
  или всё вместе; простые (до 99, без переноса) или с переносом (до 999). Минута на задание,
  ответ засчитывается, когда костяшки замрут на нём, или по кнопке «Готово».
  Звёзды и конфетти за верный ответ, грустная мордочка и «Показать решение» за неверный.
  Звуки наград: `tool/gen_cues.py`.

### Сборка

```bash
flutter pub get
flutter test
flutter run                 # на подключённом планшете
```

### GitHub Actions

`.github/workflows/android.yml`:

- каждый push и PR: анализ и тесты, без APK.

`.github/workflows/deploy-play.yml` (только вручную: *Actions → Deploy to Google Play →
Run workflow*, выбрать ветку и трек):

- `int` → внутреннее тестирование (internal testing), `main` → рабочая версия (production);
- собирает один **подписанный AAB** и загружает его в Google Play через Play Developer API;
- версия: `versionName` = `version:` из `pubspec.yaml` (без `+N`), `versionCode` = самый
  большой код, который уже есть в Play для приложения, + 1. Новую версию для людей
  задаёте в `pubspec.yaml`, коды считаются сами;
- `update_priority`: насколько настойчиво приложение предлагает эту версию. 0–3 (обычно 0):
  раз в день Google Play спрашивает, скачивает в фоне, затем приложение предлагает
  перезапуск; 4: обновление на весь экран, после отказа повтор через день; 5: на весь экран
  при каждом запуске, пока не обновят. Работает только в сборке, установленной из Google
  Play (внутреннее тестирование подходит);
- если приложение ещё ни разу не публиковалось, Play принимает только черновик: тогда
  выпуск создаётся как draft, и его нужно отправить в Play Console.

#### iPad / iPhone

`.github/workflows/ios.yml` собирает **неподписанный .ipa** (артефакт
`goabacus-ios-unsigned`, хранится 3 дня) только вручную: *Actions → iOS build → Run workflow*.

Установить неподписанный .ipa на iPad можно через Sideloadly или AltStore с вашим Apple ID
(бесплатный аккаунт: приложение работает 7 дней, потом переустановить).
Для TestFlight и App Store нужен Apple Developer Program, тогда добавим подпись в CI.

#### Подпись релиза (Release signing)

1. Один раз создайте ключ загрузки: `tool/make_upload_key.sh` (нужен JDK).
   Сохраните `.jks` и пароль в надёжном месте, в репозиторий их не кладите.
2. Добавьте секреты в *Settings → Secrets and variables → Actions*:
   `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
3. Для загрузки в Play: сервисный аккаунт Google Cloud с включённым Google Play Android
   Developer API; в Play Console (*Пользователи и разрешения*) пригласите его к приложению
   с правом выпускать в тестовые треки и в рабочую версию. JSON-ключ целиком положите в
   секрет `PLAY_SERVICE_ACCOUNT_JSON`.
4. Первый AAB нового приложения загружается в Play Console вручную (API не умеет
   создавать приложение), дальше всё через *Deploy to Google Play*.

В Google Play включите Play App Signing: Google хранит ключ подписи приложения,
а этот ключ используется только для загрузки.
