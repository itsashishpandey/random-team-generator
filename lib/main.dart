import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'team_generator.dart';

const _blue = Color(0xFF0A66C2);
const _darkBlue = Color(0xFF063B84);
const _red = Color(0xFFF40009);
const _pale = Color(0xFFF3F8FE);
const _privacyUrl =
    'https://github.com/itsashishpandey/random-team-generator/blob/main/README.md';

const _systemUiStyle = SystemUiOverlayStyle(
  statusBarColor: Color(0xFFE8F3FF),
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.black,
  systemNavigationBarIconBrightness: Brightness.light,
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(_systemUiStyle);
  runApp(const RandomTeamApp());
}

class RandomTeamApp extends StatelessWidget {
  const RandomTeamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Random Team Generator',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemUiStyle,
        child: child ?? const SizedBox.shrink(),
      ),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _pale,
        colorScheme: ColorScheme.fromSeed(seedColor: _blue, primary: _blue),
        appBarTheme: const AppBarTheme(
          backgroundColor: _pale,
          foregroundColor: _darkBlue,
          centerTitle: false,
          systemOverlayStyle: _systemUiStyle,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFCBDDF2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _blue, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: const SplashGate(),
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const MainScreen();
    return Scaffold(
      body: SizedBox.expand(
        child: Image.asset('assets/splash-screen.png', fit: BoxFit.cover),
      ),
    );
  }
}

class PlatformBridge {
  static const _channel = MethodChannel('team.generator/local');

  static Future<String> readSaved() async =>
      await _channel.invokeMethod<String>('readSaved') ?? '[]';

  static Future<void> writeSaved(String value) =>
      _channel.invokeMethod<void>('writeSaved', value);

  static Future<void> shareText(String value) =>
      _channel.invokeMethod<void>('shareText', value);

  static Future<void> openUrl(String value) =>
      _channel.invokeMethod<void>('openUrl', value);
}

class SavedGroup {
  const SavedGroup({
    required this.id,
    required this.title,
    required this.teams,
    required this.sourceInput,
    required this.createdAt,
  });

  final String id;
  final String title;
  final List<List<String>> teams;
  final String sourceInput;
  final DateTime createdAt;

  SavedGroup copyWith({String? title}) => SavedGroup(
    id: id,
    title: title ?? this.title,
    teams: teams,
    sourceInput: sourceInput,
    createdAt: createdAt,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'teams': teams,
    'sourceInput': sourceInput,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavedGroup.fromJson(Map<String, dynamic> json) => SavedGroup(
    id: json['id'] as String,
    title: json['title'] as String,
    teams: (json['teams'] as List)
        .map((team) => (team as List).cast<String>())
        .toList(),
    sourceInput: json['sourceInput'] as String? ?? '',
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _namesController = TextEditingController();
  final _scrollController = ScrollController();
  List<SavedGroup> _saved = [];
  int _tab = 0;
  bool _byTeamCount = true;
  int _count = 2;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _namesController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final raw = await PlatformBridge.readSaved();
      final decoded = jsonDecode(raw) as List;
      final groups = decoded
          .map(
            (item) =>
                SavedGroup.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      if (mounted) setState(() => _saved = groups);
    } catch (_) {
      if (mounted) _showMessage(context, 'Could not load saved groups.');
    }
  }

  Future<void> _persist(List<SavedGroup> next) async {
    await PlatformBridge.writeSaved(
      jsonEncode(next.map((group) => group.toJson()).toList()),
    );
    if (mounted) setState(() => _saved = next);
  }

  Future<void> _pasteNames() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final value = data?.text?.trim();
    if (value == null || value.isEmpty) {
      if (mounted)
        _showMessage(context, 'Your clipboard has no text to paste.');
      return;
    }
    final existing = _namesController.text.trim();
    _namesController.text = existing.isEmpty ? value : '$existing\n$value';
    _namesController.selection = TextSelection.collapsed(
      offset: _namesController.text.length,
    );
    setState(() {});
  }

  void _showBalanceInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Divide men and women evenly'),
        content: const Text(
          'Add a full stop (.) after each name in the gender you want to spread across teams. '
          'For example, if 4 women are marked and you create 3 teams, one team gets 2 women '
          'and the other two teams get 1 woman each. The app also keeps total team sizes as '
          'even as possible. Full stops won’t appear in the results.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _generate() {
    try {
      final participants = parseParticipants(_namesController.text);
      if (participants.length < 2) {
        _showMessage(context, 'Add at least 2 names to make teams.');
        return;
      }
      final teamCount = _byTeamCount
          ? _count
          : (participants.length / _count).ceil();
      if (teamCount < 2 || teamCount > participants.length) {
        _showMessage(
          context,
          'Choose a setting that makes 2 to ${participants.length} teams.',
        );
        return;
      }
      final teams = generateTeams(participants, teamCount);
      final sourceInput = _namesController.text;
      Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsPage(
            initialTeams: teams,
            participants: participants,
            sourceInput: sourceInput,
            onSave: (title, resultTeams) async {
              final group = SavedGroup(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                title: title,
                teams: resultTeams
                    .map((team) => List<String>.from(team))
                    .toList(),
                sourceInput: sourceInput,
                createdAt: DateTime.now(),
              );
              await _persist([group, ..._saved]);
            },
          ),
        ),
      );
    } on FormatException catch (e) {
      _showMessage(context, e.message);
    } on ArgumentError catch (e) {
      _showMessage(context, e.message.toString());
    }
  }

  Future<void> _renameGroup(SavedGroup group) async {
    final title = await _askForTitle(
      context,
      group.title,
      'Rename saved group',
    );
    if (title == null || !mounted) return;
    try {
      await _persist(
        _saved
            .map(
              (item) =>
                  item.id == group.id ? item.copyWith(title: title) : item,
            )
            .toList(),
      );
    } catch (_) {
      if (mounted) _showMessage(context, 'Could not rename this group.');
    }
  }

  Future<void> _deleteGroup(SavedGroup group) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete saved group?'),
        content: Text('“${group.title}” will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    try {
      await _persist(_saved.where((item) => item.id != group.id).toList());
    } catch (_) {
      if (mounted) _showMessage(context, 'Could not delete this group.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [_homeTab(), _savedTab(), _aboutTab()],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shuffle_rounded),
            label: 'Create',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            label: 'Saved Groups',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline_rounded),
            label: 'About',
          ),
        ],
      ),
    );
  }

  Widget _homeTab() {
    final lines = _namesController.text
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList();
    final markedCount = lines.where((line) => line.trim().endsWith('.')).length;
    return SingleChildScrollView(
      controller: _scrollController,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.groups_2_rounded,
                                color: _blue,
                                size: 27,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text('Players', style: _sectionStyle),
                              ),
                              IconButton(
                                tooltip: 'How to balance men and women',
                                onPressed: _showBalanceInfo,
                                icon: const Icon(
                                  Icons.info_outline_rounded,
                                  color: _blue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _namesController,
                            onChanged: (_) => setState(() {}),
                            onTapOutside: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            minLines: 6,
                            maxLines: 6,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText:
                                  'Enter one name per line\nAlex\nJordan\nPriya.',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${lines.length} players  •  $markedCount marked',
                                  style: const TextStyle(
                                    color: _darkBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _pasteNames,
                                icon: const Icon(
                                  Icons.content_paste_rounded,
                                  size: 18,
                                ),
                                label: const Text('Paste'),
                              ),
                              TextButton(
                                onPressed: lines.isEmpty
                                    ? null
                                    : () {
                                        _namesController.clear();
                                        setState(() {});
                                      },
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.tune_rounded, color: _blue, size: 27),
                              SizedBox(width: 10),
                              Text('Team setup', style: _sectionStyle),
                            ],
                          ),
                          const SizedBox(height: 18),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                value: true,
                                label: Text('Number of teams'),
                              ),
                              ButtonSegment(
                                value: false,
                                label: Text('People per team'),
                              ),
                            ],
                            selected: {_byTeamCount},
                            onSelectionChanged: (value) => setState(() {
                              _byTeamCount = value.first;
                              _count = 2;
                            }),
                            showSelectedIcon: false,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filledTonal(
                                tooltip: 'Decrease',
                                onPressed: _count > 2
                                    ? () => setState(() => _count--)
                                    : null,
                                icon: const Icon(Icons.remove_rounded),
                              ),
                              SizedBox(
                                width: 80,
                                child: Text(
                                  '$_count',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w800,
                                    color: _darkBlue,
                                  ),
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: 'Increase',
                                onPressed: _count < 200
                                    ? () => setState(() => _count++)
                                    : null,
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Teams and marked players will be balanced as evenly as possible.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF526A86)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: _generate,
                      icon: const Icon(Icons.shuffle_rounded),
                      label: const Text('Generate Teams'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Private by design  •  Works offline  •  No ads',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF60738A), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFFE8F3FF), Color(0xFFF8FBFF)]),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
    ),
    child: Row(
      children: [
        Container(
          width: 62,
          height: 62,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A0A66C2),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Image.asset('assets/team-logo.png'),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Random Team\nGenerator',
                style: TextStyle(
                  fontSize: 25,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  color: _darkBlue,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Make fair teams in seconds',
                style: TextStyle(color: Color(0xFF58708D)),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _savedTab() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const PageHeading(
              'Saved Groups',
              'Your team sets stay on this device.',
            ),
            const SizedBox(height: 18),
            if (_saved.isEmpty)
              const AppCard(
                child: Column(
                  children: [
                    Icon(
                      Icons.bookmark_outline_rounded,
                      color: _blue,
                      size: 44,
                    ),
                    SizedBox(height: 10),
                    Text('No saved groups yet', style: _sectionStyle),
                    SizedBox(height: 6),
                    Text(
                      'Generate teams, then tap Save Teams to keep a set here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            for (final group in _saved) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.groups_2_rounded, color: _blue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(group.title, style: _sectionStyle),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Group options',
                          onSelected: (choice) {
                            if (choice == 'rename') _renameGroup(group);
                            if (choice == 'delete') _deleteGroup(group);
                            if (choice == 'reuse') {
                              _namesController.text = group.sourceInput;
                              setState(() => _tab = 0);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Rename'),
                            ),
                            PopupMenuItem(
                              value: 'reuse',
                              child: Text('Use these names'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${group.teams.length} teams  •  ${group.teams.expand((team) => team).length} players',
                      style: const TextStyle(color: Color(0xFF60738A)),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ResultsPage(
                            initialTeams: group.teams,
                            title: group.title,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('View teams'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _aboutTab() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const PageHeading('About Us', 'Simple teams. Thoughtful balance.'),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Image.asset(
                    'assets/team-logo.png',
                    width: 92,
                    height: 92,
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Random Team Generator', style: _sectionStyle),
                const SizedBox(height: 8),
                const Text(
                  'Create random, balanced teams in seconds. Mark a name with a full stop to spread men or women evenly across teams. Save and rename team sets on your device.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Works offline. No account. No ads.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _darkBlue,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Designed and developed by Triple Minds',
                  style: TextStyle(fontWeight: FontWeight.w700, color: _blue),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              children: [
                _linkTile(
                  Icons.language_rounded,
                  'Website',
                  'tripleminds.co',
                  'https://tripleminds.co/',
                ),
                _linkTile(
                  Icons.phone_outlined,
                  'Phone',
                  '+91 080545 00666',
                  'tel:+918054500666',
                ),
                _linkTile(
                  Icons.mail_outline_rounded,
                  'Email',
                  'sales@tripleminds.co',
                  'mailto:sales@tripleminds.co',
                ),
                _linkTile(
                  Icons.place_outlined,
                  'Office',
                  '3rd Floor, IT TOWER, E-261, Phase 8B, Industrial Area, Sector 74, Sahibzada Ajit Singh Nagar, Punjab 160055',
                  'https://maps.app.goo.gl/jbYUjDt2br8DDyBYA',
                ),
                _linkTile(
                  Icons.people_outline_rounded,
                  'LinkedIn',
                  'Triple Minds',
                  'https://www.linkedin.com/company/triple-minds',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined, color: _blue),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LegalPage(privacy: true),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined, color: _blue),
                  title: const Text('Terms & Conditions'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LegalPage(privacy: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'External links require internet. Team generation does not.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF60738A), fontSize: 12),
          ),
        ],
      ),
    ),
  );

  Widget _linkTile(IconData icon, String title, String subtitle, String url) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: _blue),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.open_in_new_rounded, size: 18),
        onTap: () async {
          try {
            await PlatformBridge.openUrl(url);
          } catch (_) {
            if (mounted)
              _showMessage(context, 'No app is available to open this link.');
          }
        },
      );
}

const _sectionStyle = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w800,
  color: _darkBlue,
);

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, this.subtitle, {super.key});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 29,
          fontWeight: FontWeight.w800,
          color: _darkBlue,
        ),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: Color(0xFF60738A))),
    ],
  );
}

class AppCard extends StatelessWidget {
  const AppCard({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE4EEF8)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10083F7A),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: child,
  );
}

class ResultsPage extends StatefulWidget {
  const ResultsPage({
    required this.initialTeams,
    this.participants,
    this.sourceInput,
    this.onSave,
    this.title,
    super.key,
  });

  final List<List<String>> initialTeams;
  final List<Participant>? participants;
  final String? sourceInput;
  final Future<void> Function(String, List<List<String>>)? onSave;
  final String? title;

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  late List<List<String>> _teams;

  @override
  void initState() {
    super.initState();
    _teams = widget.initialTeams
        .map((team) => List<String>.from(team))
        .toList();
  }

  String get _shareText => [
    widget.title ?? 'Random Team Generator',
    for (var i = 0; i < _teams.length; i++) ...[
      '',
      'Team ${i + 1}',
      ..._teams[i],
    ],
  ].join('\n');

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _shareText));
    if (mounted) _showMessage(context, 'Teams copied.');
  }

  Future<void> _share() async {
    try {
      await PlatformBridge.shareText(_shareText);
    } catch (_) {
      if (mounted) _showMessage(context, 'Could not open sharing.');
    }
  }

  Future<void> _save() async {
    final title = await _askForTitle(context, '', 'Save teams as');
    if (title == null || !mounted) return;
    try {
      await widget.onSave!(title, _teams);
      if (mounted) _showMessage(context, 'Saved to this device.');
    } catch (_) {
      if (mounted) _showMessage(context, 'Could not save teams.');
    }
  }

  void _shuffleAgain() {
    final participants = widget.participants;
    if (participants == null) return;
    setState(() => _teams = generateTeams(participants, _teams.length));
  }

  void _movePerson(int fromTeam, int toTeam, String name) {
    if (fromTeam == toTeam || _teams[fromTeam].length < 2) return;
    setState(() {
      _teams[fromTeam].remove(name);
      _teams[toTeam].add(name);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title ?? 'Your Teams')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            PageHeading(
              widget.title ?? 'Teams are ready!',
              '${_teams.length} balanced teams',
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < _teams.length; i++) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i.isEven ? _blue : _red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Team ${i + 1}', style: _sectionStyle),
                        ),
                        Text(
                          '${_teams[i].length} players',
                          style: const TextStyle(color: Color(0xFF60738A)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final name in _teams[i])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person_outline_rounded,
                              size: 19,
                              color: _blue,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(fontSize: 16),
                              ),
                            ),
                            if (widget.participants != null &&
                                _teams[i].length > 1)
                              PopupMenuButton<int>(
                                tooltip: 'Move $name to another team',
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  color: _blue,
                                ),
                                onSelected: (target) =>
                                    _movePerson(i, target, name),
                                itemBuilder: (_) => [
                                  for (
                                    var target = 0;
                                    target < _teams.length;
                                    target++
                                  )
                                    if (target != i)
                                      PopupMenuItem(
                                        value: target,
                                        child: Text(
                                          'Move to Team ${target + 1}',
                                        ),
                                      ),
                                ],
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
            ],
            if (widget.participants != null) ...[
              FilledButton.icon(
                onPressed: _shuffleAgain,
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('Shuffle Again'),
              ),
              const SizedBox(height: 10),
            ],
            if (widget.onSave != null) ...[
              OutlinedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Save Teams'),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copy'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _share,
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<String?> _askForTitle(
  BuildContext context,
  String initial,
  String heading,
) async {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(heading),
      content: TextFormField(
        key: ValueKey(heading),
        initialValue: initial,
        onChanged: (next) => value = next,
        autofocus: true,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Group name',
          hintText: 'Friday Football',
        ),
        onFieldSubmitted: (_) {
          if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class LegalPage extends StatelessWidget {
  const LegalPage({required this.privacy, super.key});
  final bool privacy;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(privacy ? 'Privacy Policy' : 'Terms & Conditions'),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    privacy ? 'Privacy Policy' : 'Terms & Conditions',
                    style: _sectionStyle,
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Last updated: December 18, 2026',
                    style: TextStyle(color: Color(0xFF60738A)),
                  ),
                  const SizedBox(height: 18),
                  if (privacy) ..._privacySections() else ..._termsSections(),
                  const SizedBox(height: 10),
                  if (privacy)
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          await PlatformBridge.openUrl(_privacyUrl);
                        } catch (_) {
                          if (context.mounted)
                            _showMessage(
                              context,
                              'No app is available to open this link.',
                            );
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Online privacy policy'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _privacySections() => [
    _legalParagraph(
      'Who we are',
      'Random Team Generator is designed and developed by Triple Minds. For privacy questions, email sales@tripleminds.co or call +91 080545 00666.',
    ),
    _legalParagraph(
      'Information you enter',
      'Names, full-stop markers, and team assignments are processed on your device. If you save a group, its name and teams are stored locally on your device. Triple Minds does not receive this information.',
    ),
    _legalParagraph(
      'Collection and sharing',
      'The app has no account, ads, analytics, or tracking. It does not automatically send names or teams to any server or third party. If you choose Copy or Share, you control where the result goes; another app you select handles shared content under its own privacy practices.',
    ),
    _legalParagraph(
      'Offline use and links',
      'Team generation and Saved Groups work without internet. Website, email, LinkedIn, map, and online policy links may open other apps and may require internet.',
    ),
    _legalParagraph(
      'Storage and deletion',
      'Delete a Saved Group from the Saved Groups screen. The app does not provide cloud backup. Uninstalling the app removes its local data. Triple Minds cannot recover data stored only on your device.',
    ),
    _legalParagraph(
      'Changes',
      'If the app’s data practices change, this policy will be updated. The date above shows its latest revision.',
    ),
  ];

  List<Widget> _termsSections() => [
    _legalParagraph(
      'Using the app',
      'You may enter names, generate teams, save groups on your device, and copy or share results. You are responsible for the names you enter and how you use or share the results. Respect other people’s privacy and applicable law.',
    ),
    _legalParagraph(
      'Team results',
      'The app uses random selection and your balancing settings. When an exact split is impossible, it distributes people as evenly as possible. Review results before using them for an event or activity.',
    ),
    _legalParagraph(
      'Your data',
      'Saved Groups stay on your device. Triple Minds does not operate an account or online backup and cannot recover a deleted group. See the Privacy Policy for more information.',
    ),
    _legalParagraph(
      'External links',
      'The About Us page links to external websites and services with their own terms and policies.',
    ),
    _legalParagraph(
      'Availability',
      'The app and these terms may be updated. To the extent permitted by applicable law, Triple Minds does not guarantee that the app is error free or suitable for every purpose.',
    ),
    _legalParagraph(
      'Contact',
      'Contact Triple Minds at sales@tripleminds.co or +91 080545 00666. Office: 3rd Floor, IT TOWER, E-261, Phase 8B, Industrial Area, Sector 74, Sahibzada Ajit Singh Nagar, Punjab 160055.',
    ),
  ];

  Widget _legalParagraph(String heading, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _darkBlue,
          ),
        ),
        const SizedBox(height: 5),
        Text(body, style: const TextStyle(height: 1.45)),
      ],
    ),
  );
}
