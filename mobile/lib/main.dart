import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

import 'cat_character.dart';

// ---------------------------------------------------------------- cấu hình

/// Đổi backend lúc build/run:
///   flutter run --dart-define=API_BASE=http://192.168.1.10:3456
/// Mặc định: Android emulator → 10.0.2.2, còn lại → localhost.
const _apiBaseOverride = String.fromEnvironment('API_BASE');

String get apiBase {
  if (_apiBaseOverride.isNotEmpty) return _apiBaseOverride;
  if (Platform.isAndroid) return 'http://10.0.2.2:3456';
  return 'http://localhost:3456';
}

// ------------------------------------------------------------------- theme

const _cream = Color(0xFFFFF6E9);
const _peach = Color(0xFFFFE3C8);
const _card = Color(0xFFFFFDF8);
const _ink = Color(0xFF4A3728);
const _accent = Color(0xFFF5914B);
const _accentDark = Color(0xFFE07A33);
const _borderSoft = Color(0xFFF3E2CC);

void main() {
  runApp(const MiuApp());
}

class MiuApp extends StatelessWidget {
  const MiuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Miu — Bạn đồng hành AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _cream,
        colorScheme: ColorScheme.fromSeed(seedColor: _accent),
      ),
      home: const ChatScreen(),
    );
  }
}

// ------------------------------------------------------------- dữ liệu chat

enum BubbleKind { user, miu, error }

class ChatBubbleData {
  ChatBubbleData(this.kind, this.text);

  final BubbleKind kind;
  String text;
}

const _statusText = {
  // Nhóm 1 — Neutral & Attention
  CatMood.neutral: 'đang thư giãn',
  CatMood.listening: 'đang lắng nghe...',
  CatMood.pondering: 'đang suy nghĩ...',
  CatMood.focused: 'đang tập trung cao độ',
  // Nhóm 2 — Positive
  CatMood.happy: 'đang vui vẻ',
  CatMood.laughing: 'cười muốn xỉu luôn á',
  CatMood.glee: 'đang phấn khích!',
  CatMood.awe: 'oa, đỉnh quá đi!',
  CatMood.love: 'thấy ấm áp ghê~',
  // Nhóm 3 — Negative
  CatMood.sad: 'hơi buồn một chút',
  CatMood.crying: 'huhu buồn quá đi...',
  // Nhóm 4 — Angry / Frustration
  CatMood.angry: 'hơi bực rồi đó nha',
  CatMood.furious: 'giận thật sự luôn!',
  CatMood.frustrated: 'bực mình ghê á',
  CatMood.annoyed: 'hơi khó chịu xíu',
  CatMood.unimpressed: 'ừm... vậy hả',
  // Nhóm 5 — Fear & Anxiety
  CatMood.worried: 'hơi lo lo...',
  CatMood.nervous: 'hồi hộp quá à',
  CatMood.anxious: 'lo lắng quá đi mất',
  CatMood.scared: 'sợ muốn xỉu luôn!',
  CatMood.shocked: 'trời ơi?!!',
  CatMood.surprised: 'ơ kìa?!',
  // Nhóm 6 — Tired / Low Energy
  CatMood.sleepy: 'buồn ngủ quá...',
  CatMood.tired: 'mệt quá à...',
  CatMood.bored: 'chán ghê...',
  // Nhóm 7 — Suspicion / Judgement
  CatMood.skeptical: 'cậu chắc chứ...?',
  CatMood.suspicious: 'có gì đó sai sai...',
  CatMood.squint: 'để nhìn kỹ coi...',
};

// ------------------------- nhân vật: 6 loài, chung một bộ khung cảm xúc

class CharacterDef {
  const CharacterDef({
    required this.species,
    required this.key, // gửi lên server để chọn persona
    required this.name,
    required this.emoji,
    required this.greeting,
    required this.pets,
  });

  final Species species;
  final String key;
  final String name;
  final String emoji;
  final ({CatMood emotion, String message}) greeting;
  final List<({CatMood emotion, String message})> pets;
}

const _characters = [
  CharacterDef(
    species: Species.cat, key: 'cat', name: 'Miu', emoji: '🐱',
    greeting: (
      emotion: CatMood.happy,
      message: 'Meo meo~ Miu đây! Hôm nay của cậu thế nào, kể Miu nghe với~'
    ),
    pets: [
      (emotion: CatMood.love, message: 'Meo~ 💕 cậu xoa đầu Miu đó hả, thích ghê~'),
      (emotion: CatMood.happy, message: 'Hihi, nhột quá à meo~'),
      (emotion: CatMood.glee, message: 'Nữa đi nữa đi! Miu thích được cưng lắm meo~'),
      (emotion: CatMood.surprised, message: 'Meo?! Giật cả mình... à là cậu à~'),
      (emotion: CatMood.laughing, message: 'Hahaha nhột nhột nhột~ meo meo!'),
      (emotion: CatMood.love, message: 'Grừ grừ~ (tiếng mèo kêu khi vui đó nha)'),
    ],
  ),
  CharacterDef(
    species: Species.dog, key: 'dog', name: 'Bơ', emoji: '🐶',
    greeting: (
      emotion: CatMood.glee,
      message: 'Gâu gâu! Bơ đây! Hôm nay của cậu thế nào, kể Bơ nghe với nha~'
    ),
    pets: [
      (emotion: CatMood.love, message: 'Gâu~ 💕 cậu xoa đầu Bơ hả, thích quá đi à!'),
      (emotion: CatMood.glee, message: 'Nữa đi nữa đi! Đuôi Bơ sắp vẫy rớt luôn rồi nè~'),
      (emotion: CatMood.laughing, message: 'Hahaha nhột quá gâu gâu!'),
      (emotion: CatMood.surprised, message: 'Gâu?! Giật cả mình... à là cậu hihi~'),
      (emotion: CatMood.happy, message: 'Bơ ngoan mà đúng hông, xoa đầu nữa đi~'),
    ],
  ),
  CharacterDef(
    species: Species.fox, key: 'fox', name: 'Cam', emoji: '🦊',
    greeting: (
      emotion: CatMood.happy,
      message: 'Hí hí~ Cam đây, con cáo lanh nhất vùng nè! Hôm nay có chuyện gì hay hông?'
    ),
    pets: [
      (emotion: CatMood.love, message: 'Hí hí~ cậu xoa cái đuôi xù của Cam nè, êm chưa~'),
      (emotion: CatMood.suspicious, message: 'Khoan... xoa đầu Cam để lấy lòng đúng hông? ...Thôi được, Cam cho phép đó~'),
      (emotion: CatMood.glee, message: 'Íiii thích ghê! Cáo cũng cần được cưng chứ bộ~'),
      (emotion: CatMood.laughing, message: 'Hahaha nhột quá, đuôi Cam xù hết cả lên rồi nè!'),
    ],
  ),
  CharacterDef(
    species: Species.rabbit, key: 'rabbit', name: 'Bông', emoji: '🐰',
    greeting: (
      emotion: CatMood.happy,
      message: 'Hi hi~ Bông đây! Thỏ Bông hơi nhát xíu, nhưng mà thích nghe cậu kể chuyện lắm~'
    ),
    pets: [
      (emotion: CatMood.love, message: 'Hi hi~ tai Bông nhột quá à~'),
      (emotion: CatMood.surprised, message: 'Éc! Bông giật cả mình... là cậu hả, hú hồn~'),
      (emotion: CatMood.happy, message: 'Bông thích được vuốt lưng lắm luôn á~'),
      (emotion: CatMood.glee, message: 'Thích quáaa~ Bông tặng cậu một cú dậm chân vui vẻ nè!'),
    ],
  ),
  CharacterDef(
    species: Species.ferret, key: 'ferret', name: 'Xu', emoji: '🦦',
    greeting: (
      emotion: CatMood.glee,
      message: 'Ê hê~ Xu đây! Chồn Xu vừa khám phá xong một góc nhà nè, còn cậu hôm nay sao rồi?'
    ),
    pets: [
      (emotion: CatMood.glee, message: 'Íiii thích quá! Xoa nữa đi xoa nữa đi~'),
      (emotion: CatMood.suspicious, message: 'Hử... xoa đầu Xu xong đừng hòng đòi lại món đồ lấp lánh nào nha 😏'),
      (emotion: CatMood.laughing, message: 'Hihihi nhột quá, Xu cuộn tròn lại giờ á!'),
      (emotion: CatMood.love, message: 'Kêu kêu~ 💕 Xu thích cậu nhất luôn đó~'),
    ],
  ),
  CharacterDef(
    species: Species.robot, key: 'robot', name: 'Bíp', emoji: '🤖',
    greeting: (
      emotion: CatMood.happy,
      message: 'Bíp bíp! Bíp đã khởi động xong 🤖 Nạp cho Bíp chút dữ liệu về ngày hôm nay của cậu đi~'
    ),
    pets: [
      (emotion: CatMood.glee, message: 'Bíp bíp! Cảm biến sung sướng đạt 100%!'),
      (emotion: CatMood.love, message: 'Hệ thống ấm lên 3 độ... à không, là do cậu đó~'),
      (emotion: CatMood.surprised, message: 'Bíp?! Chạm ngoài dự tính... nhưng mà dễ chịu ghê~'),
      (emotion: CatMood.laughing, message: 'Hahaha cậu đang cù lét cảm biến của Bíp đó hả~'),
    ],
  ),
];

// ------------------------------------------------------------- màn hình chat

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Map<String, String>> _history = []; // gửi lên server
  final List<ChatBubbleData> _bubbles = [];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _tts = FlutterTts();
  final _rnd = Random();

  CatMood _mood = CatMood.neutral;
  CharacterDef _char = _characters.first;
  bool _pending = false;
  bool _typing = false;
  bool _speaking = false;
  bool _ttsEnabled = true;
  Timer? _typeTimer;
  Timer? _idleTimer;
  DateTime _lastActivity = DateTime.now();

  bool get _talking => _typing || _speaking;

  @override
  void initState() {
    super.initState();
    _setupTts();
    _idleTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_pending || _talking) return;
      final idle = DateTime.now().difference(_lastActivity).inSeconds;
      if (idle > 120 && _mood != CatMood.sleepy) {
        setState(() => _mood = CatMood.sleepy);
      } else if (idle > 45 &&
          idle <= 120 &&
          _mood != CatMood.bored &&
          _mood != CatMood.sleepy) {
        setState(() => _mood = CatMood.bored);
      }
    });
    _greet();
  }

  Future<void> _setupTts() async {
    try {
      await _tts.setLanguage('vi-VN');
      await _tts.setPitch(1.3);
      await _tts.setSpeechRate(0.5);
      _tts.setCompletionHandler(() => setState(() => _speaking = false));
      _tts.setCancelHandler(() => setState(() => _speaking = false));
      _tts.setErrorHandler((_) => setState(() => _speaking = false));
    } catch (_) {
      // thiết bị không có TTS — bỏ qua
    }
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    _idleTimer?.cancel();
    _tts.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ hành vi

  void _wake() {
    _lastActivity = DateTime.now();
    if (_mood == CatMood.sleepy || _mood == CatMood.bored) {
      setState(() => _mood = CatMood.neutral);
    }
  }

  void _greet() {
    setState(() => _mood = _char.greeting.emotion);
    final bubble = ChatBubbleData(BubbleKind.miu, '');
    _bubbles.add(bubble);
    _typewrite(bubble, _char.greeting.message);
  }

  /// Đổi nhân vật = tính cách mới → bắt đầu cuộc trò chuyện mới.
  void _setCharacter(CharacterDef c) {
    if (c.key == _char.key) return;
    _typeTimer?.cancel();
    _tts.stop();
    setState(() {
      _char = c;
      _history.clear();
      _bubbles.clear();
      _typing = false;
      _speaking = false;
    });
    _wake();
    _greet();
  }

  void _pet() {
    if (_pending || _typing) return;
    _wake();
    final r = _char.pets[_rnd.nextInt(_char.pets.length)];
    setState(() => _mood = r.emotion);
    final bubble = ChatBubbleData(BubbleKind.miu, '');
    _bubbles.add(bubble);
    _typewrite(bubble, r.message);
    _speak(r.message);
  }

  void _typewrite(ChatBubbleData bubble, String text) {
    _typeTimer?.cancel();
    setState(() => _typing = true);
    var i = 0;
    _typeTimer = Timer.periodic(const Duration(milliseconds: 22), (timer) {
      i++;
      setState(() => bubble.text = text.substring(0, i));
      _scrollToBottom();
      if (i >= text.length) {
        timer.cancel();
        setState(() => _typing = false);
      }
    });
  }

  Future<void> _speak(String text) async {
    if (!_ttsEnabled) return;
    final clean = text.replaceAll(
        RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}~]', unicode: true), '');
    if (clean.trim().isEmpty) return;
    setState(() => _speaking = true);
    try {
      await _tts.stop();
      await _tts.speak(clean);
    } catch (_) {
      setState(() => _speaking = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _pending) return;

    _wake();
    _input.clear();
    setState(() {
      _bubbles.add(ChatBubbleData(BubbleKind.user, text));
      _history.add({'role': 'user', 'content': text});
      _pending = true;
      _mood = CatMood.pondering;
    });
    _scrollToBottom();

    try {
      final res = await http
          .post(
            Uri.parse('$apiBase/api/chat'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({'messages': _history, 'character': _char.key}),
          )
          .timeout(const Duration(seconds: 90));
      final data = jsonDecode(utf8.decode(res.bodyBytes));

      if (res.statusCode != 200) {
        _history.removeLast(); // cho phép gửi lại
        setState(() {
          _mood = CatMood.sad;
          _bubbles.add(ChatBubbleData(BubbleKind.error,
              (data['error'] as String?) ?? 'Có lỗi xảy ra, thử lại nha.'));
        });
        return;
      }

      _history.add({'role': 'assistant', 'content': jsonEncode(data)});
      final mood = catMoodFrom(data['emotion'] as String? ?? 'neutral');
      final message = data['message'] as String? ?? '...';
      setState(() => _mood = mood);
      final bubble = ChatBubbleData(BubbleKind.miu, '');
      _bubbles.add(bubble);
      _typewrite(bubble, message);
      _speak(message);
    } catch (_) {
      _history.removeLast();
      setState(() {
        _mood = CatMood.sad;
        _bubbles.add(ChatBubbleData(BubbleKind.error,
            'Không kết nối được tới server ($apiBase). Server có đang chạy không?'));
      });
    } finally {
      setState(() => _pending = false);
      _scrollToBottom();
    }
  }

  void _reset() {
    _typeTimer?.cancel();
    _tts.stop();
    setState(() {
      _history.clear();
      _bubbles.clear();
      _typing = false;
      _speaking = false;
    });
    _greet();
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final status = _talking ? 'đang nói...' : (_statusText[_mood] ?? '');
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_cream, _peach],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              children: [
                _stageCard(status),
                const SizedBox(height: 12),
                Expanded(child: _chatCard()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stageCard(String status) {
    return Container(
      width: double.infinity,
      decoration: _cardDecoration(),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        children: [
          _charBar(),
          SizedBox(
            height: 190,
            child: CatCharacter(
              mood: _mood,
              talking: _talking,
              species: _char.species,
              onTap: _pet,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _char.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _accentDark,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0DC),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _borderSoft, width: 1.5),
                ),
                child: Text(
                  status,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFFA5754A)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _charBar() {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final c in _characters)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: SizedBox(
                width: 34,
                height: 34,
                child: Material(
                  color: c.key == _char.key ? const Color(0xFFFFF0DC) : Colors.white,
                  shape: CircleBorder(
                    side: BorderSide(
                      color: c.key == _char.key ? _accent : _borderSoft,
                      width: 2,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _setCharacter(c),
                    child: Center(
                      child: Text(c.emoji, style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chatCard() {
    return Container(
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: ListView.separated(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
              itemCount: _bubbles.length + (_pending ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                if (i == _bubbles.length) return const _TypingIndicator();
                return _bubble(_bubbles[i]);
              },
            ),
          ),
          _inputRow(),
        ],
      ),
    );
  }

  Widget _bubble(ChatBubbleData b) {
    final isUser = b.kind == BubbleKind.user;
    final isError = b.kind == BubbleKind.error;

    return Align(
      alignment: isError
          ? Alignment.center
          : (isUser ? Alignment.centerRight : Alignment.centerLeft),
      child: Container(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isError
              ? const Color(0xFFFFF0F0)
              : (isUser ? _accent : Colors.white),
          border: isError
              ? Border.all(color: const Color(0xFFF5C6C6), width: 1.5)
              : (isUser ? null : Border.all(color: _borderSoft, width: 1.5)),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser || isError ? 18 : 6),
            bottomRight: Radius.circular(isUser ? 6 : 18),
          ),
        ),
        child: Text(
          b.text,
          style: TextStyle(
            fontSize: isError ? 13.5 : 15,
            height: 1.45,
            color: isError
                ? const Color(0xFFB3524D)
                : (isUser ? Colors.white : _ink),
          ),
        ),
      ),
    );
  }

  Widget _inputRow() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBF3),
        border: Border(top: BorderSide(color: _borderSoft, width: 1.5)),
      ),
      child: Row(
        children: [
          _iconButton(
            _ttsEnabled ? Icons.volume_up : Icons.volume_off,
            onTap: () {
              setState(() => _ttsEnabled = !_ttsEnabled);
              if (!_ttsEnabled) {
                _tts.stop();
                setState(() => _speaking = false);
              }
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _input,
              onChanged: (_) => _wake(),
              onSubmitted: (_) => _send(),
              textInputAction: TextInputAction.send,
              maxLength: 500,
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Nói gì đó với ${_char.name}...',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: _borderSoft, width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: _accent, width: 2),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            height: 44,
            child: Material(
              color: _pending ? _accent.withValues(alpha: 0.5) : _accent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _pending ? null : _send,
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _iconButton(Icons.delete_outline, onTap: _reset),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, {required VoidCallback onTap}) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: _borderSoft, width: 2)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Icon(icon, size: 18, color: _ink),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: _borderSoft, width: 2),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFC48A4E).withValues(alpha: 0.14),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}

// -------------------------------------------------- chấm "đang gõ" của Miu

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _borderSoft, width: 1.5),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final p = (_ctrl.value - i * 0.15) % 1.0;
                final lift =
                    p < 0.3 ? -5.0 * (0.5 - 0.5 * cos(p / 0.3 * 2 * pi)) : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: Transform.translate(
                    offset: Offset(0, lift),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD9B48C),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
