# Auth

Сервер single sign-on у IPC-демо: користувач входить один раз, а Auth віддає сесію іншим застосункам.
Клієнт: [ipc-shop-app](https://github.com/GermanQQ/ipc-shop-app). Нативний код IPC: [ipc-bridge](https://github.com/GermanQQ/ipc-bridge).

**Демо-відео:** [ipc-bridge → Демо](https://github.com/GermanQQ/ipc-bridge#демо)

<p>
  <img src="docs/screenshots/android.png" width="300" alt="Auth на Android: запит входу від Shop">
  <img src="docs/screenshots/ios.png" width="300" alt="Auth на iOS: активна сесія">
</p>

*Android: запит входу від Shop і журнал викликів. iOS: сесія і спільні сховища.*

## Що робить

| Запит від Shop | Механізм | Дія Auth |
|---|---|---|
| `authdemo://login?client=…&callback=…&state=…` | Deep link | Показує запит. Після «дозволити» відкриває `shopdemo://auth?account=…&token=…&state=…` |
| «Хто залогінений?» | Messenger (Android) | `MessengerService` відповідає акаунтом через `replyTo` |
| `getToken()` | AIDL (Android) | `AidlService` повертає токен і пушить login/logout підписаним клієнтам |
| LOGOUT | Broadcast (Android) | `IpcBroadcastReceiver` очищає сесію і пушить `logout` |
| Вхід | Keychain + App Group (iOS) | Пише токен у Keychain, акаунт в App Group, шле Darwin-сигнал |

## Захист

- Білий список клієнтів: відповідь іде лише на зареєстровану адресу (`registeredClients` в `auth_controller.dart`).
- `state` із запиту повертається без змін, Shop його звіряє.
- На проді замість токена в посиланні потрібні одноразовий `code` і PKCE.

## Запуск

```bash
flutter pub get
flutter run   # спершу Auth, потім Shop на тому самому пристрої
```

iOS: у Xcode оберіть той самий Team, що й для Shop. Capabilities (App Groups, Keychain Sharing) уже в `ios/Runner/Runner.entitlements`.

| | Android | iOS |
|---|---|---|
| Ідентифікатор | `com.ipcdemo.ipc_auth` | `com.ipcdemo.ipcAuth` |
| URL scheme | `authdemo://` | `authdemo://` |

Що саме прописати в маніфесті, Info.plist і entitlements, описано в [документації](https://claude.ai/artifact/TjN4Y2yVDYccx2cZYkgKLW).
Android-компоненти Auth оголошені в [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml), усі під signature-дозволом.

## Структура

```
lib/
  auth_controller.dart   логіка: сесія, запити входу, білий список
  session/               SessionChannel: Android (SharedPreferences) і iOS (Keychain + App Group)
  ui/                    екран і віджети
```
