/* ================== Miu — logic nhân vật & chat ================== */

const cat = document.getElementById("cat");
const statusEl = document.getElementById("status");
const messagesEl = document.getElementById("messages");
const form = document.getElementById("chat-form");
const input = document.getElementById("chat-input");
const sendBtn = document.getElementById("send-btn");
const ttsBtn = document.getElementById("tts-toggle");
const resetBtn = document.getElementById("reset-btn");

const STATUS_TEXT = {
  neutral: "đang thư giãn",
  happy: "đang vui vẻ",
  excited: "đang phấn khích!",
  thinking: "đang suy nghĩ...",
  sad: "hơi buồn một chút",
  surprised: "ơ kìa?!",
  sleepy: "buồn ngủ quá...",
  love: "thấy ấm áp ghê~",
};

const GREETING = { emotion: "happy", message: "Meo meo~ Miu đây! Hôm nay của cậu thế nào, kể Miu nghe với~" };

const PET_REACTIONS = [
  { emotion: "love", message: "Meo~ 💕 cậu xoa đầu Miu đó hả, thích ghê~" },
  { emotion: "happy", message: "Hihi, nhột quá à meo~" },
  { emotion: "excited", message: "Nữa đi nữa đi! Miu thích được cưng lắm meo~" },
  { emotion: "surprised", message: "Meo?! Giật cả mình... à là cậu à~" },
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
  cat.dataset.mood = mood;
  statusEl.textContent = STATUS_TEXT[mood] || STATUS_TEXT.neutral;
}

function setTalking(on) {
  cat.dataset.talking = on ? "1" : "0";
  if (on) statusEl.textContent = "đang nói...";
  else statusEl.textContent = STATUS_TEXT[cat.dataset.mood] || STATUS_TEXT.neutral;
}

function refreshTalking() {
  setTalking(typing || speaking);
}

/* chớp mắt ngẫu nhiên */
(function blinkLoop() {
  const delay = 2500 + Math.random() * 3500;
  setTimeout(() => {
    cat.classList.add("blink");
    setTimeout(() => cat.classList.remove("blink"), 140);
    blinkLoop();
  }, delay);
})();

/* ngủ gật khi không tương tác 60s */
setInterval(() => {
  if (!pending && !typing && !speaking && Date.now() - lastActivity > 60_000 && cat.dataset.mood !== "sleepy") {
    setMood("sleepy");
  }
}, 5000);

function wake() {
  lastActivity = Date.now();
  if (cat.dataset.mood === "sleepy") setMood("neutral");
}

document.addEventListener("pointerdown", wake);
input.addEventListener("input", wake);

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
  setMood("thinking");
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

/* ---------------- khởi động ---------------- */

function greet() {
  setMood(GREETING.emotion);
  const bubble = addBubble("miu", "");
  typewrite(bubble, GREETING.message);
}

greet();
input.focus();
