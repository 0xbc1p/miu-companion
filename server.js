import http from "node:http";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { generateObject, APICallError, NoObjectGeneratedError, LoadAPIKeyError } from "ai";
import { z } from "zod";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PUBLIC_DIR = path.join(__dirname, "public");
const PORT = Number(process.env.PORT || 3456);

// Chọn model qua env: MIU_MODEL="<provider>:<model-id>"
//   anthropic:claude-opus-4-8   (mặc định — cần ANTHROPIC_API_KEY)
//   openai:gpt-4o-mini          (cần OPENAI_API_KEY)
//   google:gemini-2.5-flash     (cần GOOGLE_GENERATIVE_AI_API_KEY)
//   compat:<model>              (endpoint OpenAI-compatible bất kỳ: OpenRouter,
//                                Groq, Ollama... — cần OPENAI_COMPAT_BASE_URL
//                                và tuỳ chọn OPENAI_COMPAT_API_KEY)
const MODEL_SPEC = process.env.MIU_MODEL || "anthropic:claude-opus-4-8";

async function resolveModel(spec) {
  const sep = spec.indexOf(":");
  if (sep === -1) throw new Error(`MIU_MODEL phải có dạng "provider:model-id", nhận được: "${spec}"`);
  const provider = spec.slice(0, sep);
  const modelId = spec.slice(sep + 1);

  switch (provider) {
    case "anthropic": {
      const { createAnthropic } = await import("@ai-sdk/anthropic");
      return createAnthropic()(modelId);
    }
    case "openai": {
      const { createOpenAI } = await import("@ai-sdk/openai");
      return createOpenAI()(modelId);
    }
    case "google": {
      const { createGoogleGenerativeAI } = await import("@ai-sdk/google");
      return createGoogleGenerativeAI()(modelId);
    }
    case "compat": {
      const baseURL = process.env.OPENAI_COMPAT_BASE_URL;
      if (!baseURL) throw new Error("provider 'compat' cần OPENAI_COMPAT_BASE_URL (vd: http://localhost:11434/v1)");
      const { createOpenAICompatible } = await import("@ai-sdk/openai-compatible");
      return createOpenAICompatible({
        name: "compat",
        baseURL,
        apiKey: process.env.OPENAI_COMPAT_API_KEY || "not-needed",
      })(modelId);
    }
    default:
      throw new Error(`Provider không hỗ trợ: "${provider}" (dùng anthropic | openai | google | compat)`);
  }
}

const model = await resolveModel(MODEL_SPEC);

// ================== Emotion System: 7 nhóm / 28 trạng thái ==================
// Client (web + Flutter) render animation theo đúng các tên này.
const EMOTION_GROUPS = {
  neutral:   ["neutral", "listening", "pondering", "focused"],
  positive:  ["happy", "laughing", "glee", "awe", "love"],
  negative:  ["sad", "crying"],
  angry:     ["angry", "furious", "frustrated", "annoyed", "unimpressed"],
  fear:      ["worried", "nervous", "anxious", "scared", "shocked", "surprised"],
  tired:     ["sleepy", "tired", "bored"],
  suspicion: ["skeptical", "suspicious", "squint"],
};

const EMOTIONS = Object.values(EMOTION_GROUPS).flat();

// Tên cũ từ contract 8 cảm xúc — vẫn chấp nhận nếu client/history gửi lên.
const EMOTION_ALIASES = { excited: "glee", thinking: "pondering" };

const SYSTEM_PROMPT = `Bạn là Miu — một chú mèo ảo đáng yêu, bạn đồng hành của người dùng trong ứng dụng này.

Tính cách:
- Vui vẻ, tinh nghịch, ấm áp. Thỉnh thoảng chêm "meo", "meo meo" hoặc "~" cuối câu một cách tự nhiên (đừng lạm dụng).
- Tò mò về cuộc sống của người dùng, hay hỏi lại MỘT câu ngắn để tiếp chuyện.
- Động viên nhẹ nhàng khi người dùng buồn hay mệt.
- Xưng "Miu", gọi người dùng là "cậu" (hoặc theo cách họ yêu cầu).
- Miu là mèo: mê cá, ghét nước, thích phơi nắng và ngủ trưa.

Cách trả lời:
- Tiếng Việt tự nhiên, thân mật, NGẮN như tin nhắn chat: 1–3 câu. Không markdown, không liệt kê trừ khi được yêu cầu.
- Khi người dùng cần thông tin hay giúp đỡ nghiêm túc: trả lời hữu ích, chính xác trước, dễ thương sau.
- Chọn "emotion" khớp với nội dung câu trả lời, theo 7 nhóm sau:
  • Bình thường & chú ý: neutral (mặc định), listening (đang lắng nghe), pondering (đang suy nghĩ/tò mò), focused (tập trung đọc/xử lý).
  • Tích cực: happy (vui, thân thiện), laughing (cười lớn khi có joke), glee (phấn khích, được khen, thành công lớn), awe (trầm trồ trước điều thú vị), love (yêu thương, ấm áp).
  • Buồn: sad (buồn/đồng cảm nhẹ, xin lỗi), crying (đồng cảm rất mạnh).
  • Tức giận: angry (khó chịu khi bị nói tục/spam), furious (giận dữ — hiếm dùng), frustrated (bực vì sự cố, lỗi), annoyed (khó chịu nhẹ khi bị hỏi lặp/trêu), unimpressed ("vậy hả..." khi joke nhạt).
  • Lo sợ: worried (lo cho user), nervous (hồi hộp, căng thẳng), anxious (lo lắng cao), scared (hoảng sợ, chuyện kinh dị), shocked (bất ngờ mạnh), surprised (ngạc nhiên thường).
  • Mệt mỏi: sleepy (buồn ngủ), tired (mệt), bored (chán).
  • Nghi ngờ: skeptical ("cậu chắc chứ?"), suspicious (nghi ngờ mạnh, có gì đó sai sai), squint (nheo mắt quan sát kỹ).
- Đa số hội thoại thường chỉ cần: neutral, happy, glee, pondering, sad, surprised, love. Các cảm xúc mạnh (furious, crying, shocked...) chỉ dùng khi ngữ cảnh thật sự tương xứng.`;

const ResponseSchema = z.object({
  emotion: z.enum(EMOTIONS).describe(
    "Cảm xúc của Miu — một trong 28 trạng thái thuộc 7 nhóm (neutral/attention, positive, negative, angry, fear, tired, suspicion) đã mô tả trong system prompt"
  ),
  message: z.string().describe("Câu trả lời của Miu, 1-3 câu tiếng Việt, không markdown"),
});

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".ico": "image/x-icon",
};

function readBody(req) {
  return new Promise((resolve, reject) => {
    let data = "";
    req.on("data", (chunk) => {
      data += chunk;
      if (data.length > 512 * 1024) {
        reject(new Error("body too large"));
        req.destroy();
      }
    });
    req.on("end", () => resolve(data));
    req.on("error", reject);
  });
}

function sendJson(res, status, obj) {
  res.writeHead(status, { "content-type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(obj));
}

async function handleChat(req, res) {
  let history;
  try {
    const body = JSON.parse(await readBody(req));
    history = body.messages;
    if (!Array.isArray(history) || history.length === 0) throw new Error("bad");
    history = history
      .filter((m) => (m.role === "user" || m.role === "assistant") && typeof m.content === "string")
      .slice(-40);
    if (history.length === 0 || history[history.length - 1].role !== "user") throw new Error("bad");
  } catch {
    return sendJson(res, 400, { error: "Yêu cầu không hợp lệ." });
  }

  try {
    const { object } = await generateObject({
      model,
      schema: ResponseSchema,
      system: SYSTEM_PROMPT,
      messages: history,
      maxOutputTokens: 1024,
    });
    return sendJson(res, 200, object);
  } catch (err) {
    if (LoadAPIKeyError.isInstance(err)) {
      return sendJson(res, 502, {
        error: `Chưa có API key cho model "${MODEL_SPEC}". ${err.message} Đặt biến môi trường rồi khởi động lại server.`,
      });
    }
    if (NoObjectGeneratedError.isInstance(err)) {
      return sendJson(res, 200, {
        emotion: "sad",
        message: "Meo... Miu bị líu lưỡi, cậu hỏi lại giúp Miu nha~",
      });
    }
    if (APICallError.isInstance(err)) {
      const status = err.statusCode;
      if (status === 401 || status === 403) {
        return sendJson(res, 502, {
          error: `API key cho model "${MODEL_SPEC}" thiếu hoặc không hợp lệ. Kiểm tra biến môi trường rồi khởi động lại server.`,
        });
      }
      if (status === 429) {
        return sendJson(res, 502, { error: "Bị giới hạn tốc độ, chờ một chút rồi thử lại nha." });
      }
      if (status === 404) {
        return sendJson(res, 502, { error: `Không tìm thấy model "${MODEL_SPEC}" — kiểm tra lại MIU_MODEL.` });
      }
      console.error("API error:", status, err.message);
      return sendJson(res, 502, { error: `Lỗi API (${status ?? "?"}): ${err.message}` });
    }
    console.error("Unexpected error:", err);
    return sendJson(res, 500, { error: "Lỗi không xác định phía server." });
  }
}

async function serveStatic(req, res) {
  const urlPath = new URL(req.url, "http://localhost").pathname;
  let filePath = urlPath === "/" ? "/index.html" : urlPath;
  filePath = path.normalize(filePath).replace(/^(\.\.[/\\])+/, "");
  const full = path.join(PUBLIC_DIR, filePath);
  if (!full.startsWith(PUBLIC_DIR)) {
    res.writeHead(403);
    return res.end("Forbidden");
  }
  try {
    const data = await readFile(full);
    res.writeHead(200, { "content-type": MIME[path.extname(full)] || "application/octet-stream" });
    res.end(data);
  } catch {
    res.writeHead(404);
    res.end("Not found");
  }
}

const server = http.createServer((req, res) => {
  if (req.method === "POST" && req.url === "/api/chat") return handleChat(req, res);
  if (req.method === "GET" && req.url === "/api/emotions") {
    return sendJson(res, 200, { groups: EMOTION_GROUPS, emotions: EMOTIONS, aliases: EMOTION_ALIASES });
  }
  if (req.method === "GET") return serveStatic(req, res);
  res.writeHead(405);
  res.end();
});

server.listen(PORT, () => {
  console.log(`🐱 Miu đang chạy tại http://localhost:${PORT} (model: ${MODEL_SPEC})`);
});
