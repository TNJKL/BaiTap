import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

void main() {
  runApp(const SmartUtilityApp());
}

class SmartUtilityApp extends StatelessWidget {
  const SmartUtilityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AlarmManager()),
        ChangeNotifierProvider(create: (_) => StopwatchManager()),
      ],
      child: MaterialApp(
        title: 'Smart Utility Hub',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  static const _pages = [
    ConversionPage(),
    YouTubeVideoPage(),
    AlarmPage(),
    StopwatchPage(),
    VoiceControlPage(),
  ];

  static const _titles = [
    'Chuyển đổi đo lường',
    'Trình phát YouTube',
    'Đồng hồ báo thức',
    'Đồng hồ bấm giờ',
    'Điều khiển bằng giọng nói',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Chuyển đổi',
          ),
          NavigationDestination(
            icon: Icon(Icons.ondemand_video),
            label: 'YouTube',
          ),
          NavigationDestination(
            icon: Icon(Icons.alarm),
            label: 'Báo thức',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer),
            label: 'Bấm giờ',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic),
            label: 'Giọng nói',
          ),
        ],
      ),
    );
  }
}

enum ConversionCategory { temperature, length }

class ConversionPage extends StatefulWidget {
  const ConversionPage({super.key});

  @override
  State<ConversionPage> createState() => _ConversionPageState();
}

class _ConversionPageState extends State<ConversionPage> {
  final TextEditingController _valueController = TextEditingController();
  ConversionCategory _category = ConversionCategory.temperature;
  late String _fromUnit;
  late String _toUnit;
  String? _resultText;

  final Map<ConversionCategory, List<String>> _unitOptions = {
    ConversionCategory.temperature: ['Celsius', 'Fahrenheit', 'Kelvin'],
    ConversionCategory.length: ['Mét', 'Kilômét', 'Dặm'],
  };

  @override
  void initState() {
    super.initState();
    final initialUnits = _unitOptions[_category]!;
    _fromUnit = initialUnits.first;
    _toUnit = initialUnits[1];
  }

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  void _convert() {
    final rawValue = _valueController.text.trim();
    final value = double.tryParse(rawValue.replaceAll(',', '.'));
    if (value == null) {
      _showSnackBar('Giá trị đầu vào không hợp lệ');
      return;
    }
    final convertedValue = _category == ConversionCategory.temperature
        ? _convertTemperature(value, _fromUnit, _toUnit)
        : _convertLength(value, _fromUnit, _toUnit);
    final result =
        '$value $_fromUnit = ${convertedValue.toStringAsFixed(3)} $_toUnit';
    setState(() {
      _resultText = result;
    });
    _showSnackBar('Đã chuyển đổi thành công');
  }

  double _convertTemperature(double value, String from, String to) {
    final celsius = switch (from) {
      'Celsius' => value,
      'Fahrenheit' => (value - 32) * 5 / 9,
      'Kelvin' => value - 273.15,
      _ => value,
    };
    return switch (to) {
      'Celsius' => celsius,
      'Fahrenheit' => (celsius * 9 / 5) + 32,
      'Kelvin' => celsius + 273.15,
      _ => celsius,
    };
  }

  double _convertLength(double value, String from, String to) {
    final meters = switch (from) {
      'Mét' => value,
      'Kilômét' => value * 1000,
      'Dặm' => value * 1609.34,
      _ => value,
    };
    return switch (to) {
      'Mét' => meters,
      'Kilômét' => meters / 1000,
      'Dặm' => meters / 1609.34,
      _ => meters,
    };
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final units = _unitOptions[_category]!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<ConversionCategory>(
            segments: const [
              ButtonSegment(
                value: ConversionCategory.temperature,
                label: Text('Nhiệt độ'),
                icon: Icon(Icons.thermostat),
              ),
              ButtonSegment(
                value: ConversionCategory.length,
                label: Text('Độ dài'),
                icon: Icon(Icons.straighten),
              ),
            ],
            selected: {_category},
            onSelectionChanged: (selection) {
              setState(() {
                _category = selection.first;
                final newUnits = _unitOptions[_category]!;
                _fromUnit = newUnits.first;
                _toUnit = newUnits[1];
                _resultText = null;
              });
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Giá trị cần chuyển',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildDropdown(units, _fromUnit, (value) => setState(() => _fromUnit = value!))),
              const SizedBox(width: 16),
              Expanded(child: _buildDropdown(units, _toUnit, (value) => setState(() => _toUnit = value!))),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _convert,
            icon: const Icon(Icons.check_circle),
            label: const Text('Chuyển đổi'),
          ),
          if (_resultText != null) ...[
            const SizedBox(height: 24),
            Card(
              elevation: 0,
              color: Theme.of(context).colorScheme.surfaceVariant,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _resultText!,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDropdown(
    List<String> units,
    String currentValue,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: currentValue,
      items: units
          .map(
            (unit) => DropdownMenuItem(
              value: unit,
              child: Text(unit),
            ),
          )
          .toList(),
      onChanged: onChanged,
      decoration: const InputDecoration(
        labelText: 'Đơn vị',
        border: OutlineInputBorder(),
      ),
    );
  }
}

class YouTubeVideoPage extends StatefulWidget {
  const YouTubeVideoPage({super.key});

  @override
  State<YouTubeVideoPage> createState() => _YouTubeVideoPageState();
}

class _YouTubeVideoPageState extends State<YouTubeVideoPage> {
  final TextEditingController _urlController = TextEditingController();
  YoutubePlayerController? _playerController;

  @override
  void dispose() {
    _urlController.dispose();
    _playerController?.dispose();
    super.dispose();
  }

  void _loadVideo() {
    final url = _urlController.text.trim();
    final videoId = YoutubePlayer.convertUrlToId(url);
    if (videoId == null) {
      _showMessage('Link YouTube không hợp lệ');
      return;
    }
    setState(() {
      _playerController?.dispose();
      _playerController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: false,
          enableCaption: true,
        ),
      );
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _urlController,
            decoration: const InputDecoration(
              labelText: 'Dán link YouTube',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _loadVideo,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Phát video'),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _playerController == null
                ? const Center(
                    child: Text(
                      'Nhập link để xem video',
                      textAlign: TextAlign.center,
                    ),
                  )
                : YoutubePlayer(
                    controller: _playerController!,
                    showVideoProgressIndicator: true,
                    progressIndicatorColor:
                        Theme.of(context).colorScheme.primary,
                  ),
          ),
        ],
      ),
    );
  }
}

class AlarmItem {
  AlarmItem({
    required this.id,
    required this.time,
    required this.label,
  });

  final String id;
  final DateTime time;
  final String label;
  bool triggered = false;
}

class AlarmManager extends ChangeNotifier {
  AlarmManager() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  final List<AlarmItem> _alarms = [];
  Timer? _ticker;
  final AudioPlayer _player = AudioPlayer();
  AlarmItem? _ringingAlarm;
  static const _alarmSoundUrl =
      'https://actions.google.com/sounds/v1/alarms/alarm_clock.ogg';

  List<AlarmItem> get alarms {
    final sorted = [..._alarms];
    sorted.sort((a, b) => a.time.compareTo(b.time));
    return List.unmodifiable(sorted);
  }

  AlarmItem? get ringingAlarm => _ringingAlarm;

  bool get isRinging => _ringingAlarm != null;

  void scheduleAlarm(DateTime time, String label) {
    final alarm = AlarmItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      time: time,
      label: label.isEmpty ? 'Báo thức' : label,
    );
    _alarms.add(alarm);
    notifyListeners();
  }

  void removeAlarm(String id) {
    _alarms.removeWhere((alarm) => alarm.id == id);
    notifyListeners();
  }

  Future<void> stopRinging() async {
    await _player.stop();
    _ringingAlarm = null;
    notifyListeners();
  }

  void _tick() {
    if (_alarms.isEmpty || _ringingAlarm != null) {
      return;
    }
    final now = DateTime.now();
    for (final alarm in _alarms) {
      if (!alarm.triggered && now.isAfter(alarm.time)) {
        alarm.triggered = true;
        _ringingAlarm = alarm;
        _playAlarmSound();
        notifyListeners();
        break;
      }
    }
  }

  Future<void> _playAlarmSound() async {
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(UrlSource(_alarmSoundUrl));
    } catch (error) {
      debugPrint('Không thể phát âm thanh: $error');
    }
  }

  String formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _player.dispose();
    super.dispose();
  }
}

class AlarmPage extends StatefulWidget {
  const AlarmPage({super.key});

  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage> {
  TimeOfDay _selectedTime = TimeOfDay.now();
  final TextEditingController _labelController =
      TextEditingController(text: 'Báo thức mới');

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _scheduleAlarm(BuildContext context) {
    final manager = context.read<AlarmManager>();
    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    manager.scheduleAlarm(scheduled, _labelController.text.trim());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã đặt báo thức')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AlarmManager>(
      builder: (context, manager, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Thời gian: ${_selectedTime.format(context)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.schedule),
                        label: const Text('Chọn giờ'),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _labelController,
                        decoration: const InputDecoration(
                          labelText: 'Nội dung báo thức',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _scheduleAlarm(context),
                        icon: const Icon(Icons.alarm_add),
                        label: const Text('Đặt báo thức'),
                      ),
                    ],
                  ),
                ),
              ),
              if (manager.isRinging && manager.ringingAlarm != null) ...[
                const SizedBox(height: 16),
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Đang reo: ${manager.ringingAlarm!.label}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.error,
                            foregroundColor:
                                Theme.of(context).colorScheme.onError,
                          ),
                          onPressed: manager.stopRinging,
                          icon: const Icon(Icons.stop),
                          label: const Text('Tắt chuông'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Expanded(
                child: manager.alarms.isEmpty
                    ? const Center(
                        child: Text('Chưa có báo thức nào'),
                      )
                    : ListView.builder(
                        itemCount: manager.alarms.length,
                        itemBuilder: (context, index) {
                          final alarm = manager.alarms[index];
                          final triggeredText =
                              alarm.triggered ? ' (đã reo)' : '';
                          return ListTile(
                            leading: const Icon(Icons.alarm),
                            title: Text(
                                '${manager.formatTime(alarm.time)}$triggeredText'),
                            subtitle: Text(alarm.label),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => manager.removeAlarm(alarm.id),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class StopwatchManager extends ChangeNotifier {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  final List<Duration> _laps = [];

  Duration get elapsed => _elapsed;
  List<Duration> get laps => List.unmodifiable(_laps);
  bool get isRunning => _stopwatch.isRunning;

  void start() {
    if (_stopwatch.isRunning) return;
    _stopwatch.start();
    _ticker ??=
        Timer.periodic(const Duration(milliseconds: 100), (_) => _update());
    notifyListeners();
  }

  void pause() {
    if (!_stopwatch.isRunning) return;
    _stopwatch.stop();
    _ticker?.cancel();
    _ticker = null;
    _update();
  }

  void reset() {
    _stopwatch.reset();
    _ticker?.cancel();
    _ticker = null;
    _elapsed = Duration.zero;
    _laps.clear();
    notifyListeners();
  }

  void addLap() {
    if (!_stopwatch.isRunning) return;
    _laps.insert(0, _elapsed);
    notifyListeners();
  }

  void _update() {
    _elapsed = _stopwatch.elapsed;
    notifyListeners();
  }

  String format(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hundredths =
        (duration.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    final hours = duration.inHours;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds.$hundredths';
    }
    return '$minutes:$seconds.$hundredths';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

class StopwatchPage extends StatelessWidget {
  const StopwatchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<StopwatchManager>(
      builder: (context, manager, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                manager.format(manager.elapsed),
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: manager.isRunning ? manager.pause : manager.start,
                    icon: Icon(manager.isRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(manager.isRunning ? 'Tạm dừng' : 'Bắt đầu'),
                  ),
                  OutlinedButton.icon(
                    onPressed: manager.reset,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Đặt lại'),
                  ),
                  ElevatedButton.icon(
                    onPressed: manager.isRunning ? manager.addLap : null,
                    icon: const Icon(Icons.flag),
                    label: const Text('Lưu mốc'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: manager.laps.isEmpty
                    ? const Center(child: Text('Chưa có mốc thời gian'))
                    : ListView.builder(
                        itemCount: manager.laps.length,
                        itemBuilder: (context, index) {
                          final lap = manager.laps[index];
                          return ListTile(
                            leading: Text('#${manager.laps.length - index}'),
                            title: Text(manager.format(lap)),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class VoiceControlPage extends StatefulWidget {
  const VoiceControlPage({super.key});

  @override
  State<VoiceControlPage> createState() => _VoiceControlPageState();
}

class _VoiceControlPageState extends State<VoiceControlPage> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _lastCommand = 'Chưa có câu lệnh nào';

  Future<void> _toggleListening() async {
    if (!_isListening) {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          _showMessage('Lỗi micro: ${error.errorMsg}');
          setState(() => _isListening = false);
        },
      );
      if (!available) {
        _showMessage('Thiết bị không hỗ trợ nhận diện giọng nói');
        return;
      }
      setState(() {
        _isListening = true;
        _lastCommand = 'Đang lắng nghe...';
      });
      await _speech.listen(
        localeId: 'vi_VN',
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        onResult: (result) {
          if (!mounted) return;
          if (result.finalResult) {
            setState(() => _lastCommand = result.recognizedWords);
            _handleCommand(result.recognizedWords);
          }
        },
      );
    } else {
      await _speech.stop();
      setState(() => _isListening = false);
    }
  }

  void _handleCommand(String raw) {
    if (raw.isEmpty) {
      _showMessage('Chưa nhận được câu lệnh');
      return;
    }
    final lower = raw.toLowerCase();
    final alarmManager = context.read<AlarmManager>();
    final stopwatch = context.read<StopwatchManager>();

    if (lower.contains('báo thức') || lower.contains('alarm')) {
      final scheduled = _parseTimeFromCommand(lower);
      if (scheduled == null) {
        _showMessage('Không tìm thấy thời gian cho báo thức');
        return;
      }
      alarmManager.scheduleAlarm(scheduled, 'Báo thức bằng giọng nói');
      _showMessage(
        'Đã đặt báo thức lúc ${alarmManager.formatTime(scheduled)}',
      );
      return;
    }

    if (lower.contains('bắt đầu') && _containsStopwatch(lower) ||
        lower.contains('start stopwatch')) {
      stopwatch.start();
      _showMessage('Đã bắt đầu bấm giờ');
      return;
    }

    if ((lower.contains('tạm dừng') || lower.contains('dừng')) &&
        _containsStopwatch(lower)) {
      stopwatch.pause();
      _showMessage('Đã dừng bấm giờ');
      return;
    }

    if (lower.contains('đặt lại') && _containsStopwatch(lower) ||
        lower.contains('reset stopwatch')) {
      stopwatch.reset();
      _showMessage('Đã đặt lại bấm giờ');
      return;
    }

    if (lower.contains('tắt') && lower.contains('báo thức')) {
      alarmManager.stopRinging();
      _showMessage('Đã tắt chuông');
      return;
    }

    _showMessage('Chưa hiểu câu lệnh, vui lòng thử lại');
  }

  bool _containsStopwatch(String text) {
    return text.contains('bấm giờ') || text.contains('stopwatch');
  }

  DateTime? _parseTimeFromCommand(String text) {
    final normalized = text.replaceAll('giờ', ':').replaceAll('h', ':');
    final match = RegExp(r'(\d{1,2})[: ](\d{1,2})').firstMatch(normalized);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final now = DateTime.now();
    var scheduled =
        DateTime(now.year, now.month, now.day, hour.clamp(0, 23), minute.clamp(0, 59));
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  Text('Ví dụ câu lệnh:'),
                  SizedBox(height: 8),
                  Text('- "Đặt báo thức 7 giờ 30"'),
                  Text('- "Bắt đầu bấm giờ"'),
                  Text('- "Tạm dừng bấm giờ"'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          IconButton.filled(
            onPressed: _toggleListening,
            iconSize: 72,
            color: Colors.white,
            style: IconButton.styleFrom(
              backgroundColor: _isListening
                  ? Colors.redAccent
                  : Theme.of(context).colorScheme.primary,
            ),
            icon: Icon(_isListening ? Icons.hearing : Icons.mic),
          ),
          const SizedBox(height: 24),
          Text(
            _lastCommand,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

