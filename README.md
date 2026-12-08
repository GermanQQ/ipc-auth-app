# ipc-auth-app: Auth

**Auth** — застосунок, у якому користувач логіниться один раз. Він тримає сесію і роздає її іншим
застосункам компанії через IPC. Пара до нього: [ipc-shop-app](https://github.com/GermanQQ/ipc-shop-app) (клієнт).
Увесь нативний код IPC лежить у спільній бібліотеці [ipc-bridge](https://github.com/GermanQQ/ipc-bridge).

Інтерфейс навмисно схожий на серверну консоль: темна тема, лічильник запитів від інших застосунків
і журнал як `tail -f`, щоб на демо одразу було видно, що це «сервер».

## Що Auth робить у сценарії

| Запит від Shop | Механізм | Що робить Auth |
|---|---|---|
| `authdemo://login?client=Shop&callback=shopdemo://auth` | deep link (обидві платформи) | показує «LOGIN REQUEST»; після «дозволити» відкриває `shopdemo://auth?account=…&token=…` |
| «Хто залогінений?» | Android Messenger | `MessengerService` відповідає назвою акаунта через `replyTo` |
| `getToken()` | Android AIDL | `AidlService` повертає токен; при login/logout сам пушить подію всім клієнтам |
| LOGOUT | Android Broadcast | `IpcBroadcastReceiver` чистить сесію і пушить `logout` |
| — | iOS | при логіні пише токен у спільний Keychain, акаунт у App Group і шле Darwin notification |

Компоненти, які Auth виставляє назовні, оголошені в
[`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml); усі захищені signature-дозволом.

## Запуск

```bash
flutter pub get
flutter run            # спершу Auth, потім Shop на тому самому пристрої
```

iOS: у Xcode відкрийте `ios/Runner.xcworkspace`, у Signing & Capabilities оберіть свій Team
(той самий, що й для Shop) і запустіть на тому самому симуляторі, що й Shop.
Entitlements App Groups і Keychain sharing уже в `ios/Runner/Runner.entitlements`.

| | Android | iOS |
|---|---|---|
| Ідентифікатор | `com.ipcdemo.ipc_auth` | `com.ipcdemo.ipcAuth` |
| URL scheme | `authdemo://` | `authdemo://` |

## Структура коду

```
lib/
  main.dart            точка входу
  app.dart             MaterialApp і тема
  theme.dart           кольори і тексти
  *_controller.dart    уся логіка IPC (ChangeNotifier); UI тільки показує стан і викликає методи
  ui/                  екран і віджети
  session/             SessionChannel: як сесія стає доступною іншим застосункам
                       (Android: SharedPreferences + сервіси, iOS: Keychain + App Group + Darwin)
```
