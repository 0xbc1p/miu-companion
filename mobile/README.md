# 🐱 Miu — Bạn đồng hành AI (Flutter, iOS/Android)

Bản mobile của Miu. Nhân vật mèo chibi vẽ bằng `CustomPainter` (không cần asset), chat với AI qua backend Node (ở thư mục gốc repo), TTS tiếng Việt bằng `flutter_tts`.

## Kiến trúc

```
App Flutter (client)                     Backend Node (../ — gốc repo)
┌──────────────────────────┐            ┌─────────────────────────────┐
│ CatCharacter             │  POST      │ Vercel AI SDK               │
│  (CustomPainter, 8 mood) │ ─────────► │ generateObject(zod)         │
│ Chat UI + typewriter     │ ◄───────── │ → { emotion, message }      │
│ flutter_tts (vi-VN)      │  JSON      │ anthropic/openai/google/    │
└──────────────────────────┘            │ compat (đổi qua MIU_MODEL)  │
                                        └─────────────────────────────┘
```

API key nằm ở server — **không bao giờ nhúng key vào app mobile** (dễ bị dịch ngược).

## Chạy

```bash
# 1. Bật backend (ở gốc repo)
cd .. && export ANTHROPIC_API_KEY=sk-ant-... && npm start

# 2. Chạy app
cd mobile
flutter run                    # iOS simulator / thiết bị đang kết nối
```

Base URL của API tự chọn theo môi trường:

| Môi trường | Base URL mặc định |
|---|---|
| iOS simulator | `http://localhost:3456` |
| Android emulator | `http://10.0.2.2:3456` |
| **Thiết bị thật** | phải chỉ định IP LAN của máy chạy server ⬇ |

```bash
flutter run --dart-define=API_BASE=http://192.168.1.xx:3456
```

## File chính

- `lib/cat_character.dart` — nhân vật: enum `CatMood` (8 cảm xúc trùng contract server), `CustomPainter` vẽ mèo + animation (nhún, vẫy đuôi, giật tai, chớp mắt ngẫu nhiên, miệng nhép khi nói, tim/Zzz/lấp lánh/chấm suy nghĩ theo mood).
- `lib/main.dart` — màn hình chat: bubble, typewriter, gọi API, TTS, vuốt ve (tap vào Miu), ngủ gật sau 60s không tương tác, nút 🔊 và reset.

## Ghi chú platform

- **Android**: đã thêm `INTERNET` permission + `usesCleartextTraffic="true"` (cho HTTP local khi dev).
- **iOS**: đã thêm `NSAllowsArbitraryLoads` trong Info.plist — **chỉ dùng khi dev**; lên production dùng backend HTTPS rồi xoá block này.

## Hướng nâng cấp

- Voice input: package `speech_to_text` (nói chuyện thay vì gõ).
- Haptic khi vuốt ve: `HapticFeedback.lightImpact()`.
- Nuôi/chăm sóc: điểm thân thiết, cho ăn — lưu `shared_preferences`/Hive.
- Nâng hình ảnh: thay CustomPainter bằng Rive (rive.app) — giữ nguyên contract `{emotion, message}`.
- Push notification "Miu nhớ cậu" khi lâu không mở app.
