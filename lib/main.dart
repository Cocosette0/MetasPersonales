import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = GoalsStore();
  await store.init();
  runApp(AetherGoalsApp(store: store));
}

// ============================================================================
// CONFIGURACIÓN GLOBAL DE CATEGORÍAS, SUBCATEGORÍAS, IMÁGENES Y DIVISAS
// ============================================================================
class CurrencyOption {
  final String code;
  final String symbol;
  final String label;
  final String locale;

  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.label,
    required this.locale,
  });
}

class CategoryConfig {
  final String defaultType; // 'financial' | 'units'
  final String defaultUnit;
  final Color color;
  final List<String> subcategories;

  const CategoryConfig({
    required this.defaultType,
    required this.defaultUnit,
    required this.color,
    required this.subcategories,
  });
}

class PresetImageOption {
  final String key;
  final String label;
  final String url;

  const PresetImageOption({
    required this.key,
    required this.label,
    required this.url,
  });
}

class AppConstants {
  static const List<CurrencyOption> currencies = [
    CurrencyOption(code: 'EUR', symbol: '€', label: 'EUR (€) — Euro', locale: 'es_ES'),
    CurrencyOption(code: 'USD', symbol: '\$', label: 'USD (\$) — Dólar estadounidense', locale: 'en_US'),
    CurrencyOption(code: 'MXN', symbol: '\$', label: 'MXN (\$) — Peso mexicano', locale: 'es_MX'),
    CurrencyOption(code: 'COP', symbol: '\$', label: 'COP (\$) — Peso colombiano', locale: 'es_CO'),
    CurrencyOption(code: 'ARS', symbol: '\$', label: 'ARS (\$) — Peso argentino', locale: 'es_AR'),
    CurrencyOption(code: 'CLP', symbol: '\$', label: 'CLP (\$) — Peso chileno', locale: 'es_CL'),
    CurrencyOption(code: 'PEN', symbol: 'S/', label: 'PEN (S/) — Sol peruano', locale: 'es_PE'),
    CurrencyOption(code: 'GBP', symbol: '£', label: 'GBP (£) — Libra esterlina', locale: 'en_GB'),
  ];

  // Imágenes predefinidas sincronizadas con la versión web
  static const List<PresetImageOption> presetImages = [
    PresetImageOption(
      key: 'tech',
      label: 'Tecnología',
      url: 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?auto=format&fit=crop&w=800&q=80',
    ),
    PresetImageOption(
      key: 'travel',
      label: 'Viajes',
      url: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
    ),
    PresetImageOption(
      key: 'car',
      label: 'Vehículo',
      url: 'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=800&q=80',
    ),
    PresetImageOption(
      key: 'home',
      label: 'Hogar',
      url: 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=800&q=80',
    ),
    PresetImageOption(
      key: 'learn',
      label: 'Aprender / Salud',
      url: 'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?auto=format&fit=crop&w=800&q=80',
    ),
  ];

  static const Map<String, CategoryConfig> categories = {
    'Económico': CategoryConfig(
      defaultType: 'financial',
      defaultUnit: '',
      color: Color(0xFF10B981),
      subcategories: ['Tecnología', 'Viajes', 'Vehículo', 'Hogar', 'Inversión y Emergencias', 'Moda y Otros'],
    ),
    'Salud': CategoryConfig(
      defaultType: 'units',
      defaultUnit: 'sesiones',
      color: Color(0xFFEF4444),
      subcategories: ['Fitness y Deporte', 'Alimentación y Hábitos', 'Chequeos y Cuidado', 'Descanso y Bienestar'],
    ),
    'Aprender': CategoryConfig(
      defaultType: 'units',
      defaultUnit: 'módulos',
      color: Color(0xFFF59E0B),
      subcategories: ['Idiomas', 'Programación y Tech', 'Lectura y Cursos', 'Habilidades Creativas'],
    ),
    'Hogar y Estilo de Vida': CategoryConfig(
      defaultType: 'units',
      defaultUnit: 'días',
      color: Color(0xFF8B5CF6),
      subcategories: ['Organización y Orden', 'Rutinas Diarias', 'Jardinería y Espacios', 'Vida Sostenible'],
    ),
    'Carrera y Proyectos': CategoryConfig(
      defaultType: 'units',
      defaultUnit: 'hitos',
      color: Color(0xFF3B82F6),
      subcategories: ['Emprendimiento', 'Portafolio y Marca', 'Certificaciones', 'Productividad'],
    ),
  };

  static const Map<String, Color> _subcategorySecondColors = {
    'Tecnología': Color(0xFF0284C7),
    'Viajes': Color(0xFFEC4899),
    'Vehículo': Color(0xFFF59E0B),
    'Hogar': Color(0xFF14B8A6),
    'Inversión y Emergencias': Color(0xFF6366F1),
    'Moda y Otros': Color(0xFFA855F7),
    'Fitness y Deporte': Color(0xFFF97316),
    'Alimentación y Hábitos': Color(0xFF10B981),
    'Chequeos y Cuidado': Color(0xFF0EA5E9),
    'Descanso y Bienestar': Color(0xFFA855F7),
    'Idiomas': Color(0xFF0EA5E9),
    'Programación y Tech': Color(0xFF10B981),
    'Lectura y Cursos': Color(0xFFF97316),
    'Habilidades Creativas': Color(0xFFEC4899),
    'Organización y Orden': Color(0xFF06B6D4),
    'Rutinas Diarias': Color(0xFFEC4899),
    'Jardinería y Espacios': Color(0xFF10B981),
    'Vida Sostenible': Color(0xFF84CC16),
    'Emprendimiento': Color(0xFF10B981),
    'Portafolio y Marca': Color(0xFFEC4899),
    'Certificaciones': Color(0xFFF59E0B),
    'Productividad': Color(0xFF8B5CF6),
  };

  static Color getCategoryColor(String category) {
    return categories[category]?.color ?? const Color(0xFF0284C7);
  }

  static List<Color> getSubcategoryGradient(String category, String subcategory) {
    final primary = getCategoryColor(category);
    final mappedSecondary = _subcategorySecondColors[subcategory];
    if (mappedSecondary != null) {
      return [primary, mappedSecondary];
    }
    const accents = [
      Color(0xFF0284C7),
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
      Color(0xFFF97316),
      Color(0xFF14B8A6),
    ];
    final idx = subcategory.trim().hashCode.abs() % accents.length;
    return [primary, accents[idx]];
  }

  static const List<Map<String, dynamic>> presetIcons = [
    {'key': 'tech', 'icon': Icons.laptop_mac_rounded, 'label': 'Tecnología'},
    {'key': 'travel', 'icon': Icons.flight_takeoff_rounded, 'label': 'Viajes'},
    {'key': 'car', 'icon': Icons.directions_car_rounded, 'label': 'Vehículo'},
    {'key': 'home', 'icon': Icons.home_rounded, 'label': 'Hogar'},
    {'key': 'health', 'icon': Icons.favorite_rounded, 'label': 'Salud'},
    {'key': 'learn', 'icon': Icons.menu_book_rounded, 'label': 'Aprender'},
    {'key': 'work', 'icon': Icons.work_rounded, 'label': 'Carrera'},
    {'key': 'savings', 'icon': Icons.savings_rounded, 'label': 'Ahorro'},
  ];

  static IconData resolveIconByKey(String key) {
    for (final item in presetIcons) {
      if (item['key'] == key) {
        return item['icon'] as IconData;
      }
    }
    return Icons.track_changes_rounded;
  }
}

// ============================================================================
// MODELOS DE DATOS (COMPATIBLES CON WEB JSON Y MÓVIL)
// ============================================================================
class GoalTransaction {
  final String id;
  final String date; // YYYY-MM-DD
  final double amount; // Positivo = aumentar, Negativo = quitar
  final String note;

  GoalTransaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'amount': amount,
        'note': note,
      };

  factory GoalTransaction.fromJson(Map<String, dynamic> json) => GoalTransaction(
        id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        date: json['date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        note: json['note']?.toString() ?? '',
      );
}

class GoalModel {
  String id;
  String title;
  String category;
  String subcategory;
  String goalType; // 'financial' | 'units'
  String unit;
  double price;
  bool pinned;
  String? imagePath; // Ruta local en dispositivo
  String? imageUrl; // URL predefinida o DataURL sincronizada con Web
  String iconKey;
  List<GoalTransaction> transactions;

  GoalModel({
    required this.id,
    required this.title,
    required this.category,
    required this.subcategory,
    required this.goalType,
    required this.unit,
    required this.price,
    this.pinned = false,
    this.imagePath,
    this.imageUrl,
    this.iconKey = 'tech',
    required this.transactions,
  });

  double get savedAmount {
    final sum = transactions.fold<double>(0.0, (acc, tx) => acc + tx.amount);
    return math.max(0.0, sum);
  }

  double get remainingAmount => math.max(0.0, price - savedAmount);

  double get truncatedPercent {
    if (price <= 0) return 0.0;
    final raw = (savedAmount / price) * 100.0;
    final clamped = raw.clamp(0.0, 100.0);
    return ((clamped + 1e-9) * 100).floorToDouble() / 100.0;
  }

  double get truncatedRemainingPercent {
    final rem = (100.0 - truncatedPercent).clamp(0.0, 100.0);
    return ((rem + 1e-9) * 100).floorToDouble() / 100.0;
  }

  bool get isCompleted => savedAmount >= price && price > 0;

  Map<String, dynamic> toJson({bool includeBase64Image = false}) {
    String? webCompatibleImage = imageUrl;
    if (includeBase64Image && imagePath != null && imagePath!.isNotEmpty) {
      final f = File(imagePath!);
      if (f.existsSync()) {
        try {
          final bytes = f.readAsBytesSync();
          webCompatibleImage = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        } catch (_) {}
      }
    }
    webCompatibleImage ??= AppConstants.presetImages.first.url;

    return {
      'id': id,
      'title': title,
      'category': category,
      'subcategory': subcategory,
      'goalType': goalType,
      'unit': unit,
      'price': price,
      'pinned': pinned,
      'image': webCompatibleImage,
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'iconKey': iconKey,
      'transactions': transactions.map((t) => t.toJson()).toList(),
    };
  }

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    final rawWebImg = json['image']?.toString() ?? json['imageUrl']?.toString();
    final rawLocalPath = json['imagePath']?.toString();
    return GoalModel(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title']?.toString() ?? 'Objetivo',
      category: json['category']?.toString() ?? 'Económico',
      subcategory: json['subcategory']?.toString() ?? 'Tecnología',
      goalType: json['goalType'] == 'units' ? 'units' : 'financial',
      unit: json['unit']?.toString() ?? '',
      price: math.max(0.01, (json['price'] as num?)?.toDouble() ?? 100.0),
      pinned: json['pinned'] == true,
      imagePath: rawLocalPath,
      imageUrl: rawWebImg,
      iconKey: json['iconKey']?.toString() ?? 'tech',
      transactions: (json['transactions'] as List<dynamic>?)
              ?.map((e) => GoalTransaction.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

// ============================================================================
// ESTADO Y PERSISTENCIA LOCAL + EXPORTACIÓN/SINCRONIZACIÓN JSON Y CSV
// ============================================================================
enum CardSizeMode { large, medium, small }

class GoalsStore extends ChangeNotifier {
  static const String _kGoalsKey = 'aether_flutter_goals_v1';
  static const String _kThemeKey = 'aether_flutter_dark_v1';
  static const String _kCurrencyKey = 'aether_flutter_currency_v1';
  static const String _kOnboardedKey = 'aether_flutter_onboarded_v1';
  static const String _kCardSizeKey = 'aether_flutter_card_size_v1';

  late SharedPreferences _prefs;
  List<GoalModel> goals = [];
  bool isDarkMode = true;
  String currencyCode = 'EUR';
  bool isOnboarded = false;
  CardSizeMode cardSizeMode = CardSizeMode.large;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    isDarkMode = _prefs.getBool(_kThemeKey) ?? true;
    currencyCode = _prefs.getString(_kCurrencyKey) ?? 'EUR';
    isOnboarded = _prefs.getBool(_kOnboardedKey) ?? false;

    final savedSize = _prefs.getString(_kCardSizeKey);
    if (savedSize == 'small') {
      cardSizeMode = CardSizeMode.small;
    } else if (savedSize == 'medium') {
      cardSizeMode = CardSizeMode.medium;
    } else {
      cardSizeMode = CardSizeMode.large;
    }

    final rawGoals = _prefs.getString(_kGoalsKey);
    if (rawGoals != null && rawGoals.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(rawGoals);
        goals = decoded.map((e) => GoalModel.fromJson(e as Map<String, dynamic>)).toList();
        _sortPreservingPinned();
      } catch (_) {
        goals = [];
      }
    }
  }

  CurrencyOption get currentCurrency =>
      AppConstants.currencies.firstWhere((c) => c.code == currencyCode, orElse: () => AppConstants.currencies.first);

  Future<void> _saveGoals() async {
    final encoded = jsonEncode(goals.map((g) => g.toJson()).toList());
    await _prefs.setString(_kGoalsKey, encoded);
  }

  void _sortPreservingPinned() {
    final pinned = goals.where((g) => g.pinned).toList();
    final unpinned = goals.where((g) => !g.pinned).toList();
    goals = [...pinned, ...unpinned];
  }

  Future<void> setCardSize(CardSizeMode mode) async {
    cardSizeMode = mode;
    await _prefs.setString(_kCardSizeKey, mode.name);
    notifyListeners();
  }

  Future<void> togglePinGoal(String goalId) async {
    final idx = goals.indexWhere((g) => g.id == goalId);
    if (idx == -1) return;
    goals[idx].pinned = !goals[idx].pinned;
    _sortPreservingPinned();
    await _saveGoals();
    notifyListeners();
  }

  Future<bool> moveGoalPosition(String goalId, int delta) async {
    final idx = goals.indexWhere((g) => g.id == goalId);
    if (idx == -1) return false;
    final targetIdx = idx + delta;
    if (targetIdx < 0 || targetIdx >= goals.length) return false;
    if (goals[idx].pinned != goals[targetIdx].pinned) return false;

    final item = goals.removeAt(idx);
    goals.insert(targetIdx, item);
    await _saveGoals();
    notifyListeners();
    return true;
  }

  Future<void> toggleTheme() async {
    isDarkMode = !isDarkMode;
    await _prefs.setBool(_kThemeKey, isDarkMode);
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    currencyCode = code;
    await _prefs.setString(_kCurrencyKey, code);
    notifyListeners();
  }

  Future<void> completeOnboarding({required String selectedCurrency, required bool withSamples}) async {
    currencyCode = selectedCurrency;
    await _prefs.setString(_kCurrencyKey, selectedCurrency);
    if (withSamples && goals.isEmpty) {
      goals = _buildSampleGoals();
      await _saveGoals();
    }
    isOnboarded = true;
    await _prefs.setBool(_kOnboardedKey, true);
    notifyListeners();
  }

  Future<void> reopenOnboarding() async {
    isOnboarded = false;
    await _prefs.setBool(_kOnboardedKey, false);
    notifyListeners();
  }

  Future<void> resetAllData() async {
    await _prefs.remove(_kGoalsKey);
    await _prefs.remove(_kCurrencyKey);
    await _prefs.remove(_kOnboardedKey);
    await _prefs.remove(_kCardSizeKey);
    goals = [];
    currencyCode = 'EUR';
    cardSizeMode = CardSizeMode.large;
    isOnboarded = false;
    notifyListeners();
  }

  // Exporta un respaldo JSON 100% compatible con la Web Local y el Móvil
  String buildSyncJsonString() {
    final payload = {
      'app': 'Metas Personales',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'currency': currencyCode,
      'cardSize': cardSizeMode.name,
      'goals': goals.map((g) => g.toJson(includeBase64Image: true)).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> exportAndShareBackupJson() async {
    final jsonStr = buildSyncJsonString();
    final dir = await getTemporaryDirectory();
    final dateTag = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final file = File('${dir.path}/metas-personales-respaldo-$dateTag.json');
    await file.writeAsString(jsonStr, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'Respaldo Metas Personales ($dateTag)',
    );
  }

  Future<int> importBackupFromJsonString(String rawJson) async {
    final dynamic decoded = jsonDecode(rawJson);
    List<dynamic>? rawGoals;
    if (decoded is List) {
      rawGoals = decoded;
    } else if (decoded is Map<String, dynamic>) {
      rawGoals = decoded['goals'] as List<dynamic>?;
      final importedCurrency = decoded['currency']?.toString();
      if (importedCurrency != null && AppConstants.currencies.any((c) => c.code == importedCurrency)) {
        currencyCode = importedCurrency;
        await _prefs.setString(_kCurrencyKey, currencyCode);
      }
      final importedSize = decoded['cardSize']?.toString();
      if (importedSize == 'small') {
        cardSizeMode = CardSizeMode.small;
        await _prefs.setString(_kCardSizeKey, 'small');
      } else if (importedSize == 'medium') {
        cardSizeMode = CardSizeMode.medium;
        await _prefs.setString(_kCardSizeKey, 'medium');
      } else if (importedSize == 'large') {
        cardSizeMode = CardSizeMode.large;
        await _prefs.setString(_kCardSizeKey, 'large');
      }
    }

    if (rawGoals == null) {
      throw const FormatException('Estructura de JSON no válida');
    }

    final dir = await getApplicationDocumentsDirectory();
    final List<GoalModel> parsedGoals = [];

    for (final item in rawGoals) {
      if (item is! Map<String, dynamic>) continue;
      final goal = GoalModel.fromJson(item);

      // Si viene una foto embebida en base64 desde la app web, la guardamos localmente en el móvil
      final imgStr = goal.imageUrl ?? '';
      if (imgStr.startsWith('data:image/') && imgStr.contains(',')) {
        try {
          final base64Part = imgStr.split(',').last;
          final bytes = base64Decode(base64Part);
          final localImgFile = File('${dir.path}/goal_img_${goal.id}.jpg');
          await localImgFile.writeAsBytes(bytes, flush: true);
          goal.imagePath = localImgFile.path;
        } catch (_) {}
      }

      parsedGoals.add(goal);
    }

    goals = parsedGoals;
    _sortPreservingPinned();
    isOnboarded = true;
    await _prefs.setBool(_kOnboardedKey, true);
    await _saveGoals();
    notifyListeners();
    return goals.length;
  }

  // Exporta el historial de una meta en formato Hoja de Cálculo (.CSV)
  Future<void> exportGoalHistoryCsv(GoalModel goal) async {
    const sep = ';';
    String esc(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';

    final lines = <String>[
      ['Meta', goal.title].map(esc).join(sep),
      ['Categoría', goal.category].map(esc).join(sep),
      ['Subcategoría', goal.subcategory].map(esc).join(sep),
      [
        'Tipo',
        goal.goalType == 'units' ? 'Unidades (${goal.unit.isEmpty ? 'unidades' : goal.unit})' : 'Económico ($currencyCode)'
      ].map(esc).join(sep),
      ['Meta Total', goal.price].map(esc).join(sep),
      ['Total Avanzado', goal.savedAmount].map(esc).join(sep),
      ['Monto Faltante', goal.remainingAmount].map(esc).join(sep),
      ['Progreso', formatPercent(goal.truncatedPercent)].map(esc).join(sep),
      '',
      ['Fecha', 'Tipo', 'Concepto', 'Importe / Cantidad', 'Monto Faltante Acumulado'].map(esc).join(sep),
    ];

    final chronological = [...goal.transactions]..sort((a, b) => a.date.compareTo(b.date));
    double running = 0;
    for (final tx in chronological) {
      running += tx.amount;
      final remAfter = math.max(0.0, goal.price - running);
      lines.add([
        tx.date,
        tx.amount >= 0 ? 'Aumento' : 'Retiro / Ajuste',
        tx.note.isEmpty ? (tx.amount >= 0 ? 'Avance registrado' : 'Ajuste / retiro') : tx.note,
        tx.amount,
        remAfter,
      ].map(esc).join(sep));
    }

    final csvBody = '\uFEFF${lines.join('\r\n')}';
    final dir = await getTemporaryDirectory();
    final slug = goal.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final dateTag = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final file = File('${dir.path}/historial-$slug-$dateTag.csv');
    await file.writeAsString(csvBody, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Historial ${goal.title} ($dateTag)',
    );
  }

  String formatCurrency(double amount, [String? overrideCode]) {
    final curr = AppConstants.currencies.firstWhere(
      (c) => c.code == (overrideCode ?? currencyCode),
      orElse: () => currentCurrency,
    );
    try {
      final f = NumberFormat.currency(
        locale: curr.locale,
        symbol: curr.symbol,
        decimalDigits: 2,
      );
      return f.format(amount);
    } catch (_) {
      return '${amount.toStringAsFixed(2)} ${curr.symbol}';
    }
  }

  String formatGoalValue(double amount, GoalModel goal) {
    if (goal.goalType != 'units') {
      return formatCurrency(amount);
    }
    final isWhole = amount % 1 == 0;
    final numFormatted = NumberFormat.decimalPatternDigits(
      locale: currentCurrency.locale,
      decimalDigits: isWhole ? 0 : 2,
    ).format(amount);
    final unitText = goal.unit.trim().isEmpty ? 'unidades' : goal.unit.trim();
    return '$numFormatted $unitText';
  }

  String formatPercent(double percent) {
    final truncated = ((math.max(0.0, percent) + 1e-9) * 100).floorToDouble() / 100.0;
    return '${truncated.toStringAsFixed(2).replaceAll('.', ',')}%';
  }

  Future<void> addGoal(GoalModel goal) async {
    // Las nuevas metas se añaden hacia abajo (debajo de las fijadas y existentes)
    goals.add(goal);
    _sortPreservingPinned();
    await _saveGoals();
    notifyListeners();
  }

  Future<void> updateGoal(GoalModel updated) async {
    final idx = goals.indexWhere((g) => g.id == updated.id);
    if (idx != -1) {
      goals[idx] = updated;
      _sortPreservingPinned();
      await _saveGoals();
      notifyListeners();
    }
  }

  Future<void> deleteGoal(String goalId) async {
    goals.removeWhere((g) => g.id == goalId);
    await _saveGoals();
    notifyListeners();
  }

  Future<bool> addTransaction(String goalId, GoalTransaction tx) async {
    final idx = goals.indexWhere((g) => g.id == goalId);
    if (idx == -1) return false;
    final wasCompleted = goals[idx].isCompleted;
    goals[idx].transactions.add(tx);
    await _saveGoals();
    notifyListeners();
    return !wasCompleted && goals[idx].isCompleted;
  }

  Future<bool> updateTransaction(String goalId, GoalTransaction tx) async {
    final gIdx = goals.indexWhere((g) => g.id == goalId);
    if (gIdx == -1) return false;
    final tIdx = goals[gIdx].transactions.indexWhere((t) => t.id == tx.id);
    if (tIdx == -1) return false;
    final wasCompleted = goals[gIdx].isCompleted;
    goals[gIdx].transactions[tIdx] = tx;
    await _saveGoals();
    notifyListeners();
    return !wasCompleted && goals[gIdx].isCompleted;
  }

  Future<void> deleteTransaction(String goalId, String txId) async {
    final gIdx = goals.indexWhere((g) => g.id == goalId);
    if (gIdx == -1) return;
    goals[gIdx].transactions.removeWhere((t) => t.id == txId);
    await _saveGoals();
    notifyListeners();
  }

  double get totalFinancialSaved =>
      goals.where((g) => g.goalType != 'units').fold(0.0, (sum, g) => sum + g.savedAmount);

  double get totalFinancialTarget =>
      goals.where((g) => g.goalType != 'units').fold(0.0, (sum, g) => sum + g.price);

  double get globalPercent {
    if (totalFinancialTarget <= 0) return 0.0;
    final raw = ((totalFinancialSaved / totalFinancialTarget) * 100.0).clamp(0.0, 100.0);
    return ((raw + 1e-9) * 100).floorToDouble() / 100.0;
  }

  List<GoalModel> _buildSampleGoals() {
    return [
      GoalModel(
        id: 'goal-1',
        title: 'MacBook Pro 16" M4',
        category: 'Económico',
        subcategory: 'Tecnología',
        goalType: 'financial',
        unit: '',
        price: 2600,
        pinned: true,
        imageUrl: AppConstants.presetImages[0].url,
        iconKey: 'tech',
        transactions: [
          GoalTransaction(id: 'tx-101', date: '2026-10-05', amount: 850, note: 'Ahorro inicial'),
          GoalTransaction(id: 'tx-102', date: '2026-11-01', amount: 450, note: 'Aporte mensual'),
          GoalTransaction(id: 'tx-103', date: '2026-11-28', amount: 390, note: 'Ingreso extra'),
        ],
      ),
      GoalModel(
        id: 'goal-2',
        title: 'Viaje a Kioto y Tokio',
        category: 'Económico',
        subcategory: 'Viajes',
        goalType: 'financial',
        unit: '',
        price: 3500,
        pinned: false,
        imageUrl: AppConstants.presetImages[1].url,
        iconKey: 'travel',
        transactions: [
          GoalTransaction(id: 'tx-201', date: '2026-09-15', amount: 1000, note: 'Fondo vacaciones'),
          GoalTransaction(id: 'tx-202', date: '2026-11-18', amount: -150, note: 'Compra anticipada de maleta'),
        ],
      ),
      GoalModel(
        id: 'goal-3',
        title: 'Dominar 24 Módulos de Inglés',
        category: 'Aprender',
        subcategory: 'Idiomas',
        goalType: 'units',
        unit: 'módulos',
        price: 24,
        pinned: false,
        imageUrl: AppConstants.presetImages[4].url,
        iconKey: 'learn',
        transactions: [
          GoalTransaction(id: 'tx-301', date: '2026-10-02', amount: 6, note: 'Gramática básica'),
          GoalTransaction(id: 'tx-302', date: '2026-11-12', amount: 8, note: 'Práctica oral'),
        ],
      ),
    ];
  }
}

// ============================================================================
// APP PRINCIPAL CON TEMA OSCURO POR DEFECTO
// ============================================================================
class AetherGoalsApp extends StatelessWidget {
  final GoalsStore store;

  const AetherGoalsApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Metas Personales',
          debugShowCheckedModeBanner: false,
          themeMode: store.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorSchemeSeed: const Color(0xFF0284C7),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorSchemeSeed: const Color(0xFF0EA5E9),
            scaffoldBackgroundColor: const Color(0xFF09090B),
          ),
          home: store.isOnboarded
              ? DashboardScreen(store: store)
              : OnboardingScreen(store: store),
        );
      },
    );
  }
}

// ============================================================================
// PANTALLA DE BIENVENIDA (PRIMERA APERTURA)
// ============================================================================
class OnboardingScreen extends StatefulWidget {
  final GoalsStore store;
  const OnboardingScreen({super.key, required this.store});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late String _selectedCurrency;
  bool _withSamples = true;

  @override
  void initState() {
    super.initState();
    _selectedCurrency = widget.store.currencyCode;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withOpacity(0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.track_changes_rounded, color: Colors.white, size: 38),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Tus metas, bajo control',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Organiza tus objetivos financieros, de salud, aprendizaje o proyectos personales con seguimiento visual y sincronización local.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 28),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '1. ELIGE TU DIVISA PRINCIPAL',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: _selectedCurrency,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: cs.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          items: AppConstants.currencies
                              .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedCurrency = val);
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Vista previa:', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                            Text(
                              widget.store.formatCurrency(1250, _selectedCurrency),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0EA5E9)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    '2. ¿CÓMO QUIERES EMPEZAR?',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  _OnboardingChoiceTile(
                    title: 'Con metas de ejemplo',
                    subtitle: 'Explora 3 objetivos con fotos listos para probar y editar.',
                    selected: _withSamples,
                    onTap: () => setState(() => _withSamples = true),
                  ),
                  const SizedBox(height: 10),
                  _OnboardingChoiceTile(
                    title: 'Empezar desde cero',
                    subtitle: 'Lista vacía para añadir tus propios objetivos.',
                    selected: !_withSamples,
                    onTap: () => setState(() => _withSamples = false),
                  ),
                  const SizedBox(height: 26),

                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => widget.store.completeOnboarding(
                      selectedCurrency: _selectedCurrency,
                      withSamples: _withSamples,
                    ),
                    child: const Text('Comenzar ahora', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingChoiceTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _OnboardingChoiceTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0284C7).withOpacity(0.14) : cs.surfaceContainerHighest.withOpacity(0.35),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFF0EA5E9) : cs.outlineVariant.withOpacity(0.4),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? const Color(0xFF0EA5E9) : cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// DELEGADO PARA CABECERA FIJA CON LOS 3 CUADROS DE RESUMEN GLOBAL
// ============================================================================
class _StickySummaryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final GoalsStore store;
  final Color bgColor;
  final Color borderColor;

  _StickySummaryHeaderDelegate({
    required this.store,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  double get minExtent => 84;

  @override
  double get maxExtent => 84;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent ? borderColor : borderColor.withOpacity(0.35),
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              title: 'AHORRADO',
              value: store.formatCurrency(store.totalFinancialSaved),
              valueColor: const Color(0xFF10B981),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCard(
              title: 'META GLOBAL',
              value: store.formatCurrency(store.totalFinancialTarget),
              valueColor: cs.onSurface,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCard(
              title: 'PROGRESO',
              value: store.formatPercent(store.globalPercent),
              valueColor: const Color(0xFF0EA5E9),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickySummaryHeaderDelegate oldDelegate) => true;
}

// ============================================================================
// PANTALLA PRINCIPAL (DASHBOARD + CUADROS FIJOS + 3 TAMAÑOS + PIN + ORDEN)
// ============================================================================
class DashboardScreen extends StatefulWidget {
  final GoalsStore store;
  const DashboardScreen({super.key, required this.store});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedCategory = 'Todas';
  bool _isReorderMode = false;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final categories = ['Todas', ...AppConstants.categories.keys];

    final filteredGoals = _selectedCategory == 'Todas'
        ? store.goals
        : store.goals.where((g) => g.category == _selectedCategory).toList();

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: const Text(
          'Metas Personales',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // Cuadros de Resumen Global FIJOS (no hacen scroll)
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickySummaryHeaderDelegate(
              store: store,
              bgColor: bgColor,
              borderColor: cs.outlineVariant,
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Barra de controles: 3 tamaños de tarjeta + botón Ordenar
                Row(
                  children: [
                    // Selector de 3 tamaños: Grande | Mediana | Pequeña (2 columnas)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: cs.outlineVariant.withOpacity(0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SizeTogglePill(
                            icon: Icons.crop_landscape_rounded,
                            label: 'Grande',
                            selected: store.cardSizeMode == CardSizeMode.large,
                            onTap: () => store.setCardSize(CardSizeMode.large),
                          ),
                          _SizeTogglePill(
                            icon: Icons.view_agenda_outlined,
                            label: 'Mediana',
                            selected: store.cardSizeMode == CardSizeMode.medium,
                            onTap: () => store.setCardSize(CardSizeMode.medium),
                          ),
                          _SizeTogglePill(
                            icon: Icons.grid_view_rounded,
                            label: 'Pequeña',
                            selected: store.cardSizeMode == CardSizeMode.small,
                            onTap: () => store.setCardSize(CardSizeMode.small),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Botón Modo Ordenar
                    InkWell(
                      onTap: () => setState(() => _isReorderMode = !_isReorderMode),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                        decoration: BoxDecoration(
                          color: _isReorderMode
                              ? const Color(0xFF0284C7)
                              : cs.surfaceContainerHighest.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _isReorderMode
                                ? const Color(0xFF38BDF8)
                                : cs.outlineVariant.withOpacity(0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isReorderMode ? Icons.check_rounded : Icons.swap_vert_rounded,
                              size: 16,
                              color: _isReorderMode ? Colors.white : const Color(0xFF0EA5E9),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isReorderMode ? 'Listo' : 'Ordenar',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _isReorderMode ? Colors.white : cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Filtros de Categoría
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final selected = cat == _selectedCategory;
                      final catColor = cat == 'Todas'
                          ? const Color(0xFF0284C7)
                          : AppConstants.getCategoryColor(cat);
                      return ChoiceChip(
                        avatar: cat == 'Todas'
                            ? null
                            : Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: selected ? Colors.white : catColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                        label: Text(cat),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedCategory = cat),
                        selectedColor: catColor,
                        side: BorderSide(
                          color: selected ? catColor : catColor.withOpacity(0.35),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? (catColor.computeLuminance() > 0.55 ? Colors.black : Colors.white)
                              : cs.onSurface,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Tarjetas de Objetivos (1 columna en Grande/Mediana, Cuadrícula 2 columnas en Pequeña)
                if (filteredGoals.isEmpty)
                  _EmptyGoalsCard(onCreateTap: () => _openGoalForm(context))
                else if (store.cardSizeMode == CardSizeMode.small)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: filteredGoals.length,
                    itemBuilder: (context, index) {
                      final goal = filteredGoals[index];
                      return _GoalCard(
                        goal: goal,
                        store: store,
                        sizeMode: CardSizeMode.small,
                        isReorderMode: _isReorderMode,
                        canMoveUp: index > 0 && filteredGoals[index - 1].pinned == goal.pinned,
                        canMoveDown:
                            index < filteredGoals.length - 1 && filteredGoals[index + 1].pinned == goal.pinned,
                        onMoveUp: () => store.moveGoalPosition(goal.id, -1),
                        onMoveDown: () => store.moveGoalPosition(goal.id, 1),
                        onTogglePin: () => store.togglePinGoal(goal.id),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GoalDetailScreen(store: store, goalId: goal.id),
                          ),
                        ),
                        onEdit: () => _openGoalForm(context, existingGoal: goal),
                        onDelete: () => _confirmDeleteGoal(context, goal),
                      );
                    },
                  )
                else
                  ...List.generate(filteredGoals.length, (index) {
                    final goal = filteredGoals[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _GoalCard(
                        goal: goal,
                        store: store,
                        sizeMode: store.cardSizeMode,
                        isReorderMode: _isReorderMode,
                        canMoveUp: index > 0 && filteredGoals[index - 1].pinned == goal.pinned,
                        canMoveDown:
                            index < filteredGoals.length - 1 && filteredGoals[index + 1].pinned == goal.pinned,
                        onMoveUp: () => store.moveGoalPosition(goal.id, -1),
                        onMoveDown: () => store.moveGoalPosition(goal.id, 1),
                        onTogglePin: () => store.togglePinGoal(goal.id),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GoalDetailScreen(store: store, goalId: goal.id),
                          ),
                        ),
                        onEdit: () => _openGoalForm(context, existingGoal: goal),
                        onDelete: () => _confirmDeleteGoal(context, goal),
                      ),
                    );
                  }),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF18181B).withOpacity(0.62)
                    : Colors.white.withOpacity(0.68),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withOpacity(0.14)
                      : Colors.black.withOpacity(0.08),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.35 : 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _GlassNavBarItem(
                      icon: Icons.track_changes_rounded,
                      label: 'Objetivos',
                      isActive: true,
                      onTap: () {},
                    ),
                  ),
                  // Botón '+' solo icono bien estético (sin texto)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: GestureDetector(
                      onTap: () => _openGoalForm(context),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0284C7).withOpacity(0.45),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: Colors.white.withOpacity(0.25), width: 1),
                        ),
                        child: const Icon(Icons.add_rounded, size: 28, color: Colors.white),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _GlassNavBarItem(
                      icon: Icons.settings_rounded,
                      label: 'Configuración',
                      onTap: () => _openSettings(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openGoalForm(BuildContext context, {GoalModel? existingGoal}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => GoalFormSheet(store: widget.store, existingGoal: existingGoal),
    );
  }

  void _confirmDeleteGoal(BuildContext context, GoalModel goal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar objetivo?'),
        content: Text('Se borrará "${goal.title}" y todo su historial.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              widget.store.deleteGoal(goal.id);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _openSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SettingsSheet(store: widget.store),
    );
  }
}

class _SizeTogglePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SizeTogglePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0284C7) : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: selected ? Colors.white : cs.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassNavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _GlassNavBarItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = isActive ? const Color(0xFF38BDF8) : cs.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color valueColor;

  const _SummaryCard({required this.title, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: valueColor)),
          ),
        ],
      ),
    );
  }
}

class _EmptyGoalsCard extends StatelessWidget {
  final VoidCallback onCreateTap;
  const _EmptyGoalsCard({required this.onCreateTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.35),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
      ),
      child: Column(
        children: [
          const Icon(Icons.add_circle_outline_rounded, size: 46, color: Color(0xFF0EA5E9)),
          const SizedBox(height: 12),
          const Text('Aún no tienes objetivos aquí', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Toca el botón "+" en la barra inferior para crear tu primer objetivo con foto, categoría y meta.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
            onPressed: onCreateTap,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Crear primer objetivo'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TARJETA DE OBJETIVO EN LA PÁGINA PRINCIPAL (3 TAMAÑOS + PIN + ORDEN)
// ============================================================================
class _GoalCard extends StatelessWidget {
  final GoalModel goal;
  final GoalsStore store;
  final CardSizeMode sizeMode;
  final bool isReorderMode;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onTogglePin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GoalCard({
    required this.goal,
    required this.store,
    required this.sizeMode,
    required this.isReorderMode,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onTogglePin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = goal.truncatedPercent;
    final catColor = AppConstants.getCategoryColor(goal.category);
    final subGradient = AppConstants.getSubcategoryGradient(goal.category, goal.subcategory);
    final isSmall = sizeMode == CardSizeMode.small;
    final isMedium = sizeMode == CardSizeMode.medium;

    final bannerHeight = isSmall ? 84.0 : (isMedium ? 105.0 : 150.0);

    return InkWell(
      onTap: isReorderMode ? null : onTap,
      borderRadius: BorderRadius.circular(isSmall ? 18 : 24),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(0.4),
          borderRadius: BorderRadius.circular(isSmall ? 18 : 24),
          border: Border.all(
            color: goal.pinned
                ? const Color(0xFFF59E0B).withOpacity(0.75)
                : (_isReorderBorder(isReorderMode, catColor)),
            width: goal.pinned || isReorderMode ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: bannerHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GoalImageBanner(
                    imagePath: goal.imagePath,
                    imageUrl: goal.imageUrl,
                    iconKey: goal.iconKey,
                    gradientColors: subGradient,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withOpacity(0.76), Colors.transparent],
                      ),
                    ),
                  ),
                  // Botones superiores: Fijar / Ordenar / Editar / Eliminar
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: isReorderMode
                          ? [
                              _MiniIconBtn(
                                icon: Icons.keyboard_arrow_up_rounded,
                                bg: canMoveUp ? const Color(0xFF0284C7) : Colors.black38,
                                onTap: canMoveUp ? onMoveUp : () {},
                              ),
                              const SizedBox(width: 4),
                              _MiniIconBtn(
                                icon: Icons.keyboard_arrow_down_rounded,
                                bg: canMoveDown ? const Color(0xFF0284C7) : Colors.black38,
                                onTap: canMoveDown ? onMoveDown : () {},
                              ),
                            ]
                          : [
                              _MiniIconBtn(
                                icon: goal.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                                bg: goal.pinned ? const Color(0xFFF59E0B) : Colors.black54,
                                fg: goal.pinned ? Colors.black : Colors.white,
                                onTap: onTogglePin,
                              ),
                              if (!isSmall) ...[
                                const SizedBox(width: 5),
                                _MiniIconBtn(icon: Icons.edit_rounded, onTap: onEdit),
                                const SizedBox(width: 5),
                                _MiniIconBtn(icon: Icons.delete_outline_rounded, onTap: onDelete),
                              ],
                            ],
                    ),
                  ),
                  // Etiquetas y Porcentaje
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 6,
                    child: Row(
                      children: [
                        if (goal.pinned && isSmall)
                          Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Fijado',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.black),
                            ),
                          ),
                        if (!isSmall) ...[
                          _TagPill(
                            text: goal.category,
                            bg: catColor.withOpacity(0.92),
                            fg: catColor.computeLuminance() > 0.55 ? Colors.black : Colors.white,
                          ),
                          const SizedBox(width: 5),
                          if (goal.subcategory.isNotEmpty)
                            Flexible(
                              child: _GradientTagPill(
                                text: goal.subcategory,
                                colors: subGradient,
                              ),
                            ),
                        ],
                        const Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? 7 : 10,
                            vertical: isSmall ? 3 : 5,
                          ),
                          decoration: BoxDecoration(
                            color: goal.isCompleted ? const Color(0xFF10B981) : cs.surface.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            store.formatPercent(pct),
                            style: TextStyle(
                              fontSize: isSmall ? 10.5 : 12,
                              fontWeight: FontWeight.w800,
                              color: goal.isCompleted ? Colors.black : cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.all(isSmall ? 10 : (isMedium ? 12 : 14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          goal.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isSmall ? 13 : (isMedium ? 15 : 17),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!isSmall)
                        Text(
                          '${goal.transactions.length} mov.',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                        ),
                    ],
                  ),
                  SizedBox(height: isSmall ? 6 : 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: pct / 100.0,
                      minHeight: isSmall ? 5 : 7,
                      backgroundColor: cs.outlineVariant.withOpacity(0.3),
                      color: goal.isCompleted ? const Color(0xFF10B981) : const Color(0xFF0284C7),
                    ),
                  ),
                  SizedBox(height: isSmall ? 8 : 11),
                  if (isSmall)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Avanzado', style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                            Flexible(
                              child: Text(
                                store.formatGoalValue(goal.savedAmount, goal),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(goal.goalType == 'units' ? 'Meta' : 'Precio',
                                style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                            Flexible(
                              child: Text(
                                store.formatGoalValue(goal.price, goal),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Avanzado', style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant)),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    store.formatGoalValue(goal.savedAmount, goal),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BlueWaterFillCard(
                            progress: pct / 100.0,
                            label: goal.goalType == 'units' ? 'Meta' : 'Precio',
                            value: store.formatGoalValue(goal.price, goal),
                            alignEnd: true,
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
    );
  }

  Color _isReorderBorder(bool reorder, Color catColor) {
    return reorder ? const Color(0xFF38BDF8) : catColor.withOpacity(0.35);
  }
}

class _MiniIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;

  const _MiniIconBtn({
    required this.icon,
    required this.onTap,
    this.bg = Colors.black54,
    this.fg = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 15, color: fg),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _TagPill({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _GradientTagPill extends StatelessWidget {
  final String text;
  final List<Color> colors;
  const _GradientTagPill({required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.28), width: 0.8),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black45, blurRadius: 3)],
        ),
      ),
    );
  }
}

// ============================================================================
// RECTÁNGULO CON AGUA AZUL ANIMADA LLENÁNDOSE
// ============================================================================
class BlueWaterFillCard extends StatefulWidget {
  final double progress;
  final String label;
  final String value;
  final bool alignEnd;

  const BlueWaterFillCard({
    super.key,
    required this.progress,
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  State<BlueWaterFillCard> createState() => _BlueWaterFillCardState();
}

class _BlueWaterFillCardState extends State<BlueWaterFillCard> with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final clamped = widget.progress.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0284C7).withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.32)),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _waveCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _WaterWavePainter(
                      progress: clamped,
                      phase: _waveCtrl.value * 2 * math.pi,
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(9),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: widget.alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.value,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WaterWavePainter extends CustomPainter {
  final double progress;
  final double phase;

  _WaterWavePainter({required this.progress, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final waterTop = size.height * (1.0 - progress);
    final amplitude = progress >= 0.99 ? 1.0 : 3.2;

    final backPaint = Paint()..color = const Color(0xFF38BDF8).withOpacity(0.28);
    final backPath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = waterTop + math.sin((x / math.max(1, size.width)) * 2 * math.pi - phase) * amplitude;
      backPath.lineTo(x, y);
    }
    backPath.lineTo(size.width, size.height);
    backPath.close();
    canvas.drawPath(backPath, backPaint);

    final frontPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF38BDF8).withOpacity(0.45),
          const Color(0xFF2563EB).withOpacity(0.65),
        ],
      ).createShader(Rect.fromLTWH(0, waterTop, size.width, size.height - waterTop));

    final frontPath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = waterTop + math.cos((x / math.max(1, size.width)) * 2 * math.pi + phase) * amplitude;
      frontPath.lineTo(x, y);
    }
    frontPath.lineTo(size.width, size.height);
    frontPath.close();
    canvas.drawPath(frontPath, frontPaint);
  }

  @override
  bool shouldRepaint(covariant _WaterWavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.phase != phase;
}

// ============================================================================
// PANTALLA DE DETALLE DEL OBJETIVO (EXPORTAR HOJA DE CÁLCULO CSV + HISTORIAL)
// ============================================================================
class GoalDetailScreen extends StatefulWidget {
  final GoalsStore store;
  final String goalId;

  const GoalDetailScreen({super.key, required this.store, required this.goalId});

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _confettiCtrl;
  bool _showConfetti = false;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _triggerConfetti() {
    setState(() => _showConfetti = true);
    _confettiCtrl.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final idx = widget.store.goals.indexWhere((g) => g.id == widget.goalId);
        if (idx == -1) {
          return const Scaffold(body: Center(child: Text('Objetivo no encontrado')));
        }
        final goal = widget.store.goals[idx];
        final cs = Theme.of(context).colorScheme;
        final pct = goal.truncatedPercent;
        final catColor = AppConstants.getCategoryColor(goal.category);
        final subGradient = AppConstants.getSubcategoryGradient(goal.category, goal.subcategory);

        final chronological = [...goal.transactions]..sort((a, b) => a.date.compareTo(b.date));
        double running = 0;
        final rows = chronological.map((tx) {
          running += tx.amount;
          final rem = math.max(0.0, goal.price - running);
          return _EnrichedTx(tx: tx, remainingAfter: rem);
        }).toList().reversed.toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalle del Objetivo', style: TextStyle(fontWeight: FontWeight.w700)),
            actions: [
              IconButton(
                tooltip: 'Exportar Hoja de Cálculo (.CSV)',
                icon: const Icon(Icons.table_chart_rounded, color: Color(0xFF10B981)),
                onPressed: () async {
                  await widget.store.exportGoalHistoryCsv(goal);
                },
              ),
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  builder: (_) => GoalFormSheet(store: widget.store, existingGoal: goal),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('¿Eliminar objetivo?'),
                      content: Text('Se borrará "${goal.title}" y todo su historial.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Eliminar'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    await widget.store.deleteGoal(goal.id);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: SizedBox(
                                      height: 110,
                                      width: double.infinity,
                                      child: GoalImageBanner(
                                        imagePath: goal.imagePath,
                                        imageUrl: goal.imageUrl,
                                        iconKey: goal.iconKey,
                                        gradientColors: subGradient,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _TagPill(
                                        text: goal.category,
                                        bg: catColor,
                                        fg: catColor.computeLuminance() > 0.55 ? Colors.black : Colors.white,
                                      ),
                                      _GradientTagPill(
                                        text: goal.subcategory,
                                        colors: subGradient,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(goal.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),

                            _CircularProgressCornerWidget(
                              percent: pct,
                              formattedPercent: widget.store.formatPercent(pct),
                              formattedRemaining: widget.store.formatPercent(goal.truncatedRemainingPercent),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('AVANZADO', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF10B981))),
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        widget.store.formatGoalValue(goal.savedAmount, goal),
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF10B981)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('FALTANTE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber.shade700)),
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        widget.store.formatGoalValue(goal.remainingAmount, goal),
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.amber.shade700),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: BlueWaterFillCard(
                                progress: pct / 100.0,
                                label: goal.goalType == 'units' ? 'META TOTAL' : 'PRECIO META',
                                value: widget.store.formatGoalValue(goal.price, goal),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Historial + Botón Exportar Hoja de Cálculo (.CSV) + Añadir avance
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Historial', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                  Text('${goal.transactions.length} registros', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF10B981),
                                side: BorderSide(color: const Color(0xFF10B981).withOpacity(0.45)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                              ),
                              onPressed: () => widget.store.exportGoalHistoryCsv(goal),
                              icon: const Icon(Icons.table_chart_rounded, size: 16),
                              label: const Text('Excel / CSV', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF0284C7),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                              onPressed: () => _openTxModal(context, goal),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Avance', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (rows.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'No hay movimientos registrados todavía.',
                                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                              ),
                            ),
                          )
                        else
                          ...rows.map(
                            (row) => _TransactionTile(
                              row: row,
                              goal: goal,
                              store: widget.store,
                              onEdit: () => _openTxModal(context, goal, existingTx: row.tx),
                              onDelete: () => widget.store.deleteTransaction(goal.id, row.tx.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              if (_showConfetti)
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _confettiCtrl,
                    builder: (context, _) => CustomPaint(
                      size: MediaQuery.of(context).size,
                      painter: _ConfettiPainter(progress: _confettiCtrl.value),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _openTxModal(BuildContext context, GoalModel goal, {GoalTransaction? existingTx}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => TransactionFormSheet(
        store: widget.store,
        goal: goal,
        existingTx: existingTx,
        onGoalCompleted: () => _triggerConfetti(),
      ),
    );
  }
}

class _EnrichedTx {
  final GoalTransaction tx;
  final double remainingAfter;
  _EnrichedTx({required this.tx, required this.remainingAfter});
}

class _TransactionTile extends StatelessWidget {
  final _EnrichedTx row;
  final GoalModel goal;
  final GoalsStore store;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TransactionTile({
    required this.row,
    required this.goal,
    required this.store,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isPositive = row.tx.amount >= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.75),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.tx.date, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(
                  row.tx.note.isEmpty ? (isPositive ? 'Avance registrado' : 'Ajuste / retiro') : row.tx.note,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  'Faltante: ${store.formatGoalValue(row.remainingAfter, goal)}',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isPositive ? '+' : ''}${store.formatGoalValue(row.tx.amount, goal)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: isPositive ? const Color(0xFF10B981) : Colors.redAccent,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  InkWell(
                    onTap: onEdit,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Icon(Icons.edit_rounded, size: 17, color: cs.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onDelete,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(Icons.delete_outline_rounded, size: 17, color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// GRÁFICA CIRCULAR EN LA ESQUINA SUPERIOR DERECHA
// ============================================================================
class _CircularProgressCornerWidget extends StatelessWidget {
  final double percent;
  final String formattedPercent;
  final String formattedRemaining;

  const _CircularProgressCornerWidget({
    required this.percent,
    required this.formattedPercent,
    required this.formattedRemaining,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.35)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 102,
            height: 102,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 94,
                  height: 94,
                  child: CircularProgressIndicator(
                    value: (percent / 100.0).clamp(0.0, 1.0),
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: cs.outlineVariant.withOpacity(0.35),
                    color: const Color(0xFF10B981),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formattedPercent, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    Text('avanzado', style: TextStyle(fontSize: 9, color: cs.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('Avanzado: $formattedPercent', style: const TextStyle(fontSize: 10)),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(color: cs.outlineVariant, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('Faltante: $formattedRemaining', style: const TextStyle(fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// FORMULARIO CREAR / EDITAR OBJETIVO (CON FOTOS PREDEFINIDAS DE LA WEB Y GALERÍA)
// ============================================================================
class GoalFormSheet extends StatefulWidget {
  final GoalsStore store;
  final GoalModel? existingGoal;

  const GoalFormSheet({super.key, required this.store, this.existingGoal});

  @override
  State<GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<GoalFormSheet> {
  final _titleCtrl = TextEditingController();
  final _customSubcatCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _initialCtrl = TextEditingController();

  String _category = 'Económico';
  String _subcategory = 'Tecnología';
  String _goalType = 'financial';
  String? _imagePath;
  String? _imageUrl;
  String _iconKey = 'tech';

  @override
  void initState() {
    super.initState();
    final g = widget.existingGoal;
    if (g != null) {
      _titleCtrl.text = g.title;
      _category = AppConstants.categories.containsKey(g.category) ? g.category : 'Económico';
      final subs = AppConstants.categories[_category]!.subcategories;
      if (subs.contains(g.subcategory)) {
        _subcategory = g.subcategory;
      } else {
        _subcategory = 'Otra...';
        _customSubcatCtrl.text = g.subcategory;
      }
      _goalType = g.goalType;
      _unitCtrl.text = g.unit;
      _priceCtrl.text = g.price.toString();
      _imagePath = g.imagePath;
      _imageUrl = g.imageUrl;
      _iconKey = g.iconKey;
    } else {
      _imageUrl = AppConstants.presetImages.first.url;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 80);
    if (picked != null) {
      setState(() {
        _imagePath = picked.path;
        _imageUrl = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final subList = [...AppConstants.categories[_category]!.subcategories, 'Otra...'];

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existingGoal == null ? 'Nuevo Objetivo' : 'Editar Objetivo',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: GoalImageBanner(
                      imagePath: _imagePath,
                      imageUrl: _imageUrl,
                      iconKey: _iconKey,
                      gradientColors: AppConstants.getSubcategoryGradient(
                        _category,
                        _subcategory == 'Otra...'
                            ? (_customSubcatCtrl.text.trim().isEmpty ? 'General' : _customSubcatCtrl.text.trim())
                            : _subcategory,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.photo_library_rounded, size: 18),
                        label: const Text('Subir foto de galería'),
                      ),
                      if (_imagePath != null || _imageUrl != null)
                        TextButton(
                          onPressed: () => setState(() {
                            _imagePath = null;
                            _imageUrl = null;
                          }),
                          child: const Text('Usar solo icono', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Galería rápida de imágenes predefinidas (idéntica a la versión web)
            const Text(
              'O elige una imagen predefinida:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.presetImages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final preset = AppConstants.presetImages[i];
                  final selected = _imagePath == null && _imageUrl == preset.url;
                  return InkWell(
                    onTap: () => setState(() {
                      _imagePath = null;
                      _imageUrl = preset.url;
                      _iconKey = preset.key;
                    }),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 68,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? const Color(0xFF0EA5E9) : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.network(
                        preset.url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.blueGrey.withOpacity(0.3),
                          child: Icon(AppConstants.resolveIconByKey(preset.key), size: 20),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Iconos rápidos alternativos
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.presetIcons.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final item = AppConstants.presetIcons[i];
                  final String key = item['key'] as String;
                  final IconData iconData = item['icon'] as IconData;
                  final selected = _imagePath == null && _imageUrl == null && _iconKey == key;
                  return InkWell(
                    onTap: () => setState(() {
                      _imagePath = null;
                      _imageUrl = null;
                      _iconKey = key;
                    }),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 42,
                      decoration: BoxDecoration(
                        color: selected ? const Color(0xFF0284C7) : Colors.grey.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(iconData, color: selected ? Colors.white : null, size: 19),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'Título del Objetivo *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(
                labelText: 'Categoría *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              items: AppConstants.categories.keys
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                final cfg = AppConstants.categories[val]!;
                setState(() {
                  _category = val;
                  _subcategory = cfg.subcategories.first;
                  _customSubcatCtrl.clear();
                  if (widget.existingGoal == null) {
                    _goalType = cfg.defaultType;
                    _unitCtrl.text = cfg.defaultUnit;
                  }
                });
              },
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _subcategory,
              decoration: InputDecoration(
                labelText: 'Subcategoría *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              items: subList.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _subcategory = val);
              },
            ),
            if (_subcategory == 'Otra...') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _customSubcatCtrl,
                decoration: InputDecoration(
                  labelText: 'Escribe tu subcategoría',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _goalType,
              decoration: InputDecoration(
                labelText: 'Tipo de medición',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              items: const [
                DropdownMenuItem(value: 'financial', child: Text('Económico (Divisa)')),
                DropdownMenuItem(value: 'units', child: Text('General (Sesiones, días, módulos...)')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _goalType = val);
              },
            ),
            if (_goalType == 'units') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _unitCtrl,
                decoration: InputDecoration(
                  labelText: 'Unidad (ej. sesiones, días, módulos)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
            const SizedBox(height: 12),

            TextField(
              controller: _priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _goalType == 'financial'
                    ? 'Precio / Meta (${widget.store.currentCurrency.symbol}) *'
                    : 'Meta Total *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),

            if (widget.existingGoal == null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _initialCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Avance inicial (Opcional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
            const SizedBox(height: 18),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () async {
                final title = _titleCtrl.text.trim();
                final price = double.tryParse(_priceCtrl.text.replaceAll(',', '.')) ?? 0;
                if (title.isEmpty || price <= 0) return;

                final finalSubcat = _subcategory == 'Otra...'
                    ? (_customSubcatCtrl.text.trim().isEmpty ? 'General' : _customSubcatCtrl.text.trim())
                    : _subcategory;

                if (widget.existingGoal != null) {
                  final updated = widget.existingGoal!
                    ..title = title
                    ..category = _category
                    ..subcategory = finalSubcat
                    ..goalType = _goalType
                    ..unit = _goalType == 'units' ? (_unitCtrl.text.trim().isEmpty ? 'unidades' : _unitCtrl.text.trim()) : ''
                    ..price = price
                    ..imagePath = _imagePath
                    ..imageUrl = _imageUrl
                    ..iconKey = _iconKey;
                  await widget.store.updateGoal(updated);
                } else {
                  final initVal = double.tryParse(_initialCtrl.text.replaceAll(',', '.')) ?? 0;
                  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                  final newGoal = GoalModel(
                    id: 'goal-${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    category: _category,
                    subcategory: finalSubcat,
                    goalType: _goalType,
                    unit: _goalType == 'units' ? (_unitCtrl.text.trim().isEmpty ? 'unidades' : _unitCtrl.text.trim()) : '',
                    price: price,
                    pinned: false,
                    imagePath: _imagePath,
                    imageUrl: _imageUrl,
                    iconKey: _iconKey,
                    transactions: initVal > 0
                        ? [
                            GoalTransaction(
                              id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
                              date: today,
                              amount: initVal,
                              note: 'Avance inicial',
                            ),
                          ]
                        : [],
                  );
                  await widget.store.addGoal(newGoal);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Guardar Objetivo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FORMULARIO AÑADIR / EDITAR MOVIMIENTO
// ============================================================================
class TransactionFormSheet extends StatefulWidget {
  final GoalsStore store;
  final GoalModel goal;
  final GoalTransaction? existingTx;
  final VoidCallback onGoalCompleted;

  const TransactionFormSheet({
    super.key,
    required this.store,
    required this.goal,
    this.existingTx,
    required this.onGoalCompleted,
  });

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isAdd = true;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTx;
    if (tx != null) {
      _isAdd = tx.amount >= 0;
      _amountCtrl.text = tx.amount.abs().toString();
      _noteCtrl.text = tx.note;
      _selectedDate = DateTime.tryParse(tx.date) ?? DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.existingTx == null ? 'Añadir Avance' : 'Editar Movimiento',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('+ Aumentar')),
              ButtonSegment(value: false, label: Text('- Quitar')),
            ],
            selected: {_isAdd},
            onSelectionChanged: (set) => setState(() => _isAdd = set.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Importe / Cantidad *',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) setState(() => _selectedDate = picked);
            },
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: Text('Fecha: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: 'Concepto / Nota (Opcional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              final raw = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
              if (raw <= 0) return;
              final signed = _isAdd ? raw : -raw;
              final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

              bool completedNow = false;
              if (widget.existingTx != null) {
                completedNow = await widget.store.updateTransaction(
                  widget.goal.id,
                  GoalTransaction(
                    id: widget.existingTx!.id,
                    date: dateStr,
                    amount: signed,
                    note: _noteCtrl.text.trim(),
                  ),
                );
              } else {
                completedNow = await widget.store.addTransaction(
                  widget.goal.id,
                  GoalTransaction(
                    id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
                    date: dateStr,
                    amount: signed,
                    note: _noteCtrl.text.trim(),
                  ),
                );
              }
              if (context.mounted) Navigator.pop(context);
              if (completedNow) widget.onGoalCompleted();
            },
            child: const Text('Guardar Movimiento', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PANEL DE CONFIGURACIÓN (EXPORTAR / RESTAURAR JSON CON WEB LOCAL + AJUSTES)
// ============================================================================
class SettingsSheet extends StatelessWidget {
  final GoalsStore store;
  const SettingsSheet({super.key, required this.store});

  Future<void> _pickAndRestoreJson(BuildContext context) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.isEmpty) return;

      final path = result.single.path;
      if (path == null) return;
      final content = await File(path).readAsString();
      final count = await store.importBackupFromJsonString(content);

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sincronizado: $count objetivos restaurados desde JSON.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al leer el archivo JSON. Verifica que sea un respaldo válido.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Configuración y Sincronización', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),

              // Bloque de Exportar / Restaurar JSON (compatible con App Web Local y otro móvil)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.sync_alt_rounded, color: Color(0xFF38BDF8), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Respaldo y Sincronización (.JSON)',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Exporta un archivo .json compatible 100% con la app Web Local o para restaurar todos tus objetivos al cambiar de teléfono.',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                            ),
                            onPressed: () => store.exportAndShareBackupJson(),
                            icon: const Icon(Icons.upload_file_rounded, size: 17),
                            label: const Text('Exportar JSON', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                            ),
                            onPressed: () => _pickAndRestoreJson(context),
                            icon: const Icon(Icons.download_rounded, size: 17),
                            label: const Text('Restaurar JSON', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: store.buildSyncJsonString()));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('JSON copiado al portapapeles.')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 14),
                        label: const Text('Copiar JSON al portapapeles', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  secondary: Icon(
                    store.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: store.isDarkMode ? const Color(0xFF38BDF8) : Colors.amber.shade700,
                  ),
                  title: const Text('Modo Oscuro', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    store.isDarkMode ? 'Tema oscuro activado' : 'Tema claro activado',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: store.isDarkMode,
                  onChanged: (_) => store.toggleTheme(),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: store.currencyCode,
                decoration: InputDecoration(
                  labelText: 'Divisa principal',
                  prefixIcon: const Icon(Icons.currency_exchange_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                items: AppConstants.currencies
                    .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) store.setCurrency(v);
                },
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  store.reopenOnboarding();
                },
                icon: const Icon(Icons.waving_hand_rounded),
                label: const Text('Volver a ver pantalla de bienvenida'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent.withOpacity(0.15),
                  foregroundColor: Colors.redAccent,
                ),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('¿Borrar datos y reiniciar app?'),
                      content: const Text('Se eliminarán todos tus objetivos y movimientos guardados en este dispositivo.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Borrar todo'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    Navigator.pop(context);
                    await store.resetAllData();
                  }
                },
                icon: const Icon(Icons.delete_forever_rounded),
                label: const Text('Borrar datos y reiniciar app'),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// IMAGEN O ICONO DE OBJETIVO (SOPORTA ARCHIVO LOCAL, URL WEB Y BASE64) + CONFETI
// ============================================================================
class GoalImageBanner extends StatelessWidget {
  final String? imagePath;
  final String? imageUrl;
  final String iconKey;
  final List<Color> gradientColors;

  const GoalImageBanner({
    super.key,
    this.imagePath,
    this.imageUrl,
    required this.iconKey,
    this.gradientColors = const [Color(0xFF0284C7), Color(0xFF1E1B4B)],
  });

  @override
  Widget build(BuildContext context) {
    if (imagePath != null && imagePath!.isNotEmpty && File(imagePath!).existsSync()) {
      return Image.file(File(imagePath!), fit: BoxFit.cover);
    }
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      if (imageUrl!.startsWith('data:image/') && imageUrl!.contains(',')) {
        try {
          final bytes = base64Decode(imageUrl!.split(',').last);
          return Image.memory(bytes, fit: BoxFit.cover);
        } catch (_) {}
      } else if (imageUrl!.startsWith('http')) {
        return Image.network(
          imageUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackGradientIcon(),
        );
      }
    }
    return _fallbackGradientIcon();
  }

  Widget _fallbackGradientIcon() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          AppConstants.resolveIconByKey(iconKey),
          size: 42,
          color: Colors.white.withOpacity(0.92),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      Color(0xFF38BDF8),
      Color(0xFF2563EB),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
      Color(0xFFA855F7),
    ];
    final rng = math.Random(42);
    for (int i = 0; i < 65; i++) {
      final startX = rng.nextDouble() * size.width;
      final drift = (rng.nextDouble() - 0.5) * 160 * progress;
      final speed = 0.7 + rng.nextDouble() * 0.6;
      final y = -20 + (size.height + 60) * ((progress * speed).clamp(0.0, 1.0));
      final paint = Paint()..color = colors[i % colors.length].withOpacity(1.0 - (progress * 0.35));
      canvas.save();
      canvas.translate(startX + drift, y);
      canvas.rotate(progress * 8 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -3, 10, 6), const Radius.circular(2)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}