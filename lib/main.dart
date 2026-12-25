import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'alerts.dart';
import 'edit.dart';
import 'model.dart';

// GOOGLE TEST banner unit ID. REPLACE with your real AdMob ID before release.
// (The test APP ID is in tool/setup_android.py. Replace that too.)
const bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(App(prefs));
  MobileAds.instance.initialize();
}

class App extends StatefulWidget {
  const App(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late bool dark = widget.prefs.getBool('dark') ?? true;

  ThemeData theme(Brightness b) {
    final d = b == Brightness.dark;
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0381FE), brightness: b)
          .copyWith(surface: d ? Colors.black : const Color(0xFFF2F2F7)),
      scaffoldBackgroundColor: d ? Colors.black : const Color(0xFFF2F2F7),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SubGuard',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: Home(widget.prefs, () {
          setState(() => dark = !dark);
          widget.prefs.setBool('dark', dark);
        }),
      );
}

class Home extends StatefulWidget {
  const Home(this.prefs, this.toggleTheme, {super.key});
  final SharedPreferences prefs;
  final VoidCallback toggleTheme;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final List<Sub> subs = [
    for (final j in jsonDecode(widget.prefs.getString('subs') ?? '[]')) Sub.fromJson(j)
  ];
  BannerAd? ad;
  bool adReady = false;

  @override
  void initState() {
    super.initState();
    initAlerts().then((_) => scheduleAlerts(subs));
    ad = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => adReady = true),
        onAdFailedToLoad: (a, _) {
          a.dispose();
          ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    ad?.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() {});
    await widget.prefs.setString('subs', jsonEncode([for (final s in subs) s.toJson()]));
    await scheduleAlerts(subs);
  }

  Future<void> edit([Sub? old]) async {
    final result = await Navigator.push<Sub>(
        context, MaterialPageRoute(builder: (_) => EditPage(old)));
    if (result == null) return;
    subs.removeWhere((s) => s.id == result.id);
    subs.add(result);
    await save();
  }

  Future<bool> confirmDelete(Sub s) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(title: Text('Delete ${s.name}?'), actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ]),
      ) ?? false;

  Widget summary() {
    // Per currency (no offline exchange rates). Trials are not counted.
    final totals = <String, double>{};
    for (final s in subs.where((s) => !s.trial)) {
      totals[s.currency] = (totals[s.currency] ?? 0) + s.monthly;
    }
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Total spending'),
          if (totals.isEmpty) const Text('0.00', style: TextStyle(fontSize: 32)),
          for (final t in totals.entries) ...[
            Text('${t.key} ${t.value.toStringAsFixed(2)} / month',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            Text('${t.key} ${(t.value * 12).toStringAsFixed(2)} / year'),
          ],
        ]),
      ),
    );
  }

  Widget tile(Sub s) {
    final (icon, color) = services[s.service] ?? services['Custom']!;
    final due = s.upcoming(1).first;
    final ended = due.isBefore(DateTime.now());
    final date = MaterialLocalizations.of(context).formatMediumDate(due);
    return Dismissible(
      key: ValueKey(s.id),
      direction: DismissDirection.endToStart,
      background: const Align(
          alignment: Alignment.centerRight,
          child: Icon(Icons.delete, color: Colors.red)),
      confirmDismiss: (_) => confirmDelete(s),
      onDismissed: (_) {
        subs.remove(s);
        save();
      },
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ListTile(
          onTap: () => edit(s),
          leading: CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)),
          title: Text(s.name),
          subtitle: Text('${s.category} · ${s.trial ? (ended ? "Trial ended" : "Trial ends") : "Renews"} $date'),
          trailing: Text('${s.currency} ${s.price.toStringAsFixed(2)}\n${s.cycle}',
              textAlign: TextAlign.end),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...subs]..sort((a, b) => a.upcoming(1).first.compareTo(b.upcoming(1).first));
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
          // One UI style: tall header keeps controls within thumb reach.
          const SizedBox(height: 48),
          Row(children: [
            const Expanded(child: Text('SubGuard', style: TextStyle(fontSize: 36))),
            IconButton(
                tooltip: 'Light / dark',
                onPressed: widget.toggleTheme,
                icon: const Icon(Icons.brightness_6)),
          ]),
          const SizedBox(height: 16),
          summary(),
          if (subs.isEmpty)
            const Padding(
                padding: EdgeInsets.all(32),
                child: Text('Tap + to add a bill or free trial', textAlign: TextAlign.center)),
          ...sorted.map(tile),
        ]),
      ),
      floatingActionButton: FloatingActionButton(onPressed: edit, child: const Icon(Icons.add)),
      bottomNavigationBar: adReady
          ? SafeArea(child: SizedBox(height: 50, child: Center(
              child: SizedBox(width: 320, child: AdWidget(ad: ad!)))))
          : null,
    );
  }
}
