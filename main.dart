import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ====================== ДАННЫЕ ======================
class MapDef {
  final String name, emoji;
  final Color color;
  final List<String> stations;
  const MapDef(this.name, this.emoji, this.color, this.stations);
}

const maps = <MapDef>[
  MapDef('Ананасовая ферма', '🌴', Color(0xFF7CB342), [
    'Грядка', 'Лейка', 'Компост', 'Теплица', 'Скворечник', 'Колодец', 'Пугало',
    'Мельница', 'Трактор', 'Пасека', 'Амбар', 'Оранжерея', 'Рынок', 'Погреб', 'Агрокомбинат'
  ]),
  MapDef('Солнечный пляж', '🏖️', Color(0xFF29B6F6), [
    'Шезлонг', 'Зонтик', 'Ларёк с соком', 'Сёрф-школа', 'Пирс', 'Маяк', 'Яхта',
    'Бар на пляже', 'Дайвинг-центр', 'Отель', 'Аквапарк', 'Порт', 'Казино', 'Остров', 'Курорт'
  ]),
  MapDef('Ананас-Сити', '🏙️', Color(0xFF78909C), [
    'Ларёк', 'Кафе', 'Магазин', 'Пекарня', 'Автомойка', 'Банк', 'Офис',
    'Кинотеатр', 'ТЦ', 'Метро', 'Стадион', 'Небоскрёб', 'Биржа', 'Телебашня', 'Мегакорпорация'
  ]),
  MapDef('Космопорт', '🚀', Color(0xFF5E35B1), [
    'Антенна', 'Спутник', 'Ракетка', 'Лаборатория', 'Телескоп', 'Луноход', 'Станция МКС',
    'Звёздолёт', 'Портал', 'Колония', 'Терраформер', 'Сфера Дайсона', 'Чёрная дыра', 'Галактика', 'Ананас-вселенная'
  ]),
  MapDef('Огненный вулкан', '🌋', Color(0xFFE64A19), [
    'Костёр', 'Кузня', 'Лавовый ручей', 'Шахта', 'Плавильня', 'Драконье яйцо', 'Гейзер',
    'Магма-насос', 'Храм огня', 'Дракон', 'Кристальная жила', 'Феникс', 'Ядро вулкана', 'Огненный трон', 'Сердце планеты'
  ]),
];

const clickNames = [
  'Сильный палец', 'Перчатки', 'Двойной тап', 'Ананасовый кулак', 'Турбо-клик',
  'Золотой палец', 'Молот', 'Сила брата', 'Мега-тап', 'Божественный клик'
];

const hairs = [
  ['Классика', 0.0], ['Ирокез', 300.0], ['Афро', 2000.0], ['Пучок', 15000.0],
  ['Кепка', 1e5], ['Помпадур', 1e6], ['Корона', 1e8],
];
const pets = [
  ['🐶 Пёс', 500.0], ['🐱 Кот', 2000.0], ['🐤 Цыплёнок', 8000.0], ['🦜 Попугай', 5e4],
  ['🐒 Обезьяна', 3e5], ['🧑‍🌾 Фермер', 1e6], ['🤖 Робот', 1e7], ['🦄 Единорог', 1e9],
];
const houses = [
  ['🛖 Шалаш', 1000.0], ['🏠 Домик', 1e4], ['🏡 Усадьба', 1e5],
  ['🏰 Замок', 1e7], ['🛸 База НЛО', 1e9], ['🏯 Дворец', 1e11],
];

String fmt(double v) {
  if (v < 1000) return v.toStringAsFixed(v < 10 && v != v.floorToDouble() ? 1 : 0);
  const s = ['', 'K', 'M', 'B', 'T', 'Qa', 'Qi', 'Sx', 'Sp', 'Oc', 'No', 'Dc'];
  var i = 0;
  while (v >= 1000 && i < s.length - 1) {
    v /= 1000;
    i++;
  }
  return '${v.toStringAsFixed(2)}${s[i]}';
}

// ====================== ИГРА ======================
class Game extends ChangeNotifier {
  double score = 0;
  int cur = 0, unlocked = 1, hair = 0;
  Map<String, int> st = {};
  Set<String> up = {};
  Set<int> ownHair = {0}, ownPets = {}, ownHouses = {};

  static double mapCost(int m) => 5000.0 * pow(1000, m - 1);
  static double stBase(int m, int i) => (0.2 * pow(2.5, i) * pow(40, m)).toDouble();
  static double stCost(int m, int i, int n) =>
      (15 * pow(2.8, i) * pow(40, m) * pow(1.15, n)).toDouble();
  // чётные j = улучшение клика, нечётные = буст станции
  static double upCost(int m, int j) =>
      ((j.isEven ? 50 : 200) * pow(4, j ~/ 2) * pow(40, m)).toDouble();
  static double clickAdd(int m, int j) => (pow(2.2, j ~/ 2) * pow(30, m)).toDouble();
  static int boostStation(int j) => ((j ~/ 2) * 3) % 15;

  double mult(int m, int i) {
    var c = 0;
    for (var j = 1; j < 20; j += 2) {
      if (up.contains('$m:$j') && boostStation(j) == i) c++;
    }
    return pow(2, c).toDouble();
  }

  double get income {
    double t = 0;
    for (var m = 0; m < maps.length; m++) {
      for (var i = 0; i < 15; i++) {
        final n = st['$m:$i'] ?? 0;
        if (n > 0) t += n * stBase(m, i) * mult(m, i);
      }
    }
    return t;
  }

  double get click {
    double c = 1;
    for (var m = 0; m < maps.length; m++) {
      for (var j = 0; j < 20; j += 2) {
        if (up.contains('$m:$j')) c += clickAdd(m, j);
      }
    }
    return c;
  }

  void tick() {
    score += income / 10;
    notifyListeners();
  }

  void tap() {
    score += click;
    notifyListeners();
  }

  bool spend(double c) {
    if (score < c) return false;
    score -= c;
    notifyListeners();
    return true;
  }

  void buyStation(int m, int i) {
    final n = st['$m:$i'] ?? 0;
    if (spend(stCost(m, i, n))) st['$m:$i'] = n + 1;
  }

  void buyUp(int m, int j) {
    if (!up.contains('$m:$j') && spend(upCost(m, j))) up.add('$m:$j');
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    p.setString(
        'save',
        jsonEncode({
          's': score, 'c': cur, 'u': unlocked, 'h': hair, 'st': st, 'up': up.toList(),
          'oh': ownHair.toList(), 'op': ownPets.toList(), 'ohs': ownHouses.toList(),
        }));
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('save');
    if (raw == null) return;
    final d = jsonDecode(raw);
    score = (d['s'] as num).toDouble();
    cur = d['c'];
    unlocked = d['u'];
    hair = d['h'];
    st = Map<String, int>.from(d['st']);
    up = Set<String>.from(d['up']);
    ownHair = Set<int>.from(d['oh']);
    ownPets = Set<int>.from(d['op']);
    ownHouses = Set<int>.from(d['ohs']);
  }
}

final g = Game();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await g.load();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));
}

// ====================== АНАНАС (рисунок) ======================
class Pine extends CustomPainter {
  final int hair;
  Pine(this.hair);

  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 200, s.height / 260);
    Paint f(int col) => Paint()..color = Color(col);
    final body = Rect.fromCenter(center: const Offset(100, 160), width: 150, height: 180);

    // классика: листья
    if (hair == 0) {
      for (final a in [-0.7, -0.35, 0.0, 0.35, 0.7]) {
        c.save();
        c.translate(100, 80);
        c.rotate(a);
        c.drawOval(Rect.fromCenter(center: const Offset(0, -35), width: 26, height: 90),
            f(a == 0 ? 0xFF1B7A2E : 0xFF2E9E3F));
        c.restore();
      }
    }
    // тело
    c.drawOval(body, f(0xFFF9C22E));
    c.save();
    c.clipPath(Path()..addOval(body));
    final line = Paint()
      ..color = const Color(0xFFD08A00)
      ..strokeWidth = 2;
    for (double k = -200; k < 300; k += 26) {
      c.drawLine(Offset(k, 60), Offset(k + 180, 260), line);
      c.drawLine(Offset(k + 180, 60), Offset(k, 260), line);
    }
    c.restore();
    c.drawOval(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFF9A6200));

    // причёски
    switch (hair) {
      case 1: // ирокез
        c.drawPath(
            Path()
              ..moveTo(72, 92)..lineTo(76, 35)..lineTo(88, 72)..lineTo(100, 8)
              ..lineTo(112, 72)..lineTo(124, 35)..lineTo(128, 92)..close(),
            f(0xFFFF4081));
        break;
      case 2: // афро
        for (final o in [[68, 78, 30.0], [132, 78, 30.0], [85, 48, 32.0], [115, 48, 32.0], [100, 62, 34.0]]) {
          c.drawCircle(Offset(o[0] as double, o[1] as double), o[2] as double, f(0xFF4E342E));
        }
        break;
      case 3: // пучок
        c.drawOval(Rect.fromCenter(center: const Offset(100, 84), width: 116, height: 40), f(0xFF8E24AA));
        c.drawCircle(const Offset(100, 50), 22, f(0xFF8E24AA));
        c.drawCircle(const Offset(100, 50), 8, f(0xFFBA68C8));
        break;
      case 4: // кепка
        c.drawArc(Rect.fromCenter(center: const Offset(100, 90), width: 140, height: 100),
            pi, pi, true, f(0xFF1E88E5));
        c.drawRRect(RRect.fromLTRBR(95, 82, 170, 95, const Radius.circular(7)), f(0xFF0D47A1));
        c.drawCircle(const Offset(100, 42), 6, f(0xFFFFFFFF));
        break;
      case 5: // помпадур
        c.drawOval(Rect.fromCenter(center: const Offset(108, 58), width: 120, height: 62), f(0xFF212121));
        c.drawOval(Rect.fromCenter(center: const Offset(70, 88), width: 24, height: 44), f(0xFF212121));
        c.drawOval(Rect.fromCenter(center: const Offset(100, 50), width: 70, height: 20), f(0xFF424242));
        break;
      case 6: // корона
        c.drawPath(
            Path()
              ..moveTo(62, 92)..lineTo(62, 40)..lineTo(84, 64)..lineTo(100, 28)
              ..lineTo(116, 64)..lineTo(138, 40)..lineTo(138, 92)..close(),
            f(0xFFFFC107));
        for (final x in [62.0, 100.0, 138.0]) {
          c.drawCircle(Offset(x, x == 100 ? 28 : 40), 6, f(0xFFE53935));
        }
        break;
    }

    // лицо
    c.drawCircle(const Offset(75, 150), 14, f(0xFFFFFFFF));
    c.drawCircle(const Offset(125, 150), 14, f(0xFFFFFFFF));
    c.drawCircle(const Offset(78, 152), 7, f(0xFF212121));
    c.drawCircle(const Offset(128, 152), 7, f(0xFF212121));
    c.drawCircle(const Offset(80, 149), 2.5, f(0xFFFFFFFF));
    c.drawCircle(const Offset(130, 149), 2.5, f(0xFFFFFFFF));
    c.drawCircle(const Offset(58, 178), 9, Paint()..color = const Color(0x66FF5252));
    c.drawCircle(const Offset(142, 178), 9, Paint()..color = const Color(0x66FF5252));
    c.drawArc(Rect.fromCenter(center: const Offset(100, 175), width: 46, height: 36), 0.2, 2.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF5D3600));
    c.restore();
  }

  @override
  bool shouldRepaint(Pine o) => o.hair != hair;
}

Widget pine(double w, int hair) =>
    SizedBox(width: w, height: w * 1.3, child: CustomPaint(painter: Pine(hair)));

// ====================== ГЛАВНЫЙ ЭКРАН ======================
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  late Timer t1, t2;

  @override
  void initState() {
    super.initState();
    t1 = Timer.periodic(const Duration(milliseconds: 100), (_) => g.tick());
    t2 = Timer.periodic(const Duration(seconds: 5), (_) => g.save());
  }

  @override
  void dispose() {
    t1.cancel();
    t2.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: g,
      builder: (_, __) {
        final tabs = [const ClickTab(), const StationsTab(), const UpgradesTab(), const WorldTab()];
        return Scaffold(
          appBar: AppBar(
            backgroundColor: maps[g.cur].color,
            title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('🍍 ${fmt(g.score)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('${fmt(g.income)}/сек  •  ${fmt(g.click)}/клик',
                  style: const TextStyle(fontSize: 12)),
            ]),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const AccessoriesPage())),
                icon: const Icon(Icons.checkroom, color: Colors.white),
                label: const Text('Аксессуары', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
          body: tabs[tab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.touch_app), label: 'Клик'),
              NavigationDestination(icon: Icon(Icons.factory), label: 'Станции'),
              NavigationDestination(icon: Icon(Icons.upgrade), label: 'Улучшения'),
              NavigationDestination(icon: Icon(Icons.map), label: 'Карта мира'),
            ],
          ),
        );
      },
    );
  }
}

// ====================== КЛИК ======================
class ClickTab extends StatefulWidget {
  const ClickTab({super.key});
  @override
  State<ClickTab> createState() => _ClickTabState();
}

class _ClickTabState extends State<ClickTab> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final m = maps[g.cur];
    return Container(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [m.color.withOpacity(.35), m.color])),
      child: Column(children: [
        const SizedBox(height: 8),
        Text('${m.emoji} ${m.name}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Wrap(children: [for (final h in g.ownHouses) Text(houses[h][0].toString().split(' ')[0], style: const TextStyle(fontSize: 38))]),
        Expanded(
          child: Center(
            child: GestureDetector(
              onTapDown: (_) {
                g.tap();
                setState(() => pressed = true);
              },
              onTapUp: (_) => setState(() => pressed = false),
              onTapCancel: () => setState(() => pressed = false),
              child: AnimatedScale(
                  scale: pressed ? .9 : 1,
                  duration: const Duration(milliseconds: 80),
                  child: pine(230, g.hair)),
            ),
          ),
        ),
        Wrap(children: [for (final p in g.ownPets) Text(pets[p][0].toString().split(' ')[0], style: const TextStyle(fontSize: 36))]),
        const SizedBox(height: 14),
      ]),
    );
  }
}

// ====================== СПИСКИ ======================
Widget tile(String title, String sub, double cost, VoidCallback? onTap, {bool done = false}) {
  return Card(
    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    child: ListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(sub),
      trailing: done
          ? const Icon(Icons.check_circle, color: Colors.green)
          : ElevatedButton(
              onPressed: g.score >= cost ? onTap : null, child: Text('🍍 ${fmt(cost)}')),
    ),
  );
}

class StationsTab extends StatelessWidget {
  const StationsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final m = g.cur;
    return ListView.builder(
      itemCount: 15,
      itemBuilder: (_, i) {
        final n = g.st['$m:$i'] ?? 0;
        final inc = Game.stBase(m, i) * g.mult(m, i);
        return tile('${maps[m].stations[i]}  (x$n)', '+${fmt(inc)}/сек за штуку',
            Game.stCost(m, i, n), () => g.buyStation(m, i));
      },
    );
  }
}

class UpgradesTab extends StatelessWidget {
  const UpgradesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final m = g.cur;
    return ListView.builder(
      itemCount: 20,
      itemBuilder: (_, j) {
        final k = j ~/ 2;
        final String title, sub;
        if (j.isEven) {
          title = '${clickNames[k]} (${maps[m].name})';
          sub = '+${fmt(Game.clickAdd(m, j))} к клику';
        } else {
          final s = maps[m].stations[Game.boostStation(j)];
          title = 'Буст: $s';
          sub = 'Доход станции «$s» x2';
        }
        return tile(title, sub, Game.upCost(m, j), () => g.buyUp(m, j),
            done: g.up.contains('$m:$j'));
      },
    );
  }
}

// ====================== КАРТА МИРА ======================
class WorldTab extends StatefulWidget {
  const WorldTab({super.key});
  @override
  State<WorldTab> createState() => _WorldTabState();
}

class _WorldTabState extends State<WorldTab> with SingleTickerProviderStateMixin {
  static const nodes = [Offset(.2, .88), Offset(.75, .70), Offset(.25, .50), Offset(.75, .30), Offset(.45, .10)];
  late AnimationController c;
  double pos = 0;
  bool moving = false;

  @override
  void initState() {
    super.initState();
    pos = g.cur.toDouble();
    c = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Offset at(double p) {
    final i = p.floor().clamp(0, 3);
    return Offset.lerp(nodes[i], nodes[i + 1], p - i)!;
  }

  Future<void> go(int to) async {
    if (moving || to == g.cur) return;
    if (to >= g.unlocked) {
      if (to != g.unlocked) return;
      final cost = Game.mapCost(to);
      final ok = await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
                title: Text('${maps[to].emoji} ${maps[to].name}'),
                content: Text('Открыть новую карту за 🍍 ${fmt(cost)}?\nВсе твои улучшения останутся с тобой.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Нет')),
                  TextButton(
                      onPressed: () => Navigator.pop(d, g.score >= cost),
                      child: Text(g.score >= cost ? 'Купить' : 'Не хватает')),
                ],
              ));
      if (ok != true || !g.spend(cost)) return;
      g.unlocked = to + 1;
    }
    final from = g.cur.toDouble();
    moving = true;
    c.duration = Duration(milliseconds: (900 * (to - from).abs()).round());
    c.addListener(() => setState(() => pos = from + (to - from) * c.value));
    await c.forward(from: 0);
    c.clearListeners();
    moving = false;
    g.cur = to;
    g.notifyListeners();
    g.save();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF8BC34A),
      child: LayoutBuilder(builder: (_, box) {
        final w = box.maxWidth, h = box.maxHeight;
        Offset px(Offset o) => Offset(o.dx * w, o.dy * h);
        final p = px(at(pos));
        final bob = moving ? sin(pos * 40) * 4 : 0.0;
        return Stack(children: [
          CustomPaint(size: Size(w, h), painter: PathPainter([for (final n in nodes) px(n)])),
          for (var i = 0; i < maps.length; i++)
            Positioned(
              left: px(nodes[i]).dx - 40,
              top: px(nodes[i]).dy - 40,
              child: GestureDetector(
                onTap: () => go(i),
                child: SizedBox(
                  width: 80,
                  child: Column(children: [
                    CircleAvatar(
                        radius: 30,
                        backgroundColor: i < g.unlocked ? maps[i].color : Colors.grey,
                        child: Text(i < g.unlocked ? maps[i].emoji : '🔒',
                            style: const TextStyle(fontSize: 28))),
                    Text(maps[i].name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            ),
          Positioned(left: p.dx - 22, top: p.dy - 70 + bob, child: pine(44, g.hair)),
        ]);
      }),
    );
  }
}

class PathPainter extends CustomPainter {
  final List<Offset> pts;
  PathPainter(this.pts);
  @override
  void paint(Canvas c, Size s) {
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    c.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFD7B27A));
    c.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFFFFF3D0));
  }

  @override
  bool shouldRepaint(PathPainter o) => false;
}

// ====================== АКСЕССУАРЫ ======================
class AccessoriesPage extends StatelessWidget {
  const AccessoriesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: ListenableBuilder(
        listenable: g,
        builder: (_, __) => Scaffold(
          appBar: AppBar(
            title: Text('Аксессуары  🍍 ${fmt(g.sco
