/* ================== Miu — logic nhân vật & chat ================== */

const cat = document.getElementById("cat");
const statusEl = document.getElementById("status");
const messagesEl = document.getElementById("messages");
const form = document.getElementById("chat-form");
const input = document.getElementById("chat-input");
const sendBtn = document.getElementById("send-btn");
const ttsBtn = document.getElementById("tts-toggle");
const resetBtn = document.getElementById("reset-btn");

/* ============ Emotion System: 7 nhóm / 28 trạng thái ============
   group: nhóm cảm xúc — status: text hiển thị — blink: [min,max] ms giữa 2 lần chớp mắt */
const EMOTIONS = {
  // Nhóm 1 — Neutral & Attention
  neutral:     { group: "neutral", status: "đang thư giãn",            blink: [2500, 6000] },
  listening:   { group: "neutral", status: "đang lắng nghe...",        blink: [5000, 9000] },
  pondering:   { group: "neutral", status: "đang suy nghĩ...",         blink: [4000, 7000] },
  focused:     { group: "neutral", status: "đang tập trung cao độ",    blink: [7000, 11000] },
  // Nhóm 2 — Positive
  happy:       { group: "positive", status: "đang vui vẻ",             blink: [2500, 6000] },
  laughing:    { group: "positive", status: "cười muốn xỉu luôn á",    blink: [2500, 6000] },
  glee:        { group: "positive", status: "đang phấn khích!",        blink: [2000, 4500] },
  awe:         { group: "positive", status: "oa, đỉnh quá đi!",        blink: [900, 1800] },
  love:        { group: "positive", status: "thấy ấm áp ghê~",         blink: [2500, 6000] },
  // Nhóm 3 — Negative
  sad:         { group: "negative", status: "hơi buồn một chút",       blink: [3500, 7000] },
  crying:      { group: "negative", status: "huhu buồn quá đi...",     blink: [4000, 8000] },
  // Nhóm 4 — Angry / Frustration
  angry:       { group: "angry", status: "hơi bực rồi đó nha",         blink: [3000, 6000] },
  furious:     { group: "angry", status: "giận thật sự luôn!",         blink: [4000, 8000] },
  frustrated:  { group: "angry", status: "bực mình ghê á",             blink: [2500, 5000] },
  annoyed:     { group: "angry", status: "hơi khó chịu xíu",           blink: [4000, 8000] },
  unimpressed: { group: "angry", status: "ừm... vậy hả",               blink: [5000, 9000] },
  // Nhóm 5 — Fear & Anxiety
  worried:     { group: "fear", status: "hơi lo lo...",                blink: [2500, 5000] },
  nervous:     { group: "fear", status: "hồi hộp quá à",               blink: [1500, 3000] },
  anxious:     { group: "fear", status: "lo lắng quá đi mất",          blink: [800, 1600] },
  scared:      { group: "fear", status: "sợ quá meo ơi!",              blink: [1200, 2500] },
  shocked:     { group: "fear", status: "trời ơi?!!",                  blink: [6000, 9000] },
  surprised:   { group: "fear", status: "ơ kìa?!",                     blink: [3000, 6000] },
  // Nhóm 6 — Tired / Low Energy
  sleepy:      { group: "tired", status: "buồn ngủ quá...",            blink: [5000, 9000] },
  tired:       { group: "tired", status: "mệt quá à...",               blink: [4000, 8000] },
  bored:       { group: "tired", status: "chán ghê...",                blink: [6000, 10000] },
  // Nhóm 7 — Suspicion / Judgement
  skeptical:   { group: "suspicion", status: "cậu chắc chứ...?",       blink: [4000, 8000] },
  suspicious:  { group: "suspicion", status: "có gì đó sai sai...",    blink: [4000, 8000] },
  squint:      { group: "suspicion", status: "để nhìn kỹ coi...",      blink: [7000, 11000] },
};

const GROUP_LABELS = {
  neutral: "🟢 Bình thường & chú ý",
  positive: "😊 Tích cực",
  negative: "😢 Buồn",
  angry: "😠 Tức giận",
  fear: "😨 Lo sợ",
  tired: "😪 Mệt mỏi",
  suspicion: "🤨 Nghi ngờ",
};

/* tên cũ từ contract 8 cảm xúc */
const EMOTION_ALIASES = { excited: "glee", thinking: "pondering" };

function normalizeEmotion(name) {
  const n = EMOTION_ALIASES[name] || name;
  return EMOTIONS[n] ? n : "neutral";
}

const GREETING = { emotion: "happy", message: "Meo meo~ Miu đây! Hôm nay của cậu thế nào, kể Miu nghe với~" };

const PET_REACTIONS = [
  { emotion: "love", message: "Meo~ 💕 cậu xoa đầu Miu đó hả, thích ghê~" },
  { emotion: "happy", message: "Hihi, nhột quá à meo~" },
  { emotion: "glee", message: "Nữa đi nữa đi! Miu thích được cưng lắm meo~" },
  { emotion: "surprised", message: "Meo?! Giật cả mình... à là cậu à~" },
  { emotion: "laughing", message: "Hahaha nhột nhột nhột~ meo meo!" },
  { emotion: "love", message: "Grừ grừ~ (tiếng mèo kêu khi vui đó nha)" },
];

let history = [];          // [{role, content}] gửi lên server
let pending = false;       // đang chờ API
let typingTimer = null;
let speaking = false;
let typing = false;
let lastActivity = Date.now();
let ttsEnabled = localStorage.getItem("miu-tts") !== "0";

/* ---------------- nhân vật ---------------- */

function setMood(mood) {
  const m = normalizeEmotion(mood);
  cat.dataset.mood = m;
  statusEl.textContent = EMOTIONS[m].status;
  document.querySelectorAll(".mood-chip").forEach((c) => c.classList.toggle("active", c.dataset.mood === m));
}

function setTalking(on) {
  cat.dataset.talking = on ? "1" : "0";
  if (on) statusEl.textContent = "đang nói...";
  else statusEl.textContent = (EMOTIONS[cat.dataset.mood] || EMOTIONS.neutral).status;
}

function refreshTalking() {
  setTalking(typing || speaking);
}

/* chớp mắt ngẫu nhiên — nhịp chớp theo cảm xúc hiện tại */
(function blinkLoop() {
  const [min, max] = (EMOTIONS[cat.dataset.mood] || EMOTIONS.neutral).blink;
  const delay = min + Math.random() * (max - min);
  setTimeout(() => {
    cat.classList.add("blink");
    setTimeout(() => cat.classList.remove("blink"), 140);
    blinkLoop();
  }, delay);
})();

/* idle: chán sau 45s, ngủ gật sau 2 phút không tương tác */
const IDLE_MOODS = ["bored", "sleepy"];
setInterval(() => {
  if (pending || typing || speaking) return;
  const idle = Date.now() - lastActivity;
  if (idle > 120_000 && cat.dataset.mood !== "sleepy") setMood("sleepy");
  else if (idle > 45_000 && idle <= 120_000 && !IDLE_MOODS.includes(cat.dataset.mood)) setMood("bored");
}, 5000);

function wake() {
  lastActivity = Date.now();
  if (IDLE_MOODS.includes(cat.dataset.mood)) setMood("neutral");
}

document.addEventListener("pointerdown", wake);

/* đang gõ → Miu lắng nghe */
input.addEventListener("input", () => {
  wake();
  if (!pending && !typing && !speaking && input.value.trim()) setMood("listening");
});

/* vuốt ve: bấm vào nhân vật */
cat.addEventListener("click", () => {
  if (pending || typing) return;
  const r = PET_REACTIONS[Math.floor(Math.random() * PET_REACTIONS.length)];
  setMood(r.emotion);
  addBubble("miu", "");
  typewrite(messagesEl.lastElementChild, r.message);
  speak(r.message);
});

/* ---------------- giọng nói (Web Speech API) ---------------- */

let viVoice = null;
function pickVoice() {
  const voices = speechSynthesis.getVoices();
  viVoice = voices.find((v) => v.lang && v.lang.toLowerCase().startsWith("vi")) || null;
}
if ("speechSynthesis" in window) {
  pickVoice();
  speechSynthesis.onvoiceschanged = pickVoice;
}

function speak(text) {
  if (!ttsEnabled || !("speechSynthesis" in window)) return;
  speechSynthesis.cancel();
  const clean = text.replace(/[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}~]/gu, "");
  const u = new SpeechSynthesisUtterance(clean);
  if (viVoice) u.voice = viVoice;
  u.lang = "vi-VN";
  u.rate = 1.05;
  u.pitch = 1.35;
  speaking = true;
  refreshTalking();
  u.onend = u.onerror = () => { speaking = false; refreshTalking(); };
  speechSynthesis.speak(u);
}

function updateTtsBtn() {
  ttsBtn.classList.toggle("off", !ttsEnabled);
  ttsBtn.title = ttsEnabled ? "Tắt giọng nói" : "Bật giọng nói";
}
ttsBtn.addEventListener("click", () => {
  ttsEnabled = !ttsEnabled;
  localStorage.setItem("miu-tts", ttsEnabled ? "1" : "0");
  if (!ttsEnabled) { speechSynthesis.cancel(); speaking = false; refreshTalking(); }
  updateTtsBtn();
});
updateTtsBtn();

/* ---------------- chat UI ---------------- */

function addBubble(kind, text) {
  const div = document.createElement("div");
  div.className = `bubble ${kind}`;
  div.textContent = text;
  messagesEl.appendChild(div);
  messagesEl.scrollTop = messagesEl.scrollHeight;
  return div;
}

function addTypingIndicator() {
  const div = document.createElement("div");
  div.className = "bubble miu typing";
  div.innerHTML = "<i></i><i></i><i></i>";
  messagesEl.appendChild(div);
  messagesEl.scrollTop = messagesEl.scrollHeight;
  return div;
}

function typewrite(el, text, done) {
  clearInterval(typingTimer);
  typing = true;
  refreshTalking();
  let i = 0;
  typingTimer = setInterval(() => {
    i++;
    el.textContent = text.slice(0, i);
    messagesEl.scrollTop = messagesEl.scrollHeight;
    if (i >= text.length) {
      clearInterval(typingTimer);
      typing = false;
      refreshTalking();
      if (done) done();
    }
  }, 22);
}

/* ---------------- gửi tin nhắn ---------------- */

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  const text = input.value.trim();
  if (!text || pending) return;

  wake();
  input.value = "";
  addBubble("user", text);
  history.push({ role: "user", content: text });

  pending = true;
  sendBtn.disabled = true;
  setMood("pondering");
  const indicator = addTypingIndicator();

  try {
    const res = await fetch("/api/chat", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ messages: history }),
    });
    const data = await res.json();
    indicator.remove();

    if (!res.ok) {
      history.pop(); // để có thể gửi lại
      setMood("sad");
      addBubble("error", data.error || "Có lỗi xảy ra, thử lại nha.");
      return;
    }

    history.push({ role: "assistant", content: JSON.stringify(data) });
    setMood(data.emotion);
    const bubble = addBubble("miu", "");
    typewrite(bubble, data.message);
    speak(data.message);
  } catch {
    indicator.remove();
    history.pop();
    setMood("sad");
    addBubble("error", "Không kết nối được tới server. Server có đang chạy không?");
  } finally {
    pending = false;
    sendBtn.disabled = false;
    input.focus();
  }
});

/* ---------------- reset ---------------- */

resetBtn.addEventListener("click", () => {
  history = [];
  messagesEl.innerHTML = "";
  speechSynthesis.cancel();
  speaking = false;
  greet();
});

/* ---------------- bảng thử cảm xúc ---------------- */

const moodToggle = document.getElementById("mood-toggle");
const moodPanel = document.getElementById("mood-panel");

(function buildMoodPanel() {
  for (const [group, label] of Object.entries(GROUP_LABELS)) {
    const title = document.createElement("div");
    title.className = "mood-group-title";
    title.textContent = label;
    moodPanel.appendChild(title);

    const chips = document.createElement("div");
    chips.className = "mood-chips";
    for (const [name, def] of Object.entries(EMOTIONS)) {
      if (def.group !== group) continue;
      const chip = document.createElement("button");
      chip.type = "button";
      chip.className = "mood-chip";
      chip.dataset.mood = name;
      chip.textContent = name;
      chip.title = def.status;
      chip.addEventListener("click", () => {
        lastActivity = Date.now();
        setMood(name);
      });
      chips.appendChild(chip);
    }
    moodPanel.appendChild(chips);
  }
})();

moodToggle.addEventListener("click", (e) => {
  e.stopPropagation();
  moodPanel.classList.toggle("hidden");
});

/* ---------------- khởi động ---------------- */

function greet() {
  setMood(GREETING.emotion);
  const bubble = addBubble("miu", "");
  typewrite(bubble, GREETING.message);
}

greet();
input.focus();
