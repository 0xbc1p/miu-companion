# 🐱 Miu — Bạn đồng hành AI

App kiểu "Talking Tom" phiên bản AI: nhân vật mèo chibi biết biểu cảm theo cảm xúc, chat qua **Vercel AI SDK** (đổi provider thoải mái), và nói giọng tiếng Việt.

Repo gồm hai phần dùng chung một backend:

| Thư mục | Nội dung |
|---|---|
| gốc repo (`server.js` + `public/`) | Backend Node (Vercel AI SDK, multi-provider) + bản web (SVG + CSS) |
| [`mobile/`](mobile/) | App Flutter iOS/Android (nhân vật vẽ bằng CustomPainter, TTS `flutter_tts`) |

## Chạy

```bash
cd miu-companion
npm install

# API key giữ ở phía server, không bao giờ lộ ra trình duyệt
export ANTHROPIC_API_KEY=sk-ant-...   # provider mặc định là Anthropic

npm start
# → mở http://localhost:3456
```

## Đổi provider / model

Đặt `MIU_MODEL="<provider>:<model-id>"`:

| Provider | Ví dụ | API key cần có |
|---|---|---|
| `anthropic` (mặc định) | `anthropic:claude-opus-4-8`, `anthropic:claude-haiku-4-5` | `ANTHROPIC_API_KEY` |
| `openai` | `openai:gpt-4o-mini` | `OPENAI_API_KEY` |
| `google` | `google:gemini-2.5-flash` | `GOOGLE_GENERATIVE_AI_API_KEY` |
| `compat` (endpoint OpenAI-compatible bất kỳ: OpenRouter, Groq, Ollama, LM Studio...) | `compat:llama3.1` | `OPENAI_COMPAT_BASE_URL` (+ `OPENAI_COMPAT_API_KEY` nếu cần) |

```bash
# ví dụ: chạy local bằng Ollama, không cần key
export OPENAI_COMPAT_BASE_URL=http://localhost:11434/v1
MIU_MODEL="compat:llama3.1" npm start

# ví dụ: OpenRouter
export OPENAI_COMPAT_BASE_URL=https://openrouter.ai/api/v1
export OPENAI_COMPAT_API_KEY=sk-or-...
MIU_MODEL="compat:anthropic/claude-3.5-haiku" npm start
```

Biến khác: `PORT` (mặc định `3456`).

## Kiến trúc

```
Trình duyệt (public/)                    Server (server.js)
┌──────────────────────────┐            ┌─────────────────────────────┐
│ Nhân vật SVG + CSS mood  │  POST      │ Node http + Vercel AI SDK   │
│ Chat UI + typewriter     │ ─────────► │ generateObject(zod schema)  │
│ Web Speech API (TTS vi)  │ ◄───────── │ → { emotion, message }      │
└──────────────────────────┘  JSON      │ provider: anthropic/openai/ │
                                        │ google/openai-compatible    │
                                        └─────────────────────────────┘
```

- **Emotion System — 7 nhóm / 28 trạng thái**: model trả JSON `{emotion, message}` qua `generateObject` + zod schema (luôn parse được, provider nào cũng dùng chung contract). `emotion` map thẳng vào `data-mood` trên SVG → CSS bật/tắt nhóm mắt, mày, mí, miệng và hiệu ứng phụ. Danh sách đầy đủ xem `GET /api/emotions`:

  | Nhóm | Trạng thái | Nét chính |
  |---|---|---|
  | 🟢 Neutral & Attention | neutral, listening, pondering, focused | mắt thường / vểnh tai / chấm suy nghĩ / khe hẹp |
  | 😊 Positive | happy, laughing, glee, awe, love | mắt cong, miệng há cười, lấp lánh, mắt tim |
  | 😢 Negative | sad, crying | mày cụp + giọt lệ / mắt >< + hai dòng nước mắt |
  | 😠 Angry | angry, furious, frustrated, annoyed, unimpressed | mày xếch, dấu 💢 + rung lắc, mí sụp lệch |
  | 😨 Fear & Anxiety | worried, nervous, anxious, scared, shocked, surprised | mồ hôi, run, mắt mở to, tia giật mình |
  | 😪 Tired | sleepy, tired, bored | mắt cụp + Zzz, mí sụp, chớp rất chậm |
  | 🤨 Suspicion | skeptical, suspicious, squint | mắt bất đối xứng, nhướn mày, dấu ?, nheo khe |

  Tên cũ vẫn dùng được: `excited` → `glee`, `thinking` → `pondering`. Nút 🎭 trên sân khấu mở bảng thử toàn bộ cảm xúc.
- **Animation**: chớp mắt ngẫu nhiên (nhịp chớp thay đổi theo cảm xúc — anxious chớp nhanh, focused gần như không chớp), thân nhún, đuôi vẫy, tai giật — CSS keyframes; miệng nhép khi đang gõ chữ hoặc đang đọc TTS.
- **Tương tác kiểu thú cưng**: bấm vào Miu để vuốt ve (phản ứng ngẫu nhiên, không tốn API); gõ chữ → Miu lắng nghe; bỏ mặc 45 giây → Miu chán, 2 phút → ngủ gật.
- **Giọng nói**: `speechSynthesis` của trình duyệt, tự chọn giọng `vi-VN` nếu máy có; bật/tắt bằng nút 🔊.
- **Lịch sử hội thoại** giữ ở client, gửi kèm mỗi lượt (server stateless, cắt còn 40 lượt gần nhất).

## Hướng nâng cấp

- **Voice input**: thêm SpeechRecognition (nói chuyện thay vì gõ).
- **Nuôi/chăm sóc**: điểm thân thiết, cho ăn, minigame — lưu localStorage hoặc DB.
- **Nâng hình ảnh**: thay SVG bằng Live2D/Spine rig, giữ nguyên contract `{emotion, message}`.
- **Streaming**: đổi sang SSE để chữ hiện theo thời gian thực với câu trả lời dài.
- **Nhớ dài hạn**: tóm tắt hội thoại cũ vào "sổ tay của Miu" để nhớ người dùng giữa các phiên.
