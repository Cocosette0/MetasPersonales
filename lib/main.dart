Ese error pasa porque al pegar el código nuevo en `lib/main.dart`, quedó **código antiguo debajo** (por eso tiene más de 2.350 líneas y menciona `_StickyDashboardHeaderDelegate` en la línea 352, que ya no existe en la nueva versión).

Además, en el código anterior había un pequeño typo (`===` en lugar de `==` en `reorderGoalByIds`).

Para dejarlo limpio y compilar el APK a la primera, haz lo siguiente:

1. Abre **`lib/main.dart`** en VS Code.
2. Pulsa **`Ctrl + A`** para seleccionar **absolutamente todo** el contenido del archivo y bórralo (`Supr` / `Backspace`) hasta que el archivo quede en **0 líneas**.
3. Pega el código completo corregido que tienes aquí abajo (en total son **1.835 líneas**, asegúrate de que no quede nada debajo de la última llave `}`):

```dart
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

enum CardSizeMode { large, medium, small }

class CurrencyInfo {
  final String code;
  final String symbol;
  final String label;
  final String locale;
  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.label,
    required this.locale,
  });
}

class CategoryConfig {
  final Color color;
  final IconData icon;
  final String iconKey;
  final List<String> subcategories;
  const CategoryConfig({
    required this.color,
    required this.icon,
    required this.iconKey,
    required this.subcategories,
  });
}

class PresetThemeItem {
  final String key;
  final String label;
  final List<Color> colors;
  final IconData emblem;
  const PresetThemeItem({
    required this.key,
    required this.label,
    required this.colors,
    required this.emblem,
  });
}

class AppConstants {
  static const List<CurrencyInfo> currencies = [
    CurrencyInfo(code: 'EUR', symbol: '€', label: 'EUR (€) — Euro', locale: 'es-ES'),
    CurrencyInfo(code: 'USD', symbol: '\$', label: 'USD (\$) — Dólar estadounidense', locale: 'en-US'),
    CurrencyInfo(code: 'MXN', symbol: '\$', label: 'MXN (\$) — Peso mexicano', locale: 'es-MX'),
    CurrencyInfo(code: 'COP', symbol: '\$', label: 'COP (\$) — Peso colombiano', locale: 'es-CO'),
    CurrencyInfo(code: 'ARS', symbol: '\$', label: 'ARS (\$) — Peso argentino', locale: 'es-AR'),
    CurrencyInfo(code: 'CLP', symbol: '\$', label: 'CLP (\$) — Peso chileno', locale: 'es-CL'),
    CurrencyInfo(code: 'PEN', symbol: 'S/', label: 'PEN (S/) — Sol peruano', locale: 'es-PE'),
    CurrencyInfo(code: 'GBP', symbol: '£', label: 'GBP (£) — Libra esterlina', locale: 'en-GB'),
  ];

  static const Map<String, CategoryConfig> categories = {
    'Tecnología': CategoryConfig(
      color: Color(0xFF0284C7),
      icon: Icons.laptop_mac_rounded,
      iconKey: 'tech',
      subcategories: ['Ordenadores y Tablets', 'Móviles y Wearables', 'Audio, Gaming y Setup', 'Otros Dispositivos'],
    ),
    'Viajes': CategoryConfig(
      color: Color(0xFFEC4899),
      icon: Icons.flight_takeoff_rounded,
      iconKey: 'travel',
      subcategories: ['Vacaciones Internacionales', 'Escapadas de Fin de Semana', 'Vuelos y Alojamiento', 'Experiencias'],
    ),
    'Vehículo': CategoryConfig(
      color: Color(0xFFF59E0B),
      icon: Icons.directions_car_rounded,
      iconKey: 'car',
      subcategories: ['Compra de Coche / Moto', 'Mantenimiento y Seguro', 'Accesorios y Mejoras', 'Ahorro Combustible'],
    ),
    'Hogar': CategoryConfig(
      color: Color(0xFF10B981),
      icon: Icons.home_rounded,
      iconKey: 'home',
      subcategories: ['Entrada Vivienda / Alquiler', 'Muebles y Decoración', 'Electrodomésticos', 'Reformas'],
    ),
    'Salud': CategoryConfig(
      color: Color(0xFFEF4444),
      icon: Icons.monitor_heart_rounded,
      iconKey: 'health',
      subcategories: ['Chequeos y Bienestar', 'Deporte y Gimnasio', 'Tratamientos y Dental', 'Salud Preventiva'],
    ),
    'Educación': CategoryConfig(
      color: Color(0xFF8B5CF6),
      icon: Icons.school_rounded,
      iconKey: 'learn',
      subcategories: ['Cursos y Certificaciones', 'Idiomas', 'Libros y Material', 'Formación Superior'],
    ),
    'Inversiones': CategoryConfig(
      color: Color(0xFF22C55E),
      icon: Icons.trending_up_rounded,
      iconKey: 'invest',
      subcategories: ['Inversión a Largo Plazo', 'Acciones y ETFs', 'Ahorro Libre', 'Capital Negocio'],
    ),
    'Ropa': CategoryConfig(
      color: Color(0xFFE11D48),
      icon: Icons.checkroom_rounded,
      iconKey: 'clothes',
      subcategories: ['Ropa Diaria', 'Calzado y Deportivas', 'Accesorios y Relojes', 'Ropa Formal / Eventos'],
    ),
    'Emergencias': CategoryConfig(
      color: Color(0xFFF97316),
      icon: Icons.gpp_maybe_rounded,
      iconKey: 'emergency',
      subcategories: ['Fondo de Emergencia', 'Impuestos y Prevención', 'Salud Imprevista', 'Colchón Seguridad'],
    ),
    'Regalo': CategoryConfig(
      color: Color(0xFFDB2777),
      icon: Icons.card_giftcard_rounded,
      iconKey: 'gift',
      subcategories: ['Cumpleaños y Aniversarios', 'Navidad y Fiestas', 'Detalles Especiales', 'Bodas y Eventos'],
    ),
    'Otro': CategoryConfig(
      color: Color(0xFFA855F7),
      icon: Icons.more_horiz_rounded,
      iconKey: 'other',
      subcategories: ['Caprichos Personales', 'Imprevistos', 'Proyectos Varios', 'General'],
    ),
  };

  static const Map<String, Color> subcategorySecondColors = {
    'Ordenadores y Tablets': Color(0xFF38BDF8),
    'Móviles y Wearables': Color(0xFF6366F1),
    'Audio, Gaming y Setup': Color(0xFF8B5CF6),
    'Otros Dispositivos': Color(0xFF14B8A6),
    'Vacaciones Internacionales': Color(0xFFF43F5E),
    'Escapadas de Fin de Semana': Color(0xFFF97316),
    'Vuelos y Alojamiento': Color(0xFF8B5CF6),
    'Experiencias': Color(0xFF0EA5E9),
    'Compra de Coche / Moto': Color(0xFFEA580C),
    'Mantenimiento y Seguro': Color(0xFF0284C7),
    'Accesorios y Mejoras': Color(0xFF8B5CF6),
    'Ahorro Combustible': Color(0xFF10B981),
    'Entrada Vivienda / Alquiler': Color(0xFF059669),
    'Muebles y Decoración': Color(0xFF14B8A6),
    'Electrodomésticos': Color(0xFF0EA5E9),
    'Reformas': Color(0xFFF59E0B),
    'Chequeos y Bienestar': Color(0xFFF43F5E),
    'Deporte y Gimnasio': Color(0xFF10B981),
    'Tratamientos y Dental': Color(0xFF0EA5E9),
    'Salud Preventiva': Color(0xFFEC4899),
    'Cursos y Certificaciones': Color(0xFF6366F1),
    'Idiomas': Color(0xFF0EA5E9),
    'Libros y Material': Color(0xFF14B8A6),
    'Formación Superior': Color(0xFF4F46E5),
    'Inversión a Largo Plazo': Color(0xFF16A34A),
    'Acciones y ETFs': Color(0xFF10B981),
    'Ahorro Libre': Color(0xFF4ADE80),
    'Capital Negocio': Color(0xFF059669),
    'Ropa Diaria': Color(0xFFF43F5E),
    'Calzado y Deportivas': Color(0xFF8B5CF6),
    'Accesorios y Relojes': Color(0xFFF59E0B),
    'Ropa Formal / Eventos': Color(0xFF6366F1),
    'Fondo de Emergencia': Color(0xFFEA580C),
    'Impuestos y Prevención': Color(0xFFEF4444),
    'Salud Imprevista': Color(0xFFF59E0B),
    'Colchón Seguridad': Color(0xFFD97706),
    'Cumpleaños y Aniversarios': Color(0xFFEC4899),
    'Navidad y Fiestas': Color(0xFFEF4444),
    'Detalles Especiales': Color(0xFFA855F7),
    'Bodas y Eventos': Color(0xFFF59E0B),
    'Caprichos Personales': Color(0xFF6366F1),
    'Imprevistos': Color(0xFFEF4444),
    'Proyectos Varios': Color(0xFF0EA5E9),
    'General': Color(0xFF7E22CE),
  };

  static const List<PresetThemeItem> presetImages = [
    PresetThemeItem(key: 'tech', label: 'Tecnología', colors: [Color(0xFF0284C7), Color(0xFF1E3A8A)], emblem: Icons.laptop_mac_rounded),
    PresetThemeItem(key: 'travel', label: 'Viajes', colors: [Color(0xFFEC4899), Color(0xFF7C3AED)], emblem: Icons.flight_takeoff_rounded),
    PresetThemeItem(key: 'car', label: 'Vehículo', colors: [Color(0xFFF59E0B), Color(0xFFB45309)], emblem: Icons.directions_car_rounded),
    PresetThemeItem(key: 'home', label: 'Hogar', colors: [Color(0xFF10B981), Color(0xFF065F46)], emblem: Icons.home_rounded),
    PresetThemeItem(key: 'health', label: 'Salud', colors: [Color(0xFFEF4444), Color(0xFF991B1B)], emblem: Icons.monitor_heart_rounded),
    PresetThemeItem(key: 'learn', label: 'Educación', colors: [Color(0xFF8B5CF6), Color(0xFF312E81)], emblem: Icons.school_rounded),
    PresetThemeItem(key: 'invest', label: 'Inversiones', colors: [Color(0xFF22C55E), Color(0xFF15803D)], emblem: Icons.trending_up_rounded),
    PresetThemeItem(key: 'clothes', label: 'Ropa', colors: [Color(0xFFE11D48), Color(0xFF881337)], emblem: Icons.checkroom_rounded),
    PresetThemeItem(key: 'emergency', label: 'Emergencias', colors: [Color(0xFFF97316), Color(0xFFC2410C)], emblem: Icons.gpp_maybe_rounded),
    PresetThemeItem(key: 'gift', label: 'Regalo', colors: [Color(0xFFDB2777), Color(0xFF831843)], emblem: Icons.card_giftcard_rounded),
    PresetThemeItem(key: 'other', label: 'Otro', colors: [Color(0xFFA855F7), Color(0xFF581C87)], emblem: Icons.more_horiz_rounded),
    PresetThemeItem(key: 'work', label: 'Carrera', colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)], emblem: Icons.work_rounded),
    PresetThemeItem(key: 'savings', label: 'Ahorro', colors: [Color(0xFF14B8A6), Color(0xFF115E59)], emblem: Icons.savings_rounded),
  ];

  static Color getCategoryColor(String category) {
    return categories[category]?.color ?? const Color(0xFF0284C7);
  }

  static IconData getCategoryIcon(String category) {
    return categories[category]?.icon ?? Icons.grid_view_rounded;
  }

  static String getCategoryIconKey(String category) {
    return categories[category]?.iconKey ?? 'tech';
  }

  static List<Color> getSubcategoryGradient(String category, String subcategory) {
    final primary = getCategoryColor(category);
    final secondary = subcategorySecondColors[subcategory] ?? const Color(0xFF38BDF8);
    return [primary, secondary];
  }

  static PresetThemeItem? findPresetByKey(String key) {
    for (final p in presetImages) {
      if (p.key == key) return p;
    }
    return null;
  }

  static IconData resolveIconByKey(String key) {
    return findPresetByKey(key)?.emblem ?? Icons.track_changes_rounded;
  }
}

class GoalTransaction {
  final String id;
  final String date;
  final double amount;
  final String note;

  GoalTransaction({
    required this.id,
    required this.date,
    required this.amount,
    this.note = '',
  });

  factory GoalTransaction.fromJson(Map<String, dynamic> json) {
    return GoalTransaction(
      id: json['id']?.toString() ?? 'tx-${DateTime.now().microsecondsSinceEpoch}',
      date: json['date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      note: json['note']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'amount': amount,
        'note': note,
      };
}

class GoalModel {
  String id;
  String title;
  String category;
  String subcategory;
  String goalType;
  String unit;
  double price;
  bool pinned;
  bool manuallyCompleted;
  String? imagePath;
  String? imageUrl;
  String iconKey;
  List<GoalTransaction> transactions;

  GoalModel({
    required this.id,
    required this.title,
    required this.category,
    required this.subcategory,
    this.goalType = 'financial',
    this.unit = '',
    required this.price,
    this.pinned = false,
    this.manuallyCompleted = false,
    this.imagePath,
    this.imageUrl,
    this.iconKey = 'tech',
    this.transactions = const [],
  });

  double get savedAmount {
    final sum = transactions.fold<double>(0.0, (acc, tx) => acc + tx.amount);
    return math.max(0.0, sum);
  }

  double get remainingAmount {
    return math.max(0.0, price - savedAmount);
  }

  double get truncatedPercent {
    if (price <= 0) return 0.0;
    final raw = (savedAmount / price * 100.0).clamp(0.0, 100.0);
    return ((raw + 1e-9) * 100.0).floor() / 100.0;
  }

  double get truncatedRemainingPercent {
    final rem = math.max(0.0, 100.0 - truncatedPercent);
    return ((rem + 1e-9) * 100.0).floor() / 100.0;
  }

  bool get isCompleted {
    return manuallyCompleted || (price > 0 && savedAmount >= price);
  }

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    final rawCat = json['category']?.toString() ?? 'Tecnología';
    final rawSub = json['subcategory']?.toString() ?? '';

    String mappedCat = rawCat;
    if (rawCat == 'Moda y Otros') {
      mappedCat = 'Ropa';
    } else if (rawCat == 'Otros') {
      mappedCat = rawSub == 'Regalos y Celebraciones' ? 'Regalo' : 'Otro';
    } else if (rawCat == 'Inversión y Emergencias') {
      mappedCat = (rawSub == 'Fondo de Emergencia' || rawSub == 'Impuestos y Prevención')
          ? 'Emergencias'
          : 'Inversiones';
    }

    final cat = AppConstants.categories.containsKey(mappedCat) ? mappedCat : 'Tecnología';
    final subList = AppConstants.categories[cat]!.subcategories;
    final subcat = subList.contains(rawSub) ? rawSub : subList.first;

    String iconKey = json['iconKey']?.toString() ?? AppConstants.getCategoryIconKey(cat);
    final rawImg = json['image']?.toString();
    if (rawImg != null && rawImg.startsWith('preset:')) {
      iconKey = rawImg.replaceFirst('preset:', '');
    }

    final txRaw = json['transactions'];
    final txs = (txRaw is List)
        ? txRaw.whereType>().map(GoalTransaction.fromJson).toList()
        : <GoalTransaction>[];

    return GoalModel(
      id: json['id']?.toString() ?? 'goal-${DateTime.now().microsecondsSinceEpoch}',
      title: json['title']?.toString() ?? 'Objetivo',
      category: cat,
      subcategory: subcat,
      goalType: json['goalType']?.toString() ?? 'financial',
      unit: json['unit']?.toString() ?? '',
      price: math.max(0.01, (json['price'] as num?)?.toDouble() ?? 100.0),
      pinned: json['pinned'] == true,
      manuallyCompleted: json['manuallyCompleted'] == true,
      imagePath: json['imagePath']?.toString(),
      imageUrl: (rawImg != null && !rawImg.startsWith('preset:')) ? rawImg : json['imageUrl']?.toString(),
      iconKey: iconKey,
      transactions: txs,
    );
  }

  Map<String, dynamic> toJson() {
    final webCompatibleImage = (imageUrl != null && imageUrl!.isNotEmpty)
        ? imageUrl
        : 'preset:$iconKey';
    return {
      'id': id,
      'title': title,
      'category': category,
      'subcategory': subcategory,
      'goalType': goalType,
      'unit': unit,
      'price': price,
      'pinned': pinned,
      'manuallyCompleted': manuallyCompleted,
      'imagePath': imagePath,
      'imageUrl': imageUrl,
      'image': webCompatibleImage,
      'iconKey': iconKey,
      'transactions': transactions.map((t) => t.toJson()).toList(),
    };
  }
}

class GoalsStore extends ChangeNotifier {
  static const _goalsKey = 'aether_financial_goals_v2';
  static const _themeKey = 'aether_theme_v2';
  static const _currencyKey = 'aether_currency_v2';
  static const _onboardedKey = 'aether_finanzas_onboarded';
  static const _cardSizeKey = 'aether_card_size_v1';
  static const _pinKey = 'aether_app_pin_v1';

  late SharedPreferences _prefs;
  List<GoalModel> goals = [];
  bool isDarkMode = true;
  String currencyCode = 'EUR';
  bool hasCompletedOnboarding = false;
  CardSizeMode cardSizeMode = CardSizeMode.large;
  String? appPin;
  bool isLocked = false;

  bool get isLockEnabled => appPin != null && appPin!.length >= 4;
  List<GoalModel> get activeGoals => goals.where((g) => !g.isCompleted).toList();
  List<GoalModel> get completedGoals => goals.where((g) => g.isCompleted).toList();

  CurrencyInfo get currentCurrency => AppConstants.currencies.firstWhere(
        (c) => c.code == currencyCode,
        orElse: () => AppConstants.currencies.first,
      );

  double get totalFinancialSaved => activeGoals
      .where((g) => g.goalType == 'financial')
      .fold<double>(0.0, (sum, g) => sum + g.savedAmount);

  double get totalFinancialTarget => activeGoals
      .where((g) => g.goalType == 'financial')
      .fold<double>(0.0, (sum, g) => sum + g.price);

  double get globalPercent {
    if (totalFinancialTarget <= 0) return 0.0;
    final raw = (totalFinancialSaved / totalFinancialTarget * 100.0).clamp(0.0, 100.0);
    return ((raw + 1e-9) * 100.0).floor() / 100.0;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    isDarkMode = _prefs.getBool(_themeKey) ?? true;
    currencyCode = _prefs.getString(_currencyKey) ?? 'EUR';
    hasCompletedOnboarding = _prefs.getBool(_onboardedKey) ?? false;
    final savedSize = _prefs.getString(_cardSizeKey);
    cardSizeMode = CardSizeMode.values.firstWhere(
      (m) => m.name == savedSize,
      orElse: () => CardSizeMode.large,
    );
    final savedPin = _prefs.getString(_pinKey);
    if (savedPin != null && savedPin.length >= 4) {
      appPin = savedPin;
      isLocked = hasCompletedOnboarding;
    }

    final rawGoals = _prefs.getString(_goalsKey);
    if (rawGoals != null && rawGoals.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawGoals);
        if (decoded is List) {
          goals = decoded.whereType>().map(GoalModel.fromJson).toList();
          _sortPreservingPinned();
        }
      } catch (_) {
        goals = [];
      }
    }
  }

  Future<void> _saveGoals() async {
    await _prefs.setString(_goalsKey, jsonEncode(goals.map((g) => g.toJson()).toList()));
    notifyListeners();
  }

  void _sortPreservingPinned() {
    final pinned = goals.where((g) => g.pinned).toList();
    final unpinned = goals.where((g) => !g.pinned).toList();
    goals = [...pinned, ...unpinned];
  }

  Future<void> completeOnboarding({required String selectedCurrency, required bool withSamples}) async {
    currencyCode = selectedCurrency;
    await _prefs.setString(_currencyKey, currencyCode);
    hasCompletedOnboarding = true;
    await _prefs.setBool(_onboardedKey, true);
    if (withSamples && goals.isEmpty) {
      goals = _buildSampleGoals();
      _sortPreservingPinned();
      await _saveGoals();
    }
    notifyListeners();
  }

  Future<void> reopenOnboarding() async {
    hasCompletedOnboarding = false;
    await _prefs.setBool(_onboardedKey, false);
    notifyListeners();
  }

  Future<void> resetAllData() async {
    goals = [];
    hasCompletedOnboarding = false;
    appPin = null;
    isLocked = false;
    await _prefs.remove(_goalsKey);
    await _prefs.remove(_onboardedKey);
    await _prefs.remove(_pinKey);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    isDarkMode = !isDarkMode;
    await _prefs.setBool(_themeKey, isDarkMode);
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    currencyCode = code;
    await _prefs.setString(_currencyKey, code);
    notifyListeners();
  }

  Future<void> setCardSize(CardSizeMode mode) async {
    cardSizeMode = mode;
    await _prefs.setString(_cardSizeKey, mode.name);
    notifyListeners();
  }

  Future<void> setAppPin(String? pin) async {
    if (pin == null || pin.trim().isEmpty) {
      appPin = null;
      isLocked = false;
      await _prefs.remove(_pinKey);
    } else {
      appPin = pin.trim();
      await _prefs.setString(_pinKey, appPin!);
    }
    notifyListeners();
  }

  void lockApp() {
    if (isLockEnabled) {
      isLocked = true;
      notifyListeners();
    }
  }

  bool unlockWithPin(String candidate) {
    if (appPin != null && candidate.trim() == appPin) {
      isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  String formatCurrency(double value, {String? overrideCode}) {
    final info = AppConstants.currencies.firstWhere(
      (c) => c.code == (overrideCode ?? currencyCode),
      orElse: () => currentCurrency,
    );
    final fmt = NumberFormat.currency(
      locale: info.locale.replaceAll('-', '_'),
      name: info.code,
      symbol: '${info.symbol} ',
      decimalDigits: 2,
    );
    return fmt.format(value).trim();
  }

  String formatGoalValue(double value, GoalModel goal) {
    if (goal.goalType == 'units') {
      final unitStr = goal.unit.trim().isEmpty ? 'unidades' : goal.unit.trim();
      final numStr = value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
      return '$numStr $unitStr';
    }
    return formatCurrency(value);
  }

  String formatPercent(double percent) {
    final truncated = ((math.max(0.0, percent) + 1e-9) * 100.0).floor() / 100.0;
    return '${truncated.toStringAsFixed(2).replaceAll('.', ',')}%';
  }

  Future<void> addGoal(GoalModel goal) async {
    goals.add(goal);
    _sortPreservingPinned();
    await _saveGoals();
  }

  Future<void> updateGoal(GoalModel goal) async {
    final idx = goals.indexWhere((g) => g.id == goal.id);
    if (idx != -1) {
      goals[idx] = goal;
      _sortPreservingPinned();
      await _saveGoals();
    }
  }

  Future<void> deleteGoal(String id) async {
    goals.removeWhere((g) => g.id == id);
    await _saveGoals();
  }

  Future<void> togglePinGoal(String id) async {
    final idx = goals.indexWhere((g) => g.id == id);
    if (idx != -1) {
      goals[idx].pinned = !goals[idx].pinned;
      _sortPreservingPinned();
      await _saveGoals();
    }
  }

  Future<void> setGoalManuallyCompleted(String id, bool completed) async {
    final idx = goals.indexWhere((g) => g.id == id);
    if (idx != -1) {
      goals[idx].manuallyCompleted = completed;
      if (completed) {
        goals[idx].pinned = false;
      }
      _sortPreservingPinned();
      await _saveGoals();
    }
  }

  Future<void> moveGoalPosition(String id, int delta) async {
    final idx = goals.indexWhere((g) => g.id == id);
    if (idx == -1) return;
    final targetIdx = idx + delta;
    if (targetIdx < 0 || targetIdx >= goals.length) return;
    if (goals[idx].pinned != goals[targetIdx].pinned) return;
    final item = goals.removeAt(idx);
    goals.insert(targetIdx, item);
    _sortPreservingPinned();
    await _saveGoals();
  }

  Future<void> reorderGoalByIds(String sourceId, String targetId) async {
    if (sourceId == targetId) return;
    final fromIdx = goals.indexWhere((g) => g.id == sourceId);
    final toIdx = goals.indexWhere((g) => g.id == targetId);
    if (fromIdx == -1 || toIdx == -1) return;
    final item = goals.removeAt(fromIdx);
    item.pinned = goals[math.min(toIdx, goals.length - 1)].pinned;
    goals.insert(toIdx, item);
    _sortPreservingPinned();
    await _saveGoals();
  }

  Future<bool> addTransaction(String goalId, GoalTransaction tx) async {
    final idx = goals.indexWhere((g) => g.id == goalId);
    if (idx == -1) return false;
    final wasCompleted = goals[idx].isCompleted;
    goals[idx].transactions.add(tx);
    final isNowCompleted = goals[idx].isCompleted;
    await _saveGoals();
    return !wasCompleted && isNowCompleted;
  }

  Future<bool> updateTransaction(String goalId, GoalTransaction tx) async {
    final gIdx = goals.indexWhere((g) => g.id == goalId);
    if (gIdx == -1) return false;
    final tIdx = goals[gIdx].transactions.indexWhere((t) => t.id == tx.id);
    if (tIdx == -1) return false;
    final wasCompleted = goals[gIdx].isCompleted;
    goals[gIdx].transactions[tIdx] = tx;
    final isNowCompleted = goals[gIdx].isCompleted;
    await _saveGoals();
    return !wasCompleted && isNowCompleted;
  }

  Future<void> deleteTransaction(String goalId, String txId) async {
    final gIdx = goals.indexWhere((g) => g.id == goalId);
    if (gIdx == -1) return;
    goals[gIdx].transactions.removeWhere((t) => t.id == txId);
    await _saveGoals();
  }

  String buildSyncJsonString() {
    final payload = {
      'app': 'Metas Personales',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'currency': currencyCode,
      'cardSize': cardSizeMode.name,
      'goals': goals.map((g) => g.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> exportAndShareBackupJson() async {
    try {
      final dir = await getTemporaryDirectory();
      final dateStamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final file = File('${dir.path}/metas-personales-respaldo-$dateStamp.json');
      await file.writeAsString(buildSyncJsonString(), flush: true);
      await Share.shareXFiles([XFile(file.path)], text: 'Respaldo Metas Personales (.JSON)');
    } catch (e) {
      debugPrint('Error exportando JSON: $e');
    }
  }

  Future<int> importBackupFromJsonString(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    final List<dynamic> list = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> && decoded['goals'] is List
            ? decoded['goals'] as List<dynamic>
            : []);
    if (list.isEmpty && decoded is! Map) {
      throw const FormatException('Estructura JSON no reconocida');
    }
    goals = list.whereType>().map(GoalModel.fromJson).toList();
    _sortPreservingPinned();
    if (decoded is Map<String, dynamic>) {
      final impCurr = decoded['currency']?.toString();
      if (impCurr != null && AppConstants.currencies.any((c) => c.code == impCurr)) {
        currencyCode = impCurr;
        await _prefs.setString(_currencyKey, currencyCode);
      }
      final impSize = decoded['cardSize']?.toString();
      if (impSize != null) {
        final found = CardSizeMode.values.where((m) => m.name == impSize).toList();
        if (found.isNotEmpty) {
          cardSizeMode = found.first;
          await _prefs.setString(_cardSizeKey, cardSizeMode.name);
        }
      }
    }
    hasCompletedOnboarding = true;
    await _prefs.setBool(_onboardedKey, true);
    await _saveGoals();
    return goals.length;
  }

  Future<void> exportGoalHistoryCsv(GoalModel goal) async {
    try {
      const sep = ';';
      String esc(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';

      final lines = <String>[
        [esc('Meta'), esc(goal.title)].join(sep),
        [esc('Categoría'), esc(goal.category)].join(sep),
        [esc('Subcategoría'), esc(goal.subcategory)].join(sep),
        [esc('Divisa'), esc(currencyCode)].join(sep),
        [esc('Meta Total'), esc(goal.price)].join(sep),
        [esc('Total Avanzado'), esc(goal.savedAmount)].join(sep),
        [esc('Monto Faltante'), esc(goal.remainingAmount)].join(sep),
        [esc('Progreso'), esc(formatPercent(goal.truncatedPercent))].join(sep),
        '',
        [
          esc('Fecha'),
          esc('Tipo'),
          esc('Concepto'),
          esc('Importe'),
          esc('Monto Faltante Acumulado'),
        ].join(sep),
      ];

      final chrono = [...goal.transactions]..sort((a, b) => a.date.compareTo(b.date));
      double running = 0;
      for (final tx in chrono) {
        running += tx.amount;
        final rem = math.max(0.0, goal.price - running);
        lines.add([
          esc(tx.date),
          esc(tx.amount >= 0 ? 'Aumento' : 'Retiro / Ajuste'),
          esc(tx.note.isEmpty ? (tx.amount >= 0 ? 'Avance registrado' : 'Ajuste / retiro') : tx.note),
          esc(tx.amount),
          esc(rem),
        ].join(sep));
      }

      final dir = await getTemporaryDirectory();
      final slug = goal.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      final file = File('${dir.path}/historial-$slug.csv');
      await file.writeAsString('\uFEFF${lines.join('\r\n')}', flush: true);
      await Share.shareXFiles([XFile(file.path)], text: 'Historial ${goal.title} (.CSV)');
    } catch (e) {
      debugPrint('Error exportando CSV: $e');
    }
  }

  List<GoalModel> _buildSampleGoals() {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return [
      GoalModel(
        id: 'goal-1',
        title: 'MacBook Pro 16" M4',
        category: 'Tecnología',
        subcategory: 'Ordenadores y Tablets',
        price: 2600,
        pinned: true,
        iconKey: 'tech',
        transactions: [
          GoalTransaction(id: 'tx-101', date: today, amount: 850, note: 'Ahorro inicial'),
          GoalTransaction(id: 'tx-102', date: today, amount: 450, note: 'Aporte mensual'),
        ],
      ),
      GoalModel(
        id: 'goal-2',
        title: 'Viaje a Kioto y Tokio',
        category: 'Viajes',
        subcategory: 'Vacaciones Internacionales',
        price: 3500,
        iconKey: 'travel',
        transactions: [
          GoalTransaction(id: 'tx-201', date: today, amount: 1000, note: 'Reserva viaje'),
        ],
      ),
      GoalModel(
        id: 'goal-3',
        title: 'Fondo de Seguridad 6 Meses',
        category: 'Emergencias',
        subcategory: 'Fondo de Emergencia',
        price: 6000,
        iconKey: 'emergency',
        transactions: [
          GoalTransaction(id: 'tx-301', date: today, amount: 1800, note: 'Reserva inicial'),
        ],
      ),
    ];
  }
}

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
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF09090B),
            colorSchemeSeed: const Color(0xFF38BDF8),
          ),
          home: !store.hasCompletedOnboarding
              ? OnboardingScreen(store: store)
              : (store.isLockEnabled && store.isLocked
                  ? PinLockScreen(store: store)
                  : DashboardScreen(store: store)),
        );
      },
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  final GoalsStore store;
  const OnboardingScreen({super.key, required this.store});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _selectedCurrency = 'EUR';
  bool _withSamples = true;

  @override
  void initState() {
    super.initState();
    _selectedCurrency = widget.store.currencyCode;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0284C7).withOpacity(0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  child: CustomPaint(size: const Size(56, 56), painter: _TargetBrandIconPainter()),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Tus metas, bajo control',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'Organiza tus objetivos financieros y personales con seguimiento visual y respaldo local.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              value: _selectedCurrency,
              decoration: InputDecoration(
                labelText: '1. Elige tu divisa principal',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
              items: AppConstants.currencies
                  .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedCurrency = v);
              },
            ),
            const SizedBox(height: 18),
            SwitchListTile(
              title: const Text('Incluir 3 metas de ejemplo', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Puedes editarlas o borrarlas en cualquier momento'),
              value: _withSamples,
              onChanged: (v) => setState(() => _withSamples = v),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => widget.store.completeOnboarding(
                selectedCurrency: _selectedCurrency,
                withSamples: _withSamples,
              ),
              child: const Text('Comenzar ahora', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

class PinLockScreen extends StatefulWidget {
  final GoalsStore store;
  const PinLockScreen({super.key, required this.store});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _buffer = '';
  bool _error = false;

  void _pressDigit(String d) {
    final targetLen = widget.store.appPin?.length ?? 4;
    if (_buffer.length >= targetLen) return;
    setState(() {
      _error = false;
      _buffer += d;
    });
    if (_buffer.length == targetLen) {
      final ok = widget.store.unlockWithPin(_buffer);
      if (!ok) {
        setState(() {
          _error = true;
          _buffer = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final len = widget.store.appPin?.length ?? 4;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_rounded, size: 48, color: Color(0xFF0EA5E9)),
              const SizedBox(height: 14),
              const Text('Metas Personales', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                _error ? 'PIN incorrecto, inténtalo de nuevo' : 'Introduce tu PIN de acceso privado',
                style: TextStyle(color: _error ? Colors.redAccent : Colors.grey),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(len, (i) {
                  final filled = i < _buffer.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _error
                          ? Colors.redAccent
                          : (filled ? const Color(0xFF0EA5E9) : Colors.grey.withOpacity(0.35)),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: [
                  for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'])
                    SizedBox(
                      width: 74,
                      height: 62,
                      child: FilledButton.tonal(
                        onPressed: () => _pressDigit(d),
                        child: Text(d, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  SizedBox(
                    width: 74,
                    height: 62,
                    child: IconButton(
                      onPressed: () {
                        if (_buffer.isNotEmpty) {
                          setState(() => _buffer = _buffer.substring(0, _buffer.length - 1));
                        }
                      },
                      icon: const Icon(Icons.backspace_outlined),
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
}

class DashboardScreen extends StatefulWidget {
  final GoalsStore store;
  const DashboardScreen({super.key, required this.store});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  String _selectedCategory = 'Todas';
  bool _isReorderMode = false;
  bool _showConfetti = false;
  late final AnimationController _jiggleCtrl;
  late final AnimationController _confettiCtrl;

  @override
  void initState() {
    super.initState();
    _jiggleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
  }

  @override
  void dispose() {
    _jiggleCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _triggerConfetti() {
    setState(() => _showConfetti = true);
    _confettiCtrl.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  void _toggleReorderMode() {
    setState(() {
      _isReorderMode = !_isReorderMode;
      if (_isReorderMode) {
        HapticFeedback.mediumImpact();
        _jiggleCtrl.repeat(reverse: true);
      } else {
        _jiggleCtrl.stop();
        _jiggleCtrl.reset();
      }
    });
  }

  Widget _buildStaticHeader(BuildContext context, int completedCount) {
    final store = widget.store;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final topInset = MediaQuery.of(context).padding.top;
    final categories = ['Todas', ...AppConstants.categories.keys];

    return Container(
      padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF09090B) : bgColor,
        border: Border(
          bottom: BorderSide(
            color: isDark
                ? Colors.white.withOpacity(0.08)
                : cs.outlineVariant.withOpacity(0.45),
            width: 0.8,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0284C7).withOpacity(0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size(22, 22),
                      painter: _TargetBrandIconPainter(),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Text(
                    'Metas Personales',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.3),
                  ),
                ),
                InkWell(
                  onTap: () => _openCompletedGoalsWindow(context),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 19),
                        if (completedCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '$completedCount',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (store.isLockEnabled) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Bloquear aplicación',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.lock_outline_rounded, size: 20),
                    onPressed: () => store.lockApp(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'TOTAL AHORRADO',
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
          const SizedBox(height: 10),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: (isDark ? const Color(0xFF18181B) : cs.surface).withOpacity(0.75),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? Colors.white.withOpacity(0.1) : cs.outlineVariant.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SizeTogglePill(
                      icon: Icons.crop_landscape_rounded,
                      tooltip: 'Tarjetas grandes',
                      selected: store.cardSizeMode == CardSizeMode.large,
                      onTap: () => store.setCardSize(CardSizeMode.large),
                    ),
                    _SizeTogglePill(
                      icon: Icons.view_agenda_outlined,
                      tooltip: 'Tarjetas medianas',
                      selected: store.cardSizeMode == CardSizeMode.medium,
                      onTap: () => store.setCardSize(CardSizeMode.medium),
                    ),
                    _SizeTogglePill(
                      icon: Icons.grid_view_rounded,
                      tooltip: 'Tarjetas pequeñas (2 columnas)',
                      selected: store.cardSizeMode == CardSizeMode.small,
                      onTap: () => store.setCardSize(CardSizeMode.small),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: _toggleReorderMode,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _isReorderMode
                        ? const Color(0xFF0284C7)
                        : (isDark ? const Color(0xFF18181B) : cs.surface).withOpacity(0.75),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isReorderMode
                          ? const Color(0xFF38BDF8)
                          : (isDark ? Colors.white.withOpacity(0.1) : cs.outlineVariant.withOpacity(0.35)),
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
          const SizedBox(height: 10),

          SizedBox(
            height: 44,
            child: ListView.separated(
              physics: const ClampingScrollPhysics(),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final selected = cat == _selectedCategory;
                final catColor = cat == 'Todas'
                    ? const Color(0xFF2563EB)
                    : AppConstants.getCategoryColor(cat);
                final catIcon = cat == 'Todas'
                    ? Icons.grid_view_rounded
                    : AppConstants.getCategoryIcon(cat);

                return Tooltip(
                  message: cat,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? catColor
                            : (isDark ? const Color(0xFF1E2025) : Colors.white),
                        border: selected
                            ? null
                            : Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.08)
                                    : cs.outlineVariant.withOpacity(0.5),
                                width: 1,
                              ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: catColor.withOpacity(0.45),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Icon(
                          catIcon,
                          size: 20,
                          color: selected
                              ? Colors.white
                              : (isDark ? const Color(0xFFA1A1AA) : const Color(0xFF475569)),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredGoals = _selectedCategory == 'Todas'
        ? store.activeGoals
        : store.activeGoals.where((g) => g.category == _selectedCategory).toList();
    final completedCount = store.completedGoals.length;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Column(
            children: [
              _buildStaticHeader(context, completedCount),
              Expanded(
                child: filteredGoals.isEmpty
                    ? ListView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                        children: [
                          _EmptyGoalsCard(onCreateTap: () => _openGoalForm(context)),
                        ],
                      )
                    : store.cardSizeMode == CardSizeMode.small
                        ? GridView.builder(
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.80,
                            ),
                            itemCount: filteredGoals.length,
                            itemBuilder: (context, index) {
                              final goal = filteredGoals[index];
                              return AnimatedSwitcher(
                                duration: const Duration(milliseconds: 340),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(begin: 0.94, end: 1.0).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: KeyedSubtree(
                                  key: ValueKey('${goal.id}_$index'),
                                  child: _buildDraggableJiggleCard(
                                    goal: goal,
                                    index: index,
                                    filteredGoals: filteredGoals,
                                    sizeMode: CardSizeMode.small,
                                  ),
                                ),
                              );
                            },
                          )
                        : ListView.builder(
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                            itemCount: filteredGoals.length,
                            itemBuilder: (context, index) {
                              final goal = filteredGoals[index];
                              return AnimatedSwitcher(
                                key: ValueKey('slot_${goal.id}_$index'),
                                duration: const Duration(milliseconds: 340),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.06),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Padding(
                                  key: ValueKey('card_${goal.id}_$index'),
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _buildDraggableJiggleCard(
                                    goal: goal,
                                    index: index,
                                    filteredGoals: filteredGoals,
                                    sizeMode: store.cardSizeMode,
                                  ),
                                ),
                              );
                            },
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF18181B).withOpacity(0.76)
                      : Colors.white.withOpacity(0.84),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withOpacity(0.14)
                        : Colors.black.withOpacity(0.08),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.35 : 0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _GlassNavBarItem(
                        icon: Icons.track_changes_rounded,
                        label: 'Objetivos',
                        isActive: true,
                        onTap: () {},
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _openGoalForm(context),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0284C7).withOpacity(0.45),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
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
      ),
    );
  }

  Widget _buildDraggableJiggleCard({
    required GoalModel goal,
    required int index,
    required List<GoalModel> filteredGoals,
    required CardSizeMode sizeMode,
  }) {
    final store = widget.store;
    final cardWidget = _GoalCard(
      goal: goal,
      store: store,
      sizeMode: sizeMode,
      isReorderMode: _isReorderMode,
      canMoveUp: index > 0 && filteredGoals[index - 1].pinned == goal.pinned,
      canMoveDown: index < filteredGoals.length - 1 && filteredGoals[index + 1].pinned == goal.pinned,
      onMoveUp: () => store.moveGoalPosition(goal.id, -1),
      onMoveDown: () => store.moveGoalPosition(goal.id, 1),
      onTogglePin: () => store.togglePinGoal(goal.id),
      onFinishGoal: () => _confirmFinishGoal(context, goal),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => GoalDetailScreen(store: store, goalId: goal.id),
        ),
      ),
      onEdit: () => _openGoalForm(context, existingGoal: goal),
      onDelete: () => _confirmDeleteGoal(context, goal),
    );

    if (!_isReorderMode) return cardWidget;

    final phaseSign = index.isEven ? 1.0 : -1.0;

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != goal.id,
      onAcceptWithDetails: (details) async {
        HapticFeedback.lightImpact();
        await store.reorderGoalByIds(details.data, goal.id);
      },
      builder: (context, candidateData, _) {
        final isHovered = candidateData.isNotEmpty;
        return AnimatedBuilder(
          animation: _jiggleCtrl,
          builder: (context, child) {
            final angle = (_jiggleCtrl.value - 0.5) * 0.026 * phaseSign;
            return AnimatedScale(
              scale: isHovered ? 1.03 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: Transform.rotate(
                angle: angle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(sizeMode == CardSizeMode.small ? 20 : 26),
                    border: isHovered
                        ? Border.all(color: const Color(0xFF38BDF8), width: 2.5)
                        : null,
                  ),
                  child: child,
                ),
              ),
            );
          },
          child: Draggable<String>(
            data: goal.id,
            feedback: Material(
              color: Colors.transparent,
              child: Opacity(
                opacity: 0.9,
                child: SizedBox(
                  width: sizeMode == CardSizeMode.small
                      ? (MediaQuery.of(context).size.width - 42) / 2
                      : MediaQuery.of(context).size.width - 32,
                  child: cardWidget,
                ),
              ),
            ),
            childWhenDragging: Opacity(
              opacity: 0.35,
              child: cardWidget,
            ),
            child: cardWidget,
          ),
        );
      },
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
      builder: (_) => GoalFormSheet(
        store: widget.store,
        existingGoal: existingGoal,
      ),
    );
  }

  Future<void> _confirmDeleteGoal(BuildContext context, GoalModel goal) async {
    final authorized = await verifyPinBeforeDelete(context, widget.store);
    if (!authorized || !context.mounted) return;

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

  Future<void> _confirmFinishGoal(BuildContext context, GoalModel goal) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 36),
        title: const Text('¿Finalizar esta meta?'),
        content: Text(
          'Se marcará "${goal.title}" como cumplida y pasará a la ventana de trofeos en color amarillo dorado.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finalizar meta', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.store.setGoalManuallyCompleted(goal.id, true);
      _triggerConfetti();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Meta finalizada y movida a la copa de cumplidas!')),
        );
      }
    }
  }

  void _openCompletedGoalsWindow(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompletedGoalsScreen(store: widget.store),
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
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _SizeTogglePill({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF0284C7) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 17,
            color: selected ? Colors.white : cs.onSurfaceVariant,
          ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF18181B) : cs.surface).withOpacity(0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.09) : cs.outlineVariant.withOpacity(0.35),
        ),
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
  final VoidCallback onFinishGoal;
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
    required this.onFinishGoal,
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
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: isReorderMode
                          ? [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0284C7).withOpacity(0.92),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: const Icon(Icons.drag_indicator_rounded, size: 15, color: Colors.white),
                              ),
                            ]
                          : [
                              _MiniIconBtn(
                                icon: goal.isCompleted
                                    ? Icons.emoji_events_rounded
                                    : Icons.emoji_events_outlined,
                                bg: goal.isCompleted ? const Color(0xFFF59E0B) : Colors.black54,
                                fg: goal.isCompleted ? Colors.black : Colors.white,
                                onTap: onFinishGoal,
                              ),
                              const SizedBox(width: 5),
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
                            bg: catColor.withOpacity(0.94),
                            fg: Colors.white,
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
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
          shadows: const [Shadow(color: Colors.black38, blurRadius: 2)],
        ),
      ),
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

class _TargetBrandIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final minDim = math.min(size.width, size.height);

    final outerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, minDim * 0.11)
      ..isAntiAlias = true;
    canvas.drawCircle(center, minDim * 0.42, outerPaint);

    final innerPaint = Paint()
      ..color = Colors.white.withOpacity(0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, minDim * 0.095)
      ..isAntiAlias = true;
    canvas.drawCircle(center, minDim * 0.24, innerPaint);

    final dotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(center, math.max(2.5, minDim * 0.10), dotPaint);
  }

  @override
  bool shouldRepaint(covariant _TargetBrandIconPainter oldDelegate) => false;
}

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
            titleSpacing: 0,
            title: Text(
              goal.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: goal.title.length > 26 ? 15 : 17.5,
                height: 1.15,
              ),
            ),
            actions: [
              IconButton(
                tooltip: goal.isCompleted ? 'Reactivar meta' : 'Finalizar meta',
                icon: Icon(
                  goal.isCompleted ? Icons.restart_alt_rounded : Icons.emoji_events_rounded,
                  color: const Color(0xFFF59E0B),
                ),
                onPressed: () async {
                  if (goal.isCompleted) {
                    await widget.store.setGoalManuallyCompleted(goal.id, false);
                  } else {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        icon: const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 36),
                        title: const Text('¿Finalizar esta meta?'),
                        content: Text(
                          'Se marcará "${goal.title}" como cumplida y pasará a la ventana de trofeos en color amarillo dorado.',
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.black,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Finalizar meta', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await widget.store.setGoalManuallyCompleted(goal.id, true);
                      _triggerConfetti();
                    }
                  }
                },
              ),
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
                  final authorized = await verifyPinBeforeDelete(context, widget.store);
                  if (!authorized || !context.mounted) return;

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
                physics: const ClampingScrollPhysics(),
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
                                        fg: Colors.white,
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
  final _priceCtrl = TextEditingController();
  final _initialCtrl = TextEditingController();

  String _category = 'Tecnología';
  String _subcategory = 'Ordenadores y Tablets';
  String? _imagePath;
  String? _imageUrl;
  String _iconKey = 'tech';

  @override
  void initState() {
    super.initState();
    final g = widget.existingGoal;
    if (g != null) {
      _titleCtrl.text = g.title;
      _category = AppConstants.categories.containsKey(g.category) ? g.category : 'Tecnología';
      final subs = AppConstants.categories[_category]!.subcategories;
      if (subs.contains(g.subcategory)) {
        _subcategory = g.subcategory;
      } else {
        _subcategory = 'Otra...';
        _customSubcatCtrl.text = g.subcategory;
      }
      _priceCtrl.text = g.price.toString();
      _imagePath = g.imagePath;
      _imageUrl = g.imageUrl;
      _iconKey = g.iconKey;
    } else {
      _imageUrl = null;
      _iconKey = 'tech';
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
        physics: const ClampingScrollPhysics(),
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
                          child: const Text('Quitar foto personalizada', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'O elige una portada temática:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 54,
              child: ListView.separated(
                physics: const ClampingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.presetImages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final preset = AppConstants.presetImages[i];
                  final selected = _imagePath == null && _iconKey == preset.key;
                  return Tooltip(
                    message: preset.label,
                    child: InkWell(
                      onTap: () => setState(() {
                        _imagePath = null;
                        _imageUrl = null;
                        _iconKey = preset.key;
                      }),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 54,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: preset.colors,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? Colors.white : Colors.transparent,
                            width: 2.5,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: preset.colors.first.withOpacity(0.5),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Icon(preset.emblem, color: Colors.white, size: 25),
                        ),
                      ),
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
                  if (_imagePath == null && _imageUrl == null) {
                    _iconKey = cfg.iconKey;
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
            TextField(
              controller: _priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Precio / Meta (${widget.store.currentCurrency.symbol}) *',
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
                    ..goalType = 'financial'
                    ..unit = ''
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
                    goalType: 'financial',
                    unit: '',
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

  Future<void> _showConfigurePinDialog(BuildContext context) async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(store.isLockEnabled ? 'Cambiar PIN de acceso' : 'Activar PIN de privacidad'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Elige un PIN numérico de 4 a 6 dígitos que se pedirá cada vez que abras la app.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'Nuevo PIN (4-6 dígitos)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirmCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'Confirmar PIN',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (errorMsg != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(errorMsg!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                final p1 = pinCtrl.text.trim();
                final p2 = confirmCtrl.text.trim();
                if (p1.length < 4 || int.tryParse(p1) == null) {
                  setDialogState(() => errorMsg = 'Introduce entre 4 y 6 números.');
                  return;
                }
                if (p1 != p2) {
                  setDialogState(() => errorMsg = 'Los PIN no coinciden.');
                  return;
                }
                await store.setAppPin(p1);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PIN de seguridad activado correctamente.')),
                  );
                }
              },
              child: const Text('Guardar PIN'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Configuración y Seguridad', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: store.isLockEnabled
                        ? const Color(0xFF10B981).withOpacity(0.45)
                        : Theme.of(context).colorScheme.outlineVariant.withOpacity(0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          store.isLockEnabled ? Icons.lock_rounded : Icons.lock_open_rounded,
                          color: store.isLockEnabled ? const Color(0xFF10B981) : const Color(0xFF0EA5E9),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Bloqueo privado al abrir la app',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      store.isLockEnabled
                          ? 'Protección activa: se pedirá tu PIN numérico cada vez que abras o vuelvas a la app.'
                          : 'Activa un PIN privado para que nadie más pueda ver tus metas al abrir la aplicación.',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => _showConfigurePinDialog(context),
                            icon: const Icon(Icons.password_rounded, size: 17),
                            label: Text(
                              store.isLockEnabled ? 'Cambiar PIN' : 'Configurar PIN',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        if (store.isLockEnabled) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              side: BorderSide(color: Colors.redAccent.withOpacity(0.4)),
                            ),
                            onPressed: () async {
                              await store.setAppPin(null);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Bloqueo por PIN desactivado.')),
                                );
                              }
                            },
                            child: const Text('Quitar PIN', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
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
    final preset = AppConstants.findPresetByKey(iconKey);
    final colors = preset?.colors ?? gradientColors;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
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

Future<bool> verifyPinBeforeDelete(BuildContext context, GoalsStore store) async {
  if (!store.isLockEnabled) return true;

  final pinCtrl = TextEditingController();
  String? errorText;

  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        icon: const Icon(Icons.lock_rounded, color: Color(0xFF0EA5E9), size: 32),
        title: const Text('PIN requerido para eliminar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Introduce tu PIN de seguridad para confirmar que deseas borrar esta meta.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'PIN de seguridad',
                errorText: errorText,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onSubmitted: (_) {
                if (pinCtrl.text.trim() == store.appPin) {
                  Navigator.pop(ctx, true);
                } else {
                  setDialogState(() => errorText = 'PIN incorrecto');
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (pinCtrl.text.trim() == store.appPin) {
                Navigator.pop(ctx, true);
              } else {
                setDialogState(() => errorText = 'PIN incorrecto');
              }
            },
            child: const Text('Verificar'),
          ),
        ],
      ),
    ),
  );

  return result == true;
}

class CompletedGoalsScreen extends StatelessWidget {
  final GoalsStore store;
  const CompletedGoalsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final completed = store.completedGoals;
        final cs = Theme.of(context).colorScheme;
        const goldPrimary = Color(0xFFF59E0B);
        const goldBright = Color(0xFFFACC15);
        const goldDeep = Color(0xFFB45309);

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.emoji_events_rounded, color: goldPrimary, size: 24),
                SizedBox(width: 8),
                Text('Metas Cumplidas', style: TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          body: completed.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: goldPrimary.withOpacity(0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.emoji_events_outlined, color: goldPrimary, size: 38),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Aún no hay metas cumplidas',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Cuando completes el 100 % de una meta o pulses su icono de trofeo para finalizarla, aparecerá aquí en amarillo dorado.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  itemCount: completed.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final goal = completed[index];
                    final pct = goal.truncatedPercent;

                    return InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GoalDetailScreen(store: store, goalId: goal.id),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              goldBright.withOpacity(0.22),
                              goldPrimary.withOpacity(0.12),
                              goldDeep.withOpacity(0.16),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: goldPrimary.withOpacity(0.85), width: 1.6),
                          boxShadow: [
                            BoxShadow(
                              color: goldPrimary.withOpacity(0.18),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 120,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GoalImageBanner(
                                    imagePath: goal.imagePath,
                                    imageUrl: goal.imageUrl,
                                    iconKey: goal.iconKey,
                                    gradientColors: const [goldBright, goldDeep],
                                  ),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.75),
                                          goldDeep.withOpacity(0.22),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    left: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(colors: [goldBright, goldPrimary]),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.emoji_events_rounded, size: 13, color: Colors.black),
                                          SizedBox(width: 4),
                                          Text(
                                            'FINALIZADA',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _MiniIconBtn(
                                          icon: Icons.restart_alt_rounded,
                                          bg: goldPrimary,
                                          fg: Colors.black,
                                          onTap: () => store.setGoalManuallyCompleted(goal.id, false),
                                        ),
                                        const SizedBox(width: 6),
                                        _MiniIconBtn(
                                          icon: Icons.delete_outline_rounded,
                                          onTap: () async {
                                            final authorized = await verifyPinBeforeDelete(context, store);
                                            if (!authorized || !context.mounted) return;
                                            final ok = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: const Text('¿Eliminar meta cumplida?'),
                                                content: Text('Se borrará "${goal.title}" y todo su historial.'),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(ctx, false),
                                                    child: const Text('Cancelar'),
                                                  ),
                                                  FilledButton(
                                                    style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                                                    onPressed: () => Navigator.pop(ctx, true),
                                                    child: const Text('Eliminar'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (ok == true) {
                                              await store.deleteGoal(goal.id);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    left: 10,
                                    right: 10,
                                    bottom: 8,
                                    child: Row(
                                      children: [
                                        _TagPill(
                                          text: goal.category,
                                          bg: goldPrimary,
                                          fg: Colors.black,
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: goldBright,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            store.formatPercent(pct),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.black,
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
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          goal.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: goldPrimary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${goal.transactions.length} mov.',
                                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: (pct / 100.0).clamp(0.0, 1.0),
                                      minHeight: 7,
                                      backgroundColor: goldPrimary.withOpacity(0.22),
                                      color: goldPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Logrado: ${store.formatGoalValue(goal.savedAmount, goal)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: goldPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Meta: ${store.formatGoalValue(goal.price, goal)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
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
                  },
                ),
        );
      },
    );
  }
}
