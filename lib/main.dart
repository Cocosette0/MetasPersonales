import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MetasPersonalesApp());
}

// ============================================================================
// CONSTANTES DE ALMACENAMIENTO Y CATÁLOGO DE MONEDAS MUNDIALES
// ============================================================================
const String kStorageKey = 'aether_financial_goals_v2';
const String kThemeKey = 'aether_theme_v2';
const String kCurrencyKey = 'aether_currency_v2';
const String kOnboardedKey = 'aether_finanzas_onboarded';
const String kCardSizeKey = 'aether_card_size_v1';
const String kAppPinKey = 'aether_app_pin_v1';
const String kBiometricEnabledKey = 'aether_biometric_v1';
const String kAutoLockSecondsKey = 'aether_auto_lock_seconds_v1';
const String kAutoCloudProviderKey = 'aether_auto_cloud_provider_v1';
const String kCloudPrivacyAcceptedKey = 'aether_cloud_privacy_ok_v1';
const String kLastCloudSyncKey = 'aether_last_cloud_sync_v1';
const String kCachedRatesKey = 'aether_cached_fx_rates_v1';
const String kCachedRatesDateKey = 'aether_cached_fx_rates_date_v1';

class CurrencyOption {
  final String code;
  final String symbol;
  final String label;
  final String locale;
  final double rateToEur;
  final int decimals;

  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.label,
    required this.locale,
    required this.rateToEur,
    this.decimals = 2,
  });
}

const List<CurrencyOption> kCurrencies = [
  CurrencyOption(code: 'EUR', symbol: '€', label: 'EUR (€) — Euro', locale: 'es_ES', rateToEur: 1.0),
  CurrencyOption(code: 'USD', symbol: '\$', label: 'USD (\$) — Dólar estadounidense', locale: 'en_US', rateToEur: 1.08),
  CurrencyOption(code: 'PLN', symbol: 'zł', label: 'PLN (zł) — Złoty polaco', locale: 'pl_PL', rateToEur: 4.30),
  CurrencyOption(code: 'CZK', symbol: 'Kč', label: 'CZK (Kč) — Corona checa', locale: 'cs_CZ', rateToEur: 25.20),
  CurrencyOption(code: 'JPY', symbol: '¥', label: 'JPY (¥) — Yen japonés', locale: 'ja_JP', rateToEur: 163.0, decimals: 0),
  CurrencyOption(code: 'GBP', symbol: '£', label: 'GBP (£) — Libra esterlina', locale: 'en_GB', rateToEur: 0.84),
  CurrencyOption(code: 'CHF', symbol: 'CHF', label: 'CHF — Franco suizo', locale: 'de_CH', rateToEur: 0.94),
  CurrencyOption(code: 'CAD', symbol: 'C\$', label: 'CAD (C\$) — Dólar canadiense', locale: 'en_CA', rateToEur: 1.48),
  CurrencyOption(code: 'AUD', symbol: 'A\$', label: 'AUD (A\$) — Dólar australiano', locale: 'en_AU', rateToEur: 1.65),
  CurrencyOption(code: 'MXN', symbol: '\$', label: 'MXN (\$) — Peso mexicano', locale: 'es_MX', rateToEur: 21.50),
  CurrencyOption(code: 'COP', symbol: '\$', label: 'COP (\$) — Peso colombiano', locale: 'es_CO', rateToEur: 4650.0, decimals: 0),
  CurrencyOption(code: 'ARS', symbol: '\$', label: 'ARS (\$) — Peso argentino', locale: 'es_AR', rateToEur: 1080.0),
  CurrencyOption(code: 'CLP', symbol: '\$', label: 'CLP (\$) — Peso chileno', locale: 'es_CL', rateToEur: 1030.0, decimals: 0),
  CurrencyOption(code: 'PEN', symbol: 'S/', label: 'PEN (S/) — Sol peruano', locale: 'es_PE', rateToEur: 4.05),
  CurrencyOption(code: 'BRL', symbol: 'R\$', label: 'BRL (R\$) — Real brasileño', locale: 'pt_BR', rateToEur: 6.15),
  CurrencyOption(code: 'CNY', symbol: '¥', label: 'CNY (¥) — Yuan chino', locale: 'zh_CN', rateToEur: 7.80),
  CurrencyOption(code: 'KRW', symbol: '₩', label: 'KRW (₩) — Won surcoreano', locale: 'ko_KR', rateToEur: 1490.0, decimals: 0),
  CurrencyOption(code: 'INR', symbol: '₹', label: 'INR (₹) — Rupia india', locale: 'en_IN', rateToEur: 91.0),
  CurrencyOption(code: 'SEK', symbol: 'kr', label: 'SEK (kr) — Corona sueca', locale: 'sv_SE', rateToEur: 11.50),
  CurrencyOption(code: 'NOK', symbol: 'kr', label: 'NOK (kr) — Corona noruega', locale: 'nb_NO', rateToEur: 11.80),
];

/// Mapa dinámico de tasas respecto a 1 EUR (actualizado online para las 20 divisas y guardado en caché)
final Map<String, double> gLiveRatesToEur = {
  for (final c in kCurrencies) c.code: c.rateToEur,
};

CurrencyOption getCurrencyOption(String code) {
  return kCurrencies.firstWhere(
    (c) => c.code == code,
    orElse: () => kCurrencies.first,
  );
}

String formatMoney(double amount, String currencyCode) {
  final curr = getCurrencyOption(currencyCode);
  try {
    return NumberFormat.currency(
      locale: curr.locale,
      symbol: curr.symbol,
      decimalDigits: curr.decimals,
    ).format(amount);
  } catch (_) {
    return '${amount.toStringAsFixed(curr.decimals)} ${curr.symbol}';
  }
}

double convertCurrency(double amount, String fromCode, String toCode) {
  if (fromCode == toCode) return amount;
  final fromRate = gLiveRatesToEur[fromCode] ?? getCurrencyOption(fromCode).rateToEur;
  final toRate = gLiveRatesToEur[toCode] ?? getCurrencyOption(toCode).rateToEur;
  final inEur = amount / fromRate;
  return inEur * toRate;
}

class CurrencyRatesService {
  static Future<void> loadCachedRates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(kCachedRatesKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((key, value) {
            if (value is num && value > 0) {
              gLiveRatesToEur[key.toString()] = value.toDouble();
            }
          });
        }
      }
    } catch (_) {}
  }

  static Future<String?> fetchOnlineRates() async {
    try {
      final response = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/EUR'))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['result'] == 'success' && data['rates'] is Map) {
          final rates = data['rates'] as Map;
          gLiveRatesToEur['EUR'] = 1.0;
          for (final curr in kCurrencies) {
            final val = rates[curr.code];
            if (val is num && val > 0) {
              gLiveRatesToEur[curr.code] = val.toDouble();
            }
          }
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(kCachedRatesKey, jsonEncode(gLiveRatesToEur));
          final stamp = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
          await prefs.setString(kCachedRatesDateKey, stamp);
          return stamp;
        }
      }
    } catch (_) {}
    return null;
  }
}

class CategoryConfig {
  final Color color;
  final Color secondaryColor;
  final String iconKey;
  final IconData icon;
  final List<String> subcategories;

  const CategoryConfig({
    required this.color,
    required this.secondaryColor,
    required this.iconKey,
    required this.icon,
    required this.subcategories,
  });
}

const Map<String, CategoryConfig> kCategories = {
  'Tecnología': CategoryConfig(
    color: Color(0xFF0284C7),
    secondaryColor: Color(0xFF1E3A8A),
    iconKey: 'tech',
    icon: Icons.laptop_mac_rounded,
    subcategories: ['Ordenadores y Tablets', 'Móviles y Wearables', 'Audio, Gaming y Setup', 'Otros Dispositivos'],
  ),
  'Viajes': CategoryConfig(
    color: Color(0xFFEC4899),
    secondaryColor: Color(0xFF831843),
    iconKey: 'travel',
    icon: Icons.flight_takeoff_rounded,
    subcategories: ['Vacaciones Internacionales', 'Escapadas de Fin de Semana', 'Vuelos y Alojamiento', 'Experiencias'],
  ),
  'Vehículo': CategoryConfig(
    color: Color(0xFFF59E0B),
    secondaryColor: Color(0xFFB45309),
    iconKey: 'car',
    icon: Icons.directions_car_filled_rounded,
    subcategories: ['Compra de Coche / Moto', 'Mantenimiento y Seguro', 'Accesorios y Mejoras', 'Ahorro Combustible'],
  ),
  'Hogar': CategoryConfig(
    color: Color(0xFF10B981),
    secondaryColor: Color(0xFF065F46),
    iconKey: 'home',
    icon: Icons.home_rounded,
    subcategories: ['Entrada Vivienda / Alquiler', 'Muebles y Decoración', 'Electrodomésticos', 'Reformas'],
  ),
  'Salud': CategoryConfig(
    color: Color(0xFFEF4444),
    secondaryColor: Color(0xFF991B1B),
    iconKey: 'health',
    icon: Icons.favorite_rounded,
    subcategories: ['Bienestar y Deporte', 'Consultas y Tratamientos', 'Nutrición y Suplementos', 'Chequeos Médicos'],
  ),
  'Educación': CategoryConfig(
    color: Color(0xFF8B5CF6),
    secondaryColor: Color(0xFF312E81),
    iconKey: 'learn',
    icon: Icons.school_rounded,
    subcategories: ['Máster y Postgrado', 'Cursos y Certificaciones', 'Idiomas', 'Libros y Material'],
  ),
  'Inversiones': CategoryConfig(
    color: Color(0xFF22C55E),
    secondaryColor: Color(0xFF15803D),
    iconKey: 'investments',
    icon: Icons.trending_up_rounded,
    subcategories: ['Inversión a Largo Plazo', 'Bolsa y Fondos Indexados', 'Ahorro Libre', 'Cripto y Activos'],
  ),
  'Ropa': CategoryConfig(
    color: Color(0xFFE11D48),
    secondaryColor: Color(0xFF881337),
    iconKey: 'clothes',
    icon: Icons.checkroom_rounded,
    subcategories: ['Ropa Diaria', 'Calzado y Deportivas', 'Accesorios y Relojes', 'Ropa Formal / Eventos'],
  ),
  'Emergencias': CategoryConfig(
    color: Color(0xFFF97316),
    secondaryColor: Color(0xFFC2410C),
    iconKey: 'emergencies',
    icon: Icons.shield_rounded,
    subcategories: ['Fondo de Emergencia', 'Impuestos y Prevención', 'Reparaciones Urgentes', 'Colchón Familiar'],
  ),
  'Regalo': CategoryConfig(
    color: Color(0xFFDB2777),
    secondaryColor: Color(0xFF831843),
    iconKey: 'gift',
    icon: Icons.card_giftcard_rounded,
    subcategories: ['Cumpleaños y Aniversarios', 'Navidad y Reyes', 'Bodas y Eventos', 'Detalle Especial'],
  ),
  'Otro': CategoryConfig(
    color: Color(0xFFA855F7),
    secondaryColor: Color(0xFF581C87),
    iconKey: 'other',
    icon: Icons.more_horiz_rounded,
    subcategories: ['General', 'Caprichos Personales', 'Proyectos Varios', 'Sin Categoría'],
  ),
};

const Map<String, Color> kSubcategoryColors = {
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
  'Bienestar y Deporte': Color(0xFFF43F5E),
  'Consultas y Tratamientos': Color(0xFFEC4899),
  'Nutrición y Suplementos': Color(0xFF10B981),
  'Chequeos Médicos': Color(0xFF0EA5E9),
  'Máster y Postgrado': Color(0xFF6366F1),
  'Cursos y Certificaciones': Color(0xFF0284C7),
  'Idiomas': Color(0xFFEC4899),
  'Libros y Material': Color(0xFFF59E0B),
  'Inversión a Largo Plazo': Color(0xFF16A34A),
  'Bolsa y Fondos Indexados': Color(0xFF10B981),
  'Ahorro Libre': Color(0xFF4ADE80),
  'Cripto y Activos': Color(0xFF84CC16),
  'Ropa Diaria': Color(0xFFF43F5E),
  'Calzado y Deportivas': Color(0xFF8B5CF6),
  'Accesorios y Relojes': Color(0xFFF59E0B),
  'Ropa Formal / Eventos': Color(0xFF6366F1),
  'Fondo de Emergencia': Color(0xFFEA580C),
  'Impuestos y Prevención': Color(0xFFDC2626),
  'Reparaciones Urgentes': Color(0xFFF59E0B),
  'Colchón Familiar': Color(0xFFFB923C),
  'Cumpleaños y Aniversarios': Color(0xFFF43F5E),
  'Navidad y Reyes': Color(0xFF10B981),
  'Bodas y Eventos': Color(0xFF8B5CF6),
  'Detalle Especial': Color(0xFFF59E0B),
  'General': Color(0xFF7E22CE),
  'Caprichos Personales': Color(0xFF6366F1),
  'Proyectos Varios': Color(0xFF0EA5E9),
  'Sin Categoría': Color(0xFF94A3B8),
};

// ============================================================================
// SERVICIO DE COPIAS AUTOMÁTICAS EN NUBE PRIVADA (GOOGLE DRIVE MULTIPLATAFORMA)
// ============================================================================
class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}

class PrivateCloudBackupService {
  static const String backupFileName = 'metas_personales_backup.json';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveAppdataScope],
  );

  static Future<bool> connectGoogleDrive() async {
    try {
      final account = await _googleSignIn.signIn();
      return account != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> disconnectGoogleDrive() async {
    try {
      await _googleSignIn.disconnect();
    } catch (_) {}
  }

  static Future<bool> uploadBackup({
    required String provider,
    required String jsonPayload,
  }) async {
    if (provider != 'gdrive') return false;
    try {
      var account = _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
      account ??= await _googleSignIn.signIn();
      if (account == null) return false;

      final headers = await account.authHeaders;
      final client = _GoogleAuthClient(headers);
      final driveApi = drive.DriveApi(client);

      final existing = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$backupFileName' and trashed = false",
        $fields: 'files(id, name)',
      );

      final bytes = utf8.encode(jsonPayload);
      final media = drive.Media(Stream.value(bytes), bytes.length);

      if (existing.files != null && existing.files!.isNotEmpty) {
        final fileId = existing.files!.first.id!;
        await driveApi.files.update(
          drive.File()..name = backupFileName,
          fileId,
          uploadMedia: media,
        );
      } else {
        final fileMeta = drive.File()
          ..name = backupFileName
          ..parents = ['appDataFolder'];
        await driveApi.files.create(fileMeta, uploadMedia: media);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> downloadBackup({required String provider}) async {
    if (provider != 'gdrive') return null;
    try {
      var account = _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
      account ??= await _googleSignIn.signIn();
      if (account == null) return null;

      final headers = await account.authHeaders;
      final client = _GoogleAuthClient(headers);
      final driveApi = drive.DriveApi(client);

      final existing = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$backupFileName' and trashed = false",
        $fields: 'files(id, name)',
      );
      if (existing.files == null || existing.files!.isEmpty) return null;

      final fileId = existing.files!.first.id!;
      final media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final chunks = <int>[];
      await for (final chunk in media.stream) {
        chunks.addAll(chunk);
      }
      return utf8.decode(chunks);
    } catch (_) {
      return null;
    }
  }
}

// ============================================================================
// MODELOS DE DATOS
// ============================================================================
class GoalTransaction {
  final String id;
  final String date;
  final double amount;
  final String note;

  GoalTransaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.note,
  });

  factory GoalTransaction.fromJson(Map<String, dynamic> json) {
    return GoalTransaction(
      id: json['id']?.toString() ?? 'tx-${DateTime.now().millisecondsSinceEpoch}',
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

class GoalItem {
  String id;
  String title;
  String category;
  String subcategory;
  String currencyCode;
  double price;
  bool pinned;
  bool manuallyCompleted;
  String iconKey;
  String image;
  List<GoalTransaction> transactions;

  GoalItem({
    required this.id,
    required this.title,
    required this.category,
    required this.subcategory,
    required this.currencyCode,
    required this.price,
    this.pinned = false,
    this.manuallyCompleted = false,
    this.iconKey = 'tech',
    this.image = 'preset:tech',
    List<GoalTransaction>? transactions,
  }) : transactions = transactions ?? [];

  double get savedAmount {
    final sum = transactions.fold<double>(0.0, (acc, tx) => acc + tx.amount);
    return math.max(0.0, sum);
  }

  double get safePrice => math.max(0.01, price);
  double get remainingAmount => math.max(0.0, safePrice - savedAmount);

  double get progressPercent {
    final raw = (savedAmount / safePrice) * 100.0;
    final clamped = raw.clamp(0.0, 100.0);
    return ((clamped + 1e-9) * 100).floorToDouble() / 100.0;
  }

  double get remainingPercent {
    final rem = math.max(0.0, 100.0 - progressPercent);
    return ((rem + 1e-9) * 100).floorToDouble() / 100.0;
  }

  bool get isCompleted => manuallyCompleted || (savedAmount >= safePrice && safePrice > 0);

  factory GoalItem.fromJson(Map<String, dynamic> json, {String fallbackCurrency = 'EUR'}) {
    String rawCat = json['category']?.toString() ?? 'Tecnología';
    final rawSub = json['subcategory']?.toString().trim() ?? '';

    if (rawCat == 'Moda y Otros') rawCat = 'Ropa';
    if (rawCat == 'Otros') {
      rawCat = rawSub == 'Regalos y Celebraciones' ? 'Regalo' : 'Otro';
    }
    if (rawCat == 'Inversión y Emergencias') {
      rawCat = (rawSub == 'Inversión a Largo Plazo' || rawSub == 'Ahorro Libre')
          ? 'Inversiones'
          : 'Emergencias';
    }

    final cat = kCategories.containsKey(rawCat)
        ? rawCat
        : (kCategories.containsKey(rawSub) ? rawSub : 'Tecnología');

    final cfg = kCategories[cat]!;
    final subcat = rawSub.isNotEmpty ? rawSub : cfg.subcategories.first;

    String iconKey = json['iconKey']?.toString() ?? cfg.iconKey;
    if (iconKey == 'savings' || iconKey == 'invest') iconKey = 'investments';
    if (iconKey == 'emergency') iconKey = 'emergencies';
    if (iconKey == 'work') iconKey = 'other';

    String img = json['image']?.toString() ?? 'preset:$iconKey';
    if (img.startsWith('preset:')) {
      var k = img.replaceFirst('preset:', '');
      if (k == 'savings' || k == 'invest') k = 'investments';
      if (k == 'emergency') k = 'emergencies';
      if (k == 'work') k = 'other';
      iconKey = k;
      img = 'preset:$k';
    }

    final rawCurr = json['currency']?.toString() ?? json['currencyCode']?.toString() ?? fallbackCurrency;
    final validCurr = kCurrencies.any((c) => c.code == rawCurr) ? rawCurr : fallbackCurrency;

    final rawTxs = json['transactions'];
    final List<GoalTransaction> txs = rawTxs is List
        ? rawTxs.map((e) => GoalTransaction.fromJson(Map<String, dynamic>.from(e))).toList()
        : [];

    return GoalItem(
      id: json['id']?.toString() ?? 'goal-${DateTime.now().millisecondsSinceEpoch}',
      title: json['title']?.toString() ?? 'Sin título',
      category: cat,
      subcategory: subcat,
      currencyCode: validCurr,
      price: (json['price'] as num?)?.toDouble() ?? 100.0,
      pinned: json['pinned'] == true,
      manuallyCompleted: json['manuallyCompleted'] == true,
      iconKey: iconKey,
      image: img,
      transactions: txs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'subcategory': subcategory,
        'currencyCode': currencyCode,
        'goalType': 'financial',
        'unit': '',
        'price': price,
        'pinned': pinned,
        'manuallyCompleted': manuallyCompleted,
        'iconKey': iconKey,
        'image': image,
        'transactions': transactions.map((t) => t.toJson()).toList(),
      };
}

enum CardSizeMode { large, medium, small }

// ============================================================================
// APP PRINCIPAL
// ============================================================================
class MetasPersonalesApp extends StatefulWidget {
  const MetasPersonalesApp({super.key});

  @override
  State<MetasPersonalesApp> createState() => _MetasPersonalesAppState();
}

class _MetasPersonalesAppState extends State<MetasPersonalesApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(kThemeKey);
    if (mounted) {
      setState(() {
        _themeMode = saved == 'light' ? ThemeMode.light : ThemeMode.dark;
      });
    }
  }

  Future<void> _toggleTheme() async {
    final next = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _themeMode = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kThemeKey, next == ThemeMode.dark ? 'dark' : 'light');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Metas Personales',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0284C7),
          brightness: Brightness.light,
        ),
        cardColor: Colors.white,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF09090B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0284C7),
          brightness: Brightness.dark,
        ),
        cardColor: const Color(0xFF18181B),
      ),
      home: HomeControllerScreen(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

// ============================================================================
// CONTROLADOR PRINCIPAL Y PANTALLA DE INICIO
// ============================================================================
class HomeControllerScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const HomeControllerScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeControllerScreen> createState() => _HomeControllerScreenState();
}

class _HomeControllerScreenState extends State<HomeControllerScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  List<GoalItem> _goals = [];
  String _currencyCode = 'EUR';
  CardSizeMode _cardSize = CardSizeMode.large;
  String _activeCategoryFilter = 'Todas';
  bool _isReorderMode = false;
  bool _isLoading = true;
  bool _showOnboarding = false;
  String? _appPin;
  bool _biometricEnabled = true;
  bool _isLocked = false;
  String _autoCloudProvider = 'none';
  String? _lastCloudSyncText;

  // Bloqueo automático configurable: 0 = Inmediato, -1 = Nunca, >0 = Segundos
  int _autoLockSeconds = 60;
  DateTime? _pausedAt;
  Timer? _inactivityTimer;

  // Pestaña activa de la barra inferior: 0 = Objetivos, 1 = Configuración
  int _bottomTabIndex = 0;

  // Estado de actualización online de divisas
  String? _ratesLastUpdatedText;
  bool _isUpdatingRates = false;

  late final AnimationController _liquidController;
  late final AnimationController _confettiController;
  List<_ConfettiParticle> _confettiParticles = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _liquidController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _confettiParticles = []);
        }
      });

    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    _liquidController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_appPin == null || _autoLockSeconds == -1) return;

    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _pausedAt ??= DateTime.now();
      if (_autoLockSeconds == 0 && !_isLocked) {
        setState(() => _isLocked = true);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedAt != null && _autoLockSeconds > 0) {
        final elapsed = DateTime.now().difference(_pausedAt!).inSeconds;
        if (elapsed >= _autoLockSeconds && !_isLocked) {
          setState(() => _isLocked = true);
        }
      }
      _pausedAt = null;
      _resetInactivityTimer();
    }
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    if (_appPin == null || _autoLockSeconds <= 0 || _isLocked) return;

    _inactivityTimer = Timer(Duration(seconds: _autoLockSeconds), () {
      if (mounted && _appPin != null && !_isLocked) {
        setState(() => _isLocked = true);
      }
    });
  }

  Future<void> _updateAutoLockInterval(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kAutoLockSecondsKey, seconds);
    setState(() => _autoLockSeconds = seconds);
    _resetInactivityTimer();
    _showSnack('Bloqueo automático actualizado.');
  }

  Future<void> _bootstrap() async {
    await CurrencyRatesService.loadCachedRates();

    final prefs = await SharedPreferences.getInstance();
    final onboarded = prefs.getBool(kOnboardedKey) ?? false;
    final savedCurr = prefs.getString(kCurrencyKey) ?? 'EUR';
    final savedSize = prefs.getString(kCardSizeKey) ?? 'large';
    final savedPin = prefs.getString(kAppPinKey);
    final bioEnabled = prefs.getBool(kBiometricEnabledKey) ?? true;
    final savedAutoLock = prefs.getInt(kAutoLockSecondsKey) ?? 60;
    final cloudProv = prefs.getString(kAutoCloudProviderKey) ?? 'none';
    final lastSync = prefs.getString(kLastCloudSyncKey);
    final cachedRatesDate = prefs.getString(kCachedRatesDateKey);
    final rawGoals = prefs.getString(kStorageKey);

    final validGlobalCurr = kCurrencies.any((c) => c.code == savedCurr) ? savedCurr : 'EUR';

    List<GoalItem> loaded = [];
    if (rawGoals != null && rawGoals.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawGoals);
        if (decoded is List) {
          loaded = decoded
              .map((e) => GoalItem.fromJson(
                    Map<String, dynamic>.from(e),
                    fallbackCurrency: validGlobalCurr,
                  ))
              .toList();
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _currencyCode = validGlobalCurr;
      _cardSize = CardSizeMode.values.firstWhere(
        (m) => m.name == savedSize,
        orElse: () => CardSizeMode.large,
      );
      _appPin = (savedPin != null && savedPin.length >= 4) ? savedPin : null;
      _biometricEnabled = bioEnabled;
      _autoLockSeconds = savedAutoLock;
      _autoCloudProvider = cloudProv;
      _lastCloudSyncText = lastSync;
      _ratesLastUpdatedText = cachedRatesDate;
      _goals = loaded;
      _sortGoalsPreservingPinned();
      _showOnboarding = !onboarded;
      _isLocked = onboarded && _appPin != null;
      _isLoading = false;
    });

    _resetInactivityTimer();
    _refreshRatesOnline(silent: true);
  }

  Future<void> _refreshRatesOnline({bool silent = false}) async {
    if (_isUpdatingRates) return;
    if (mounted) setState(() => _isUpdatingRates = true);

    final updatedStamp = await CurrencyRatesService.fetchOnlineRates();
    if (!mounted) return;

    setState(() {
      _isUpdatingRates = false;
      if (updatedStamp != null) {
        _ratesLastUpdatedText = updatedStamp;
      }
    });

    if (!silent) {
      if (updatedStamp != null) {
        _showSnack('Todas las divisas actualizadas en vivo.');
      } else {
        _showSnack('Sin conexión; usando tasas guardadas offline.', isError: true);
      }
    }
  }

  String _buildBackupJsonString() {
    final payload = {
      'app': 'Metas Personales',
      'version': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'currency': _currencyCode,
      'cardSize': _cardSize.name,
      'goals': _goals.map((g) => g.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> _saveGoals({bool triggerCloudBackup = true}) async {
    _sortGoalsPreservingPinned();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kStorageKey, jsonEncode(_goals.map((g) => g.toJson()).toList()));

    if (triggerCloudBackup && _autoCloudProvider != 'none') {
      final ok = await PrivateCloudBackupService.uploadBackup(
        provider: _autoCloudProvider,
        jsonPayload: _buildBackupJsonString(),
      );
      if (ok && mounted) {
        final nowText = DateFormat('dd/MM HH:mm').format(DateTime.now());
        await prefs.setString(kLastCloudSyncKey, nowText);
        setState(() => _lastCloudSyncText = nowText);
      }
    }
  }

  void _sortGoalsPreservingPinned() {
    final pinned = _goals.where((g) => g.pinned).toList();
    final unpinned = _goals.where((g) => !g.pinned).toList();
    _goals = [...pinned, ...unpinned];
  }

  List<GoalItem> _buildSampleGoals(String baseCurr) {
    return [
      GoalItem(
        id: 'goal-1',
        title: 'MacBook Pro 16" M4',
        category: 'Tecnología',
        subcategory: 'Ordenadores y Tablets',
        currencyCode: baseCurr,
        price: 2600,
        pinned: true,
        iconKey: 'tech',
        image: 'preset:tech',
        transactions: [
          GoalTransaction(id: 'tx-101', date: '2026-10-05', amount: 850, note: 'Ahorro inicial de proyecto'),
          GoalTransaction(id: 'tx-102', date: '2026-11-01', amount: 450, note: 'Aporte mensual noviembre'),
          GoalTransaction(id: 'tx-103', date: '2026-11-28', amount: 390, note: 'Ingreso extra freelance'),
        ],
      ),
      GoalItem(
        id: 'goal-2',
        title: 'Viaje a Kioto y Tokio',
        category: 'Viajes',
        subcategory: 'Vacaciones Internacionales',
        currencyCode: 'JPY',
        price: 450000,
        iconKey: 'travel',
        image: 'preset:travel',
        transactions: [
          GoalTransaction(id: 'tx-201', date: '2026-09-15', amount: 150000, note: 'Reserva fondo vacaciones'),
          GoalTransaction(id: 'tx-202', date: '2026-10-20', amount: 80000, note: 'Cambio a yenes'),
        ],
      ),
      GoalItem(
        id: 'goal-3',
        title: 'Escapada a Varsovia y Praga',
        category: 'Viajes',
        subcategory: 'Escapadas de Fin de Semana',
        currencyCode: 'PLN',
        price: 3800,
        iconKey: 'travel',
        image: 'preset:travel',
        transactions: [
          GoalTransaction(id: 'tx-301', date: '2026-10-02', amount: 1500, note: 'Vuelos y hotel'),
        ],
      ),
    ];
  }

  String _formatPercent(double pct) {
    final truncated = ((math.max(0.0, pct) + 1e-9) * 100).floorToDouble() / 100.0;
    return '${truncated.toStringAsFixed(2).replaceAll('.', ',')}%';
  }

  void _triggerConfetti() {
    final rnd = math.Random();
    final colors = [
      const Color(0xFFFACC15),
      const Color(0xFFF59E0B),
      const Color(0xFF38BDF8),
      const Color(0xFF10B981),
      const Color(0xFFEC4899),
      const Color(0xFFA855F7),
    ];
    setState(() {
      _confettiParticles = List.generate(65, (i) {
        return _ConfettiParticle(
          xRatio: rnd.nextDouble(),
          driftX: (rnd.nextDouble() - 0.5) * 160,
          speed: 0.75 + rnd.nextDouble() * 0.5,
          rotation: rnd.nextDouble() * math.pi * 4,
          size: 7 + rnd.nextDouble() * 6,
          color: colors[i % colors.length],
        );
      });
    });
    _confettiController.forward(from: 0.0);
  }

  void _showSnack(String text, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? const Color(0xFFE11D48) : const Color(0xFF18181B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(milliseconds: 2600),
      ),
    );
  }

  Future<bool> _verifyPinIfNeeded(String actionTitle) async {
    if (_appPin == null || _appPin!.isEmpty) return true;
    final controller = TextEditingController();
    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(actionTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Introduce tu PIN de seguridad para confirmar esta acción.'),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 6),
              decoration: InputDecoration(
                hintText: '••••',
                counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
            onPressed: () {
              if (controller.text.trim() == _appPin) {
                Navigator.pop(ctx, true);
              } else {
                _showSnack('PIN incorrecto.', isError: true);
              }
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return verified == true;
  }

  Future<void> _requestDeleteGoal(GoalItem goal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('¿Eliminar objetivo?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Se borrará "${goal.title}" y todo su historial de forma permanente.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    if (!await _verifyPinIfNeeded('Confirmar eliminación')) return;

    setState(() {
      _goals.removeWhere((g) => g.id == goal.id);
    });
    await _saveGoals();
    _showSnack('Objetivo eliminado.');
  }

  Future<void> _requestFinishGoal(GoalItem goal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('¿Finalizar esta meta?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          'Se marcará "${goal.title}" como cumplida y pasará a la ventana de trofeos en color amarillo dorado.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: const Color(0xFF09090B),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finalizar meta', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() {
      goal.manuallyCompleted = true;
      goal.pinned = false;
    });
    await _saveGoals();
    _triggerConfetti();
    _showSnack('🏆 ¡Meta finalizada y movida a la copa de cumplidas!');
  }

  Future<void> _togglePinGoal(GoalItem goal) async {
    setState(() {
      goal.pinned = !goal.pinned;
      _sortGoalsPreservingPinned();
    });
    await _saveGoals();
    _showSnack(goal.pinned ? 'Objetivo fijado arriba.' : 'Objetivo desfijado.');
  }

  Future<void> _setCardSize(CardSizeMode mode) async {
    setState(() => _cardSize = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kCardSizeKey, mode.name);
  }

  Future<void> _changeCurrency(String code) async {
    setState(() => _currencyCode = code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kCurrencyKey, code);
    _showSnack('Divisa principal cambiada a $code.');
  }

  Future<void> _applyJsonContent(String content) async {
    final decoded = jsonDecode(content);
    final rawList = decoded is List ? decoded : decoded['goals'];
    if (rawList is! List) throw Exception('Formato inválido');

    final prefs = await SharedPreferences.getInstance();
    String targetCurr = _currencyCode;
    if (decoded is Map && decoded['currency'] != null) {
      final c = decoded['currency'].toString();
      if (kCurrencies.any((item) => item.code == c)) {
        targetCurr = c;
        await prefs.setString(kCurrencyKey, c);
      }
    }

    final imported = rawList
        .map((e) => GoalItem.fromJson(
              Map<String, dynamic>.from(e),
              fallbackCurrency: targetCurr,
            ))
        .toList();

    setState(() {
      _currencyCode = targetCurr;
      _goals = imported;
      if (decoded is Map && decoded['cardSize'] != null) {
        final s = decoded['cardSize'].toString();
        _cardSize = CardSizeMode.values.firstWhere((m) => m.name == s, orElse: () => _cardSize);
        prefs.setString(kCardSizeKey, _cardSize.name);
      }
      _sortGoalsPreservingPinned();
    });
    await _saveGoals(triggerCloudBackup: false);
  }

  Future<void> _exportBackupJSON() async {
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final filename = 'metas-personales-respaldo-$dateStr.json';
      final jsonStr = _buildBackupJsonString();

      if (kIsWeb) {
        final bytes = Uint8List.fromList(utf8.encode(jsonStr));
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(bytes, name: filename, mimeType: 'application/json')],
            text: 'Respaldo Metas Personales (.json)',
          ),
        );
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$filename');
        await file.writeAsString(jsonStr);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            text: 'Respaldo Metas Personales (.json)',
          ),
        );
      }
    } catch (_) {
      _showSnack('Error al exportar respaldo JSON.', isError: true);
    }
  }

  Future<void> _importBackupJSON() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final picked = result.files.single;
      String? content;
      if (picked.bytes != null) {
        content = utf8.decode(picked.bytes!);
      } else if (!kIsWeb && picked.path != null) {
        content = await File(picked.path!).readAsString();
      }
      if (content == null || content.isEmpty) return;
      await _applyJsonContent(content);
      _showSnack('Datos restaurados correctamente desde JSON.');
    } catch (_) {
      _showSnack('El archivo JSON no es válido.', isError: true);
    }
  }

  Future<bool> _showFirstTimeCloudPrivacyDialog(String providerLabel) async {
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Privacidad de tu cuenta $providerLabel',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          'Tu cuenta de $providerLabel se utilizará ÚNICAMENTE para guardar y sincronizar el archivo de respaldo "metas_personales_backup.json" en tu propio espacio privado en la nube.\n\n'
          '• Esta aplicación NO recopila, lee ni almacena ningún dato personal o financiero en servidores externos.\n'
          '• Tus datos viajan directamente desde tu dispositivo o navegador a tu cuenta personal.',
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Entendido y vincular', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return accepted == true;
  }

  Future<void> _configureAutoCloudBackup(String provider) async {
    final prefs = await SharedPreferences.getInstance();
    if (provider == 'none') {
      if (_autoCloudProvider == 'gdrive') {
        await PrivateCloudBackupService.disconnectGoogleDrive();
      }
      await prefs.setString(kAutoCloudProviderKey, 'none');
      setState(() => _autoCloudProvider = 'none');
      _showSnack('Copia automática en la nube desactivada.');
      return;
    }

    final alreadyAccepted = prefs.getBool(kCloudPrivacyAcceptedKey) ?? false;
    if (!alreadyAccepted) {
      final ok = await _showFirstTimeCloudPrivacyDialog('Google Drive');
      if (!ok) return;
      await prefs.setBool(kCloudPrivacyAcceptedKey, true);
    }

    final connected = await PrivateCloudBackupService.connectGoogleDrive();
    if (!connected) {
      _showSnack('No se pudo vincular la cuenta de Google Drive.', isError: true);
      return;
    }

    await prefs.setString(kAutoCloudProviderKey, 'gdrive');
    setState(() => _autoCloudProvider = 'gdrive');
    _showSnack('Copia automática activada en Google Drive.');
    await _saveGoals(triggerCloudBackup: true);
  }

  Future<void> _restoreFromCloudNow() async {
    if (_autoCloudProvider == 'none') return;
    _showSnack('Buscando respaldo en Google Drive...');
    final content = await PrivateCloudBackupService.downloadBackup(provider: _autoCloudProvider);
    if (content == null || content.isEmpty) {
      _showSnack('No se encontró ningún respaldo previo en tu nube.', isError: true);
      return;
    }
    try {
      await _applyJsonContent(content);
      _showSnack('¡Copia restaurada desde tu nube personal!');
    } catch (_) {
      _showSnack('El respaldo descargado está dañado.', isError: true);
    }
  }

  void _openGoalFormModal({GoalItem? editGoal}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GoalFormModal(
        existingGoal: editGoal,
        defaultCategory: _activeCategoryFilter != 'Todas' ? _activeCategoryFilter : 'Tecnología',
        defaultCurrencyCode: _currencyCode,
        onSave: (savedGoal, isNew) async {
          setState(() {
            _bottomTabIndex = 0;
            if (isNew) {
              _goals.add(savedGoal);
            } else {
              final idx = _goals.indexWhere((g) => g.id == savedGoal.id);
              if (idx != -1) _goals[idx] = savedGoal;
            }
          });
          await _saveGoals();
          if (savedGoal.isCompleted) {
            _triggerConfetti();
            _showSnack('🏆 ¡Objetivo alcanzado y añadido a Metas Cumplidas!');
          } else {
            _showSnack(isNew ? '¡Nuevo objetivo guardado!' : 'Objetivo actualizado.');
          }
        },
      ),
    );
  }

  void _openGoalDetail(GoalItem goal) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GoalDetailScreen(
          goal: goal,
          liquidAnimation: _liquidController,
          onGoalUpdated: () async {
            setState(() {});
            await _saveGoals();
          },
          onGoalCompletedCelebration: _triggerConfetti,
          onEditGoal: () => _openGoalFormModal(editGoal: goal),
          onDeleteGoal: () async {
            Navigator.of(context).pop();
            await _requestDeleteGoal(goal);
          },
          onFinishToggle: () async {
            if (goal.isCompleted) {
              setState(() => goal.manuallyCompleted = false);
              await _saveGoals();
              _showSnack('Meta reactivada.');
            } else {
              await _requestFinishGoal(goal);
            }
          },
        ),
      ),
    );
  }

  void _openCompletedGoalsScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompletedGoalsScreen(
          goals: _goals,
          onOpenDetail: _openGoalDetail,
          onReactivate: (goal) async {
            setState(() => goal.manuallyCompleted = false);
            await _saveGoals();
            _showSnack('Meta reactivada en tus objetivos.');
          },
          onDelete: _requestDeleteGoal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_isLocked && _appPin != null) {
      return PinLockScreen(
        expectedPin: _appPin!,
        biometricEnabled: _biometricEnabled,
        onUnlocked: () {
          setState(() => _isLocked = false);
          _resetInactivityTimer();
        },
      );
    }

    if (_showOnboarding) {
      return OnboardingScreen(
        initialCurrency: _currencyCode,
        onCompleted: (chosenCurrency, loadDemo) async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(kCurrencyKey, chosenCurrency);
          await prefs.setBool(kOnboardedKey, true);
          setState(() {
            _currencyCode = chosenCurrency;
            _goals = loadDemo ? _buildSampleGoals(chosenCurrency) : [];
            _showOnboarding = false;
          });
          await _saveGoals();
        },
      );
    }

    final activeGoals = _goals.where((g) => !g.isCompleted).toList();
    final completedCount = _goals.where((g) => g.isCompleted).length;
    final filteredGoals = _activeCategoryFilter == 'Todas'
        ? activeGoals
        : activeGoals.where((g) => g.category == _activeCategoryFilter).toList();

    final totalSaved = activeGoals.fold<double>(
      0.0,
      (acc, g) => acc + convertCurrency(g.savedAmount, g.currencyCode, _currencyCode),
    );
    final totalTarget = activeGoals.fold<double>(
      0.0,
      (acc, g) => acc + convertCurrency(g.price, g.currencyCode, _currencyCode),
    );
    final globalPct = totalTarget > 0 ? ((totalSaved / totalTarget) * 100.0).clamp(0.0, 100.0) : 0.0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderCol = isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final size = MediaQuery.of(context).size;
    final isWideOrWeb = size.width >= 680;

    final Widget activeBody = _bottomTabIndex == 1
        ? _SettingsBodyView(
            currencyCode: _currencyCode,
            hasPin: _appPin != null,
            biometricEnabled: _biometricEnabled,
            autoLockSeconds: _autoLockSeconds,
            autoCloudProvider: _autoCloudProvider,
            lastCloudSyncText: _lastCloudSyncText,
            ratesLastUpdatedText: _ratesLastUpdatedText,
            isUpdatingRates: _isUpdatingRates,
            onRefreshRates: () => _refreshRatesOnline(silent: false),
            onChangeCurrency: _changeCurrency,
            onToggleBiometric: (val) async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool(kBiometricEnabledKey, val);
              setState(() => _biometricEnabled = val);
            },
            onChangeAutoLock: _updateAutoLockInterval,
            onSelectCloudProvider: _configureAutoCloudBackup,
            onRestoreFromCloud: _restoreFromCloudNow,
            onExportJson: _exportBackupJSON,
            onImportJson: _importBackupJSON,
            onSetPin: (newPin) async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(kAppPinKey, newPin);
              setState(() => _appPin = newPin);
              _resetInactivityTimer();
              _showSnack('PIN de privacidad activado.');
            },
            onRemovePin: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove(kAppPinKey);
              _inactivityTimer?.cancel();
              setState(() => _appPin = null);
              _showSnack('Bloqueo por PIN desactivado.');
            },
            onReopenOnboarding: () {
              setState(() {
                _bottomTabIndex = 0;
                _showOnboarding = true;
              });
            },
            onResetAll: () async {
              if (!await _verifyPinIfNeeded('Reiniciar aplicación')) return;
              final prefs = await SharedPreferences.getInstance();
              for (final k in [
                kStorageKey,
                kCurrencyKey,
                kOnboardedKey,
                kCardSizeKey,
                kAppPinKey,
                kBiometricEnabledKey,
                kAutoLockSecondsKey,
                kAutoCloudProviderKey,
                kLastCloudSyncKey,
              ]) {
                await prefs.remove(k);
              }
              _inactivityTimer?.cancel();
              setState(() {
                _goals = [];
                _currencyCode = 'EUR';
                _cardSize = CardSizeMode.large;
                _appPin = null;
                _autoLockSeconds = 60;
                _autoCloudProvider = 'none';
                _lastCloudSyncText = null;
                _bottomTabIndex = 0;
                _showOnboarding = true;
              });
              _showSnack('Datos eliminados y app reiniciada.');
            },
          )
        : (isWideOrWeb
            ? _buildTabletOrWebLayout(
                isDark: isDark,
                cardBg: cardBg,
                borderCol: borderCol,
                filteredGoals: filteredGoals,
                completedCount: completedCount,
                totalSaved: totalSaved,
                totalTarget: totalTarget,
                globalPct: globalPct,
                screenWidth: size.width,
              )
            : _buildMobilePortraitLayout(
                isDark: isDark,
                cardBg: cardBg,
                borderCol: borderCol,
                filteredGoals: filteredGoals,
                completedCount: completedCount,
                totalSaved: totalSaved,
                totalTarget: totalTarget,
                globalPct: globalPct,
              ));

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetInactivityTimer(),
      child: Stack(
        children: [
          Scaffold(
            extendBody: true,
            body: activeBody,
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isWideOrWeb ? math.min(260.0, size.width * 0.22) : 20,
                  0,
                  isWideOrWeb ? math.min(260.0, size.width * 0.22) : 20,
                  12,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      height: 68,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF18181B).withValues(alpha: 0.76)
                            : Colors.white.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.black.withValues(alpha: 0.08),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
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
                              isActive: _bottomTabIndex == 0,
                              onTap: () {
                                setState(() {
                                  _bottomTabIndex = 0;
                                  if (_activeCategoryFilter != 'Todas') {
                                    _activeCategoryFilter = 'Todas';
                                  }
                                });
                              },
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openGoalFormModal(),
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
                                    color: const Color(0xFF0284C7).withValues(alpha: 0.45),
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
                              isActive: _bottomTabIndex == 1,
                              onTap: () => setState(() => _bottomTabIndex = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_confettiParticles.isNotEmpty)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _confettiController,
                builder: (_, __) => CustomPaint(
                  size: MediaQuery.of(context).size,
                  painter: _ConfettiPainter(
                    particles: _confettiParticles,
                    progress: _confettiController.value,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMobilePortraitLayout({
    required bool isDark,
    required Color cardBg,
    required Color borderCol,
    required List<GoalItem> filteredGoals,
    required int completedCount,
    required double totalSaved,
    required double totalTarget,
    required double globalPct,
  }) {
    final topSafePadding = MediaQuery.of(context).padding.top;
    final topHeaderHeight = topSafePadding + 234.0;

    return Stack(
      children: [
        Positioned.fill(
          child: filteredGoals.isEmpty
              ? _buildEmptyGoalsView(isDark, topPadding: topHeaderHeight + 16)
              : (_cardSize == CardSizeMode.small
                  ? GridView.builder(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(16, topHeaderHeight + 12, 16, 110),
                      itemCount: filteredGoals.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (context, index) =>
                          _buildInteractiveCard(filteredGoals[index], index, filteredGoals),
                    )
                  : ListView.builder(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(16, topHeaderHeight + 12, 16, 110),
                      itemCount: filteredGoals.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _buildInteractiveCard(filteredGoals[index], index, filteredGoals),
                      ),
                    )),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                padding: EdgeInsets.fromLTRB(16, topSafePadding + 8, 16, 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF09090B).withValues(alpha: 0.76)
                      : Colors.white.withValues(alpha: 0.82),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTopBrandBar(isDark, completedCount),
                    const SizedBox(height: 12),
                    _buildCompactKpiRow(
                      isDark: isDark,
                      cardBg: cardBg.withValues(alpha: 0.72),
                      borderCol: borderCol,
                      totalSaved: totalSaved,
                      totalTarget: totalTarget,
                      globalPct: globalPct,
                    ),
                    const SizedBox(height: 10),
                    _buildSizeAndOrderBar(isDark, cardBg.withValues(alpha: 0.72), borderCol),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 44,
                      child: ListView(
                        physics: const ClampingScrollPhysics(),
                        scrollDirection: Axis.horizontal,
                        children: [
                          _CategoryCircleFilter(
                            icon: Icons.apps_rounded,
                            color: const Color(0xFF2563EB),
                            selected: _activeCategoryFilter == 'Todas',
                            onTap: () => setState(() => _activeCategoryFilter = 'Todas'),
                          ),
                          ...kCategories.entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 10),
                              child: _CategoryCircleFilter(
                                icon: entry.value.icon,
                                color: entry.value.color,
                                selected: _activeCategoryFilter == entry.key,
                                onTap: () {
                                  setState(() {
                                    _activeCategoryFilter =
                                        (_activeCategoryFilter == entry.key && entry.key != 'Todas')
                                            ? 'Todas'
                                            : entry.key;
                                  });
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabletOrWebLayout({
    required bool isDark,
    required Color cardBg,
    required Color borderCol,
    required List<GoalItem> filteredGoals,
    required int completedCount,
    required double totalSaved,
    required double totalTarget,
    required double globalPct,
    required double screenWidth,
  }) {
    final topSafe = MediaQuery.of(context).padding.top;
    final gridCols = screenWidth >= 1050 ? 3 : 2;

    return Row(
      children: [
        ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              width: 340,
              padding: EdgeInsets.fromLTRB(16, topSafe + 12, 16, 95),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF121215).withValues(alpha: 0.85)
                    : Colors.white.withValues(alpha: 0.88),
                border: Border(right: BorderSide(color: borderCol)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopBrandBar(isDark, completedCount),
                  const SizedBox(height: 14),
                  _buildCompactKpiRow(
                    isDark: isDark,
                    cardBg: cardBg.withValues(alpha: 0.8),
                    borderCol: borderCol,
                    totalSaved: totalSaved,
                    totalTarget: totalTarget,
                    globalPct: globalPct,
                  ),
                  const SizedBox(height: 12),
                  _buildSizeAndOrderBar(isDark, cardBg.withValues(alpha: 0.8), borderCol),
                  const SizedBox(height: 14),
                  const Text(
                    'CATEGORÍAS',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GridView.count(
                      physics: const ClampingScrollPhysics(),
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      children: [
                        _CategoryCircleFilter(
                          icon: Icons.apps_rounded,
                          color: const Color(0xFF2563EB),
                          selected: _activeCategoryFilter == 'Todas',
                          onTap: () => setState(() => _activeCategoryFilter = 'Todas'),
                        ),
                        ...kCategories.entries.map(
                          (entry) => _CategoryCircleFilter(
                            icon: entry.value.icon,
                            color: entry.value.color,
                            selected: _activeCategoryFilter == entry.key,
                            onTap: () {
                              setState(() {
                                _activeCategoryFilter =
                                    (_activeCategoryFilter == entry.key && entry.key != 'Todas')
                                        ? 'Todas'
                                        : entry.key;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: filteredGoals.isEmpty
              ? _buildEmptyGoalsView(isDark, topPadding: topSafe + 16)
              : GridView.builder(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, topSafe + 14, 16, 105),
                  itemCount: filteredGoals.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _cardSize == CardSizeMode.small ? gridCols + 1 : gridCols,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: _cardSize == CardSizeMode.small
                        ? 0.82
                        : (_cardSize == CardSizeMode.medium ? 1.25 : 1.08),
                  ),
                  itemBuilder: (context, index) =>
                      _buildInteractiveCard(filteredGoals[index], index, filteredGoals),
                ),
        ),
      ],
    );
  }

  Widget _buildTopBrandBar(bool isDark, int completedCount) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(11),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0EA5E9).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.track_changes_rounded, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Metas Personales',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _autoCloudProvider != 'none'
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _autoCloudProvider == 'gdrive'
                          ? 'Respaldo Drive activo'
                          : (kIsWeb ? 'Guardado en navegador' : 'Guardado en dispositivo'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        InkWell(
          onTap: _openCompletedGoalsScreen,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 18),
                if (completedCount > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '$completedCount',
                    style: const TextStyle(
                      color: Color(0xFFF59E0B),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        if (_appPin != null) ...[
          _HeaderIconButton(
            icon: Icons.lock_rounded,
            onTap: () => setState(() => _isLocked = true),
          ),
          const SizedBox(width: 6),
        ],
        _HeaderIconButton(
          icon: widget.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          iconColor: widget.isDarkMode ? const Color(0xFFFBBF24) : null,
          onTap: widget.onToggleTheme,
        ),
      ],
    );
  }

  Widget _buildCompactKpiRow({
    required bool isDark,
    required Color cardBg,
    required Color borderCol,
    required double totalSaved,
    required double totalTarget,
    required double globalPct,
  }) {
    return Row(
      children: [
        Expanded(
          child: _KpiTile(
            icon: Icons.savings_rounded,
            iconColor: const Color(0xFF10B981),
            label: 'TOTAL',
            value: formatMoney(totalSaved, _currencyCode),
            valueColor: const Color(0xFF10B981),
            bg: cardBg,
            border: borderCol,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _KpiTile(
            icon: Icons.track_changes_rounded,
            iconColor: const Color(0xFFF59E0B),
            label: 'ECONÓMICA',
            value: formatMoney(totalTarget, _currencyCode),
            valueColor: isDark ? Colors.white : const Color(0xFF0F172A),
            bg: cardBg,
            border: borderCol,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _KpiTile(
            icon: Icons.donut_large_rounded,
            iconColor: const Color(0xFF0EA5E9),
            label: 'PROGRESO',
            value: _formatPercent(globalPct),
            valueColor: const Color(0xFF0EA5E9),
            bg: cardBg,
            border: borderCol,
          ),
        ),
      ],
    );
  }

  Widget _buildSizeAndOrderBar(bool isDark, Color cardBg, Color borderCol) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderCol),
          ),
          child: Row(
            children: [
              _SizeSwitchBtn(
                icon: Icons.crop_landscape_rounded,
                selected: _cardSize == CardSizeMode.large,
                onTap: () => _setCardSize(CardSizeMode.large),
              ),
              _SizeSwitchBtn(
                icon: Icons.view_agenda_outlined,
                selected: _cardSize == CardSizeMode.medium,
                onTap: () => _setCardSize(CardSizeMode.medium),
              ),
              _SizeSwitchBtn(
                icon: Icons.grid_view_rounded,
                selected: _cardSize == CardSizeMode.small,
                onTap: () => _setCardSize(CardSizeMode.small),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: () => setState(() => _isReorderMode = !_isReorderMode),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: _isReorderMode ? const Color(0xFF0284C7) : cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isReorderMode ? const Color(0xFF0EA5E9) : borderCol,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.swap_vert_rounded,
                  size: 16,
                  color: _isReorderMode ? Colors.white : const Color(0xFF0EA5E9),
                ),
                const SizedBox(width: 4),
                Text(
                  _isReorderMode ? 'Listo' : 'Ordenar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _isReorderMode
                        ? Colors.white
                        : (isDark ? const Color(0xFFE4E4E7) : const Color(0xFF334155)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyGoalsView(bool isDark, {required double topPadding}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, topPadding, 24, 110),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.add_rounded, color: Color(0xFF0EA5E9), size: 32),
            ),
            const SizedBox(height: 14),
            const Text(
              'Aún no tienes objetivos activos aquí',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Crea tu primer objetivo añadiendo una foto, título, categoría, moneda y meta.',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF475569),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _openGoalFormModal(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Crear primer objetivo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveCard(GoalItem goal, int index, List<GoalItem> visibleList) {
    final cardWidget = GoalCardWidget(
      goal: goal,
      sizeMode: _cardSize,
      isReorderMode: _isReorderMode,
      percentFormatter: _formatPercent,
      liquidAnimation: _liquidController,
      onTap: () {
        if (!_isReorderMode) _openGoalDetail(goal);
      },
      onFinish: () => _requestFinishGoal(goal),
      onTogglePin: () => _togglePinGoal(goal),
      onEdit: () => _openGoalFormModal(editGoal: goal),
      onDelete: () => _requestDeleteGoal(goal),
    );

    if (!_isReorderMode) return cardWidget;

    return LongPressDraggable<String>(
      data: goal.id,
      delay: const Duration(milliseconds: 80),
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: _cardSize == CardSizeMode.small ? 170 : 320,
          child: Opacity(opacity: 0.9, child: cardWidget),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cardWidget),
      child: DragTarget<String>(
        onAcceptWithDetails: (details) async {
          final sourceId = details.data;
          if (sourceId == goal.id) return;
          setState(() {
            final fromIdx = _goals.indexWhere((g) => g.id == sourceId);
            final toIdx = _goals.indexWhere((g) => g.id == goal.id);
            if (fromIdx != -1 && toIdx != -1) {
              final moved = _goals.removeAt(fromIdx);
              moved.pinned = goal.pinned;
              _goals.insert(toIdx, moved);
              _sortGoalsPreservingPinned();
            }
          });
          await _saveGoals();
        },
        builder: (_, candidateData, __) {
          return AnimatedScale(
            scale: candidateData.isNotEmpty ? 1.03 : 1.0,
            duration: const Duration(milliseconds: 150),
            child: cardWidget,
          );
        },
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

class _KpiTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final Color bg;
  final Color border;

  const _KpiTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.bg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: iconColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: valueColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SizeSwitchBtn extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SizeSwitchBtn({required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0284C7) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: selected ? Colors.white : Colors.grey,
        ),
      ),
    );
  }
}

class _CategoryCircleFilter extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryCircleFilter({
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark
                  ? const Color(0xFF18181B).withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.85)),
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? color : (isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0)),
          ),
          boxShadow: selected
              ? [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 3))]
              : null,
        ),
        child: Icon(
          icon,
          size: 19,
          color: selected ? Colors.white : (isDark ? const Color(0xFFD4D4D8) : const Color(0xFF475569)),
        ),
      ),
    );
  }
}

// ============================================================================
// TARJETA DE OBJETIVO
// ============================================================================
class GoalCardWidget extends StatelessWidget {
  final GoalItem goal;
  final CardSizeMode sizeMode;
  final bool isReorderMode;
  final String Function(double) percentFormatter;
  final Animation<double> liquidAnimation;
  final VoidCallback onTap;
  final VoidCallback onFinish;
  final VoidCallback onTogglePin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const GoalCardWidget({
    super.key,
    required this.goal,
    required this.sizeMode,
    required this.isReorderMode,
    required this.percentFormatter,
    required this.liquidAnimation,
    required this.onTap,
    required this.onFinish,
    required this.onTogglePin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmall = sizeMode == CardSizeMode.small;
    final isMedium = sizeMode == CardSizeMode.medium;
    final catCfg = kCategories[goal.category] ?? kCategories['Tecnología']!;
    final subColor = kSubcategoryColors[goal.subcategory] ?? const Color(0xFF38BDF8);
    final pct = goal.progressPercent;

    final bannerHeight = isSmall ? 92.0 : (isMedium ? 115.0 : 152.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF18181B) : Colors.white,
          borderRadius: BorderRadius.circular(isSmall ? 18 : 24),
          border: Border.all(
            color: isReorderMode
                ? const Color(0xFF0EA5E9)
                : (goal.pinned
                    ? const Color(0xFFFBBF24).withValues(alpha: 0.75)
                    : (isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0))),
            width: isReorderMode ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: isSmall ? MainAxisSize.max : MainAxisSize.min,
          children: [
            SizedBox(
              height: bannerHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _GoalBannerVisual(goal: goal),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.72),
                          Colors.black.withValues(alpha: 0.12),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    right: isSmall ? 64 : 130,
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: catCfg.color,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            goal.category,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: isSmall ? 9.5 : 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isSmall)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [catCfg.color, subColor]),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Text(
                              goal.subcategory,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: isReorderMode
                          ? [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0284C7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.drag_indicator_rounded, color: Colors.white, size: 15),
                              ),
                            ]
                          : [
                              _BannerMiniBtn(
                                icon: Icons.emoji_events_outlined,
                                onTap: onFinish,
                              ),
                              const SizedBox(width: 4),
                              _BannerMiniBtn(
                                icon: goal.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                                bgColor: goal.pinned ? const Color(0xFFF59E0B) : null,
                                iconColor: goal.pinned ? const Color(0xFF09090B) : Colors.white,
                                onTap: onTogglePin,
                              ),
                              if (!isSmall) ...[
                                const SizedBox(width: 4),
                                _BannerMiniBtn(icon: Icons.edit_rounded, onTap: onEdit),
                                const SizedBox(width: 4),
                                _BannerMiniBtn(
                                  icon: Icons.delete_outline_rounded,
                                  hoverRed: true,
                                  onTap: onDelete,
                                ),
                              ],
                            ],
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (goal.pinned) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFACC15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Fijado',
                              style: TextStyle(
                                color: Color(0xFF09090B),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            goal.currencyCode,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (isDark ? const Color(0xFF18181B) : Colors.white).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        percentFormatter(pct),
                        style: TextStyle(
                          fontSize: isSmall ? 10.5 : 11.5,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isSmall)
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: liquidAnimation,
                        builder: (_, __) => CustomPaint(
                          painter: _LiquidWaterPainter(
                            fillRatio: pct / 100.0,
                            phase: liquidAnimation.value * 2 * math.pi,
                            showBubbles: true,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            goal.title,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: pct / 100.0,
                                  minHeight: 5,
                                  backgroundColor: isDark
                                      ? const Color(0xFF27272A).withValues(alpha: 0.7)
                                      : const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                                  valueColor: const AlwaysStoppedAnimation(Color(0xFF0284C7)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              _TransparentMiniRow(
                                label: 'Avanzado',
                                value: formatMoney(goal.savedAmount, goal.currencyCode),
                                valueColor: const Color(0xFF10B981),
                                borderColor: const Color(0xFF10B981).withValues(alpha: 0.4),
                              ),
                              const SizedBox(height: 4),
                              _TransparentMiniRow(
                                label: 'Precio',
                                value: formatMoney(goal.safePrice, goal.currencyCode),
                                valueColor: isDark ? Colors.white : const Color(0xFF0F172A),
                                borderColor: const Color(0xFF0EA5E9).withValues(alpha: 0.4),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: EdgeInsets.all(isMedium ? 12 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: TextStyle(
                        fontSize: isMedium ? 15.5 : 17.5,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${goal.transactions.length} ${goal.transactions.length == 1 ? 'movimiento' : 'movimientos'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pct / 100.0,
                        minHeight: 8,
                        backgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF0284C7)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF09090B).withValues(alpha: 0.7)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Avanzado',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatMoney(goal.savedAmount, goal.currencyCode),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF10B981),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF27272A).withValues(alpha: 0.85)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: const Color(0xFF0EA5E9).withValues(alpha: 0.3),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: AnimatedBuilder(
                                    animation: liquidAnimation,
                                    builder: (_, __) => CustomPaint(
                                      painter: _LiquidWaterPainter(
                                        fillRatio: pct / 100.0,
                                        phase: liquidAnimation.value * 2 * math.pi,
                                        showBubbles: false,
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Precio',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isDark
                                              ? const Color(0xFFBAE6FD)
                                              : const Color(0xFF0C4A6E),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formatMoney(goal.safePrice, goal.currencyCode),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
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
}

class _TransparentMiniRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color borderColor;

  const _TransparentMiniRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF18181B) : Colors.white).withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFE4E4E7) : const Color(0xFF334155),
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: valueColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerMiniBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? bgColor;
  final Color iconColor;
  final bool hoverRed;

  const _BannerMiniBtn({
    required this.icon,
    required this.onTap,
    this.bgColor,
    this.iconColor = Colors.white,
    this.hoverRed = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: bgColor ?? Colors.black.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Icon(icon, size: 14, color: iconColor),
      ),
    );
  }
}

// ============================================================================
// PINTOR DE AGUA LÍQUIDA CON OLAS Y BURBUJAS
// ============================================================================
class _LiquidWaterPainter extends CustomPainter {
  final double fillRatio;
  final double phase;
  final bool showBubbles;

  _LiquidWaterPainter({
    required this.fillRatio,
    required this.phase,
    required this.showBubbles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = fillRatio.clamp(0.0, 1.0);
    if (clamped <= 0.001) return;

    final baseWaterTop = size.height * (1.0 - clamped);
    final waveAmp = clamped >= 0.99 ? 0.5 : 3.2;

    final backPath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = baseWaterTop + math.sin((x / size.width) * 2 * math.pi - phase * 0.8) * (waveAmp * 0.85);
      backPath.lineTo(x, y);
    }
    backPath
      ..lineTo(size.width, size.height)
      ..close();

    final backPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFF2563EB).withValues(alpha: 0.42),
          const Color(0xFF38BDF8).withValues(alpha: 0.32),
        ],
      ).createShader(Rect.fromLTWH(0, baseWaterTop, size.width, size.height - baseWaterTop));
    canvas.drawPath(backPath, backPaint);

    final frontPath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = baseWaterTop + math.sin((x / size.width) * 2.5 * math.pi + phase) * waveAmp;
      frontPath.lineTo(x, y);
    }
    frontPath
      ..lineTo(size.width, size.height)
      ..close();

    final frontPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFF1D4ED8).withValues(alpha: 0.52),
          const Color(0xFF0EA5E9).withValues(alpha: 0.38),
          const Color(0xFF22D3EE).withValues(alpha: 0.25),
        ],
      ).createShader(Rect.fromLTWH(0, baseWaterTop, size.width, size.height - baseWaterTop));
    canvas.drawPath(frontPath, frontPaint);

    if (showBubbles && clamped > 0.08) {
      final waterH = size.height - baseWaterTop;
      final bubbleSpecs = [
        (0.14, 0.0, 2.3),
        (0.32, 0.25, 1.7),
        (0.50, 0.50, 2.8),
        (0.68, 0.12, 1.8),
        (0.82, 0.68, 2.2),
        (0.90, 0.82, 1.6),
      ];
      for (final b in bubbleSpecs) {
        final t = ((phase / (2 * math.pi)) + b.$2) % 1.0;
        final bx = size.width * b.$1 + math.sin(t * math.pi * 2) * 2.5;
        final by = size.height - (t * waterH * 0.92);
        final alpha = (1.0 - t) * 0.75;
        final bubblePaint = Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: alpha);
        canvas.drawCircle(Offset(bx, by), b.$3, bubblePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidWaterPainter oldDelegate) =>
      oldDelegate.fillRatio != fillRatio ||
      oldDelegate.phase != phase ||
      oldDelegate.showBubbles != showBubbles;
}

// ============================================================================
// VISUALIZADOR DE PORTADA (COMPATIBLE CON WEB, MÓVIL Y DESKTOP)
// ============================================================================
class _GoalBannerVisual extends StatelessWidget {
  final GoalItem goal;
  final bool isGold;

  const _GoalBannerVisual({required this.goal, this.isGold = false});

  @override
  Widget build(BuildContext context) {
    final img = goal.image;
    if (img.isNotEmpty && !img.startsWith('preset:')) {
      if (img.startsWith('data:image')) {
        try {
          final base64Str = img.split(',').last;
          final bytes = base64Decode(base64Str);
          return Image.memory(bytes, fit: BoxFit.cover);
        } catch (_) {}
      } else if (img.startsWith('http')) {
        return Image.network(
          img,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPresetGradient(),
        );
      } else if (!kIsWeb && File(img).existsSync()) {
        return Image.file(File(img), fit: BoxFit.cover);
      }
    }
    return _buildPresetGradient();
  }

  Widget _buildPresetGradient() {
    final key = goal.image.startsWith('preset:') ? goal.image.replaceFirst('preset:', '') : goal.iconKey;
    final entry = kCategories.values.firstWhere(
      (c) => c.iconKey == key,
      orElse: () => kCategories['Tecnología']!,
    );
    final colors = isGold
        ? [const Color(0xFFFACC15), const Color(0xFFB45309)]
        : [entry.color, entry.secondaryColor];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(entry.icon, color: Colors.white.withValues(alpha: 0.95), size: 38),
      ),
    );
  }
}

// ============================================================================
// PANTALLA DE DETALLE DE OBJETIVO
// ============================================================================
class GoalDetailScreen extends StatefulWidget {
  final GoalItem goal;
  final Animation<double> liquidAnimation;
  final Future<void> Function() onGoalUpdated;
  final VoidCallback onGoalCompletedCelebration;
  final VoidCallback onEditGoal;
  final Future<void> Function() onDeleteGoal;
  final Future<void> Function() onFinishToggle;

  const GoalDetailScreen({
    super.key,
    required this.goal,
    required this.liquidAnimation,
    required this.onGoalUpdated,
    required this.onGoalCompletedCelebration,
    required this.onEditGoal,
    required this.onDeleteGoal,
    required this.onFinishToggle,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  String _fmtPercent(double pct) {
    final truncated = ((math.max(0.0, pct) + 1e-9) * 100).floorToDouble() / 100.0;
    return '${truncated.toStringAsFixed(2).replaceAll('.', ',')}%';
  }

  Future<void> _exportCsv() async {
    final g = widget.goal;
    final buf = StringBuffer('\uFEFF');
    buf.writeln('"Meta";"${g.title.replaceAll('"', '""')}"');
    buf.writeln('"Categoría";"${g.category}"');
    buf.writeln('"Subcategoría";"${g.subcategory}"');
    buf.writeln('"Divisa";"${g.currencyCode}"');
    buf.writeln('"Meta Total";"${g.price}"');
    buf.writeln('"Total Avanzado";"${g.savedAmount}"');
    buf.writeln('"Monto Faltante";"${g.remainingAmount}"');
    buf.writeln('"Progreso";"${_fmtPercent(g.progressPercent)}"');
    buf.writeln('');
    buf.writeln('"Fecha";"Tipo";"Concepto";"Importe";"Monto Faltante Acumulado"');

    final chrono = [...g.transactions]..sort((a, b) => a.date.compareTo(b.date));
    double running = 0;
    for (final tx in chrono) {
      running += tx.amount;
      final rem = math.max(0.0, g.safePrice - running);
      final tipo = tx.amount >= 0 ? 'Aumento' : 'Retiro / Ajuste';
      final nota = tx.note.isEmpty ? tipo : tx.note.replaceAll('"', '""');
      buf.writeln('"${tx.date}";"$tipo";"$nota";"${tx.amount}";"$rem"');
    }

    final csvContent = buf.toString();
    final filename = 'historial-${g.id}.csv';

    if (kIsWeb) {
      final bytes = Uint8List.fromList(utf8.encode(csvContent));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, name: filename, mimeType: 'text/csv')],
          text: 'Historial ${g.title} (.csv)',
        ),
      );
    } else {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsString(csvContent);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Historial ${g.title} (.csv)',
        ),
      );
    }
  }

  void _openTransactionModal({GoalTransaction? editTx}) {
    final wasCompleted = widget.goal.isCompleted;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TransactionFormModal(
        existingTx: editTx,
        currencyCode: widget.goal.currencyCode,
        onSave: (newTx, isNew) async {
          setState(() {
            if (isNew) {
              widget.goal.transactions.add(newTx);
            } else {
              final idx = widget.goal.transactions.indexWhere((t) => t.id == newTx.id);
              if (idx != -1) widget.goal.transactions[idx] = newTx;
            }
          });
          await widget.onGoalUpdated();
          if (!wasCompleted && widget.goal.isCompleted) {
            widget.onGoalCompletedCelebration();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.goal;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completed = g.isCompleted;
    final catCfg = kCategories[g.category] ?? kCategories['Tecnología']!;
    final subColor = kSubcategoryColors[g.subcategory] ?? const Color(0xFF38BDF8);
    final isWide = MediaQuery.of(context).size.width >= 680;

    final chrono = [...g.transactions]..sort((a, b) => a.date.compareTo(b.date));
    double running = 0;
    final enriched = chrono.map((tx) {
      running += tx.amount;
      return (tx: tx, remainingAfter: math.max(0.0, g.safePrice - running));
    }).toList().reversed.toList();

    final summaryCard = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 74,
                  height: 74,
                  child: _GoalBannerVisual(goal: g, isGold: completed),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: catCfg.color,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            g.category,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [catCfg.color, subColor]),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            g.subcategory,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            g.currencyCode,
                            style: const TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      g.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: completed
                            ? const Color(0xFFFACC15)
                            : const Color(0xFF10B981).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        completed ? '🏆 ¡Meta cumplida!' : 'En progreso',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: completed
                              ? const Color(0xFF09090B)
                              : const Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetailMetricBox(
                  label: 'AVANZADO',
                  value: formatMoney(g.savedAmount, g.currencyCode),
                  valueColor: const Color(0xFF10B981),
                  bgColor: const Color(0xFF10B981).withValues(alpha: 0.08),
                  borderColor: const Color(0xFF10B981).withValues(alpha: 0.25),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DetailMetricBox(
                  label: 'FALTANTE',
                  value: formatMoney(g.remainingAmount, g.currencyCode),
                  valueColor: const Color(0xFFF59E0B),
                  bgColor: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                  borderColor: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF27272A).withValues(alpha: 0.85)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF0EA5E9).withValues(alpha: 0.3),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: widget.liquidAnimation,
                          builder: (_, __) => CustomPaint(
                            painter: _LiquidWaterPainter(
                              fillRatio: g.progressPercent / 100.0,
                              phase: widget.liquidAnimation.value * 2 * math.pi,
                              showBubbles: true,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PRECIO META',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFBAE6FD)
                                    : const Color(0xFF0C4A6E),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatMoney(g.safePrice, g.currencyCode),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF09090B).withValues(alpha: 0.65)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(96, 96),
                        painter: _DonutRingPainter(
                          progress: g.progressPercent / 100.0,
                          trackColor: isDark
                              ? const Color(0xFF27272A)
                              : const Color(0xFFE2E8F0),
                          progressColor: const Color(0xFF10B981),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _fmtPercent(g.progressPercent),
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
                          ),
                          const Text('avanzado',
                              style: TextStyle(fontSize: 9.5, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(radius: 5, backgroundColor: Color(0xFF10B981)),
                        const SizedBox(width: 8),
                        Text(
                          'Avanzado: ${_fmtPercent(g.progressPercent)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 5,
                          backgroundColor: isDark
                              ? const Color(0xFF3F3F46)
                              : const Color(0xFFCBD5E1),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Faltante: ${_fmtPercent(g.remainingPercent)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final historyCard = Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Historial de Movimientos',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${g.transactions.length} ${g.transactions.length == 1 ? 'registro' : 'registros'}',
                        style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: () => _openTransactionModal(),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text(
                    'Añadir avance',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: enriched.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No hay movimientos registrados todavía.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: enriched.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (_, index) {
                      final row = enriched[index];
                      final tx = row.tx;
                      final isPos = tx.amount >= 0;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                        title: Text(
                          tx.note.isEmpty
                              ? (isPos ? 'Avance registrado' : 'Ajuste / retiro')
                              : tx.note,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                        subtitle: Text(
                          '${tx.date}  •  Faltante: ${formatMoney(row.remainingAfter, g.currencyCode)}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${isPos ? '+' : ''}${formatMoney(tx.amount, g.currencyCode)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                color: isPos
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFE11D48),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.edit_outlined,
                                  size: 18, color: Color(0xFF0EA5E9)),
                              onPressed: () => _openTransactionModal(editTx: tx),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 18, color: Color(0xFFE11D48)),
                              onPressed: () async {
                                setState(() {
                                  g.transactions.removeWhere((t) => t.id == tx.id);
                                });
                                await widget.onGoalUpdated();
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Detalle del Objetivo',
            maxLines: 1,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        actions: [
          IconButton(
            tooltip: completed ? 'Reactivar meta' : 'Finalizar meta',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 21),
            onPressed: () async {
              await widget.onFinishToggle();
              if (mounted) setState(() {});
            },
          ),
          IconButton(
            tooltip: 'Exportar CSV',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.table_chart_outlined, color: Color(0xFF10B981), size: 21),
            onPressed: _exportCsv,
          ),
          IconButton(
            tooltip: 'Editar',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.edit_rounded, color: Color(0xFF0EA5E9), size: 21),
            onPressed: () {
              widget.onEditGoal();
              setState(() {});
            },
          ),
          IconButton(
            tooltip: 'Eliminar',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.only(left: 6, right: 12),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE11D48), size: 21),
            onPressed: widget.onDeleteGoal,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 390,
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: summaryCard,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: historyCard),
                  ],
                )
              : Column(
                  children: [
                    summaryCard,
                    const SizedBox(height: 12),
                    Expanded(child: historyCard),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DetailMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color bgColor;
  final Color borderColor;

  const _DetailMetricBox({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: valueColor)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: valueColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _DonutRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _DonutRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 14) / 2;
    const strokeWidth = 11.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) => oldDelegate.progress != progress;
}

// ============================================================================
// PANTALLA DE METAS CUMPLIDAS (DORADAS)
// ============================================================================
class CompletedGoalsScreen extends StatefulWidget {
  final List<GoalItem> goals;
  final ValueChanged<GoalItem> onOpenDetail;
  final Future<void> Function(GoalItem) onReactivate;
  final Future<void> Function(GoalItem) onDelete;

  const CompletedGoalsScreen({
    super.key,
    required this.goals,
    required this.onOpenDetail,
    required this.onReactivate,
    required this.onDelete,
  });

  @override
  State<CompletedGoalsScreen> createState() => _CompletedGoalsScreenState();
}

class _CompletedGoalsScreenState extends State<CompletedGoalsScreen> {
  @override
  Widget build(BuildContext context) {
    final completed = widget.goals.where((g) => g.isCompleted).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Text('Metas Cumplidas', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          ],
        ),
      ),
      body: completed.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events_rounded, size: 54, color: Color(0xFFF59E0B)),
                    SizedBox(height: 12),
                    Text('Aún no hay metas cumplidas',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    SizedBox(height: 6),
                    Text(
                      'Cuando completes el 100 % de una meta o pulses su icono de trofeo dorado, aparecerá aquí.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: completed.length,
              itemBuilder: (_, idx) {
                final goal = completed[idx];
                return GestureDetector(
                  onTap: () => widget.onOpenDetail(goal),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFFACC15).withValues(alpha: 0.22),
                          const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFFBBF24), width: 1.8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 124,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _GoalBannerVisual(goal: goal, isGold: true),
                              Container(color: Colors.black.withValues(alpha: 0.35)),
                              Positioned(
                                top: 10,
                                left: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
                                    ),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    '🏆 FINALIZADA',
                                    style: TextStyle(
                                      color: Color(0xFF09090B),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Row(
                                  children: [
                                    _BannerMiniBtn(
                                      icon: Icons.refresh_rounded,
                                      bgColor: const Color(0xFFFBBF24),
                                      iconColor: const Color(0xFF09090B),
                                      onTap: () async {
                                        await widget.onReactivate(goal);
                                        if (mounted) setState(() {});
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    _BannerMiniBtn(
                                      icon: Icons.delete_outline_rounded,
                                      onTap: () async {
                                        await widget.onDelete(goal);
                                        if (mounted) setState(() {});
                                      },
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
                              Text(
                                goal.title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Logrado: ${formatMoney(goal.savedAmount, goal.currencyCode)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFF59E0B),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    'Meta: ${formatMoney(goal.safePrice, goal.currencyCode)}',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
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
  }
}

// ============================================================================
// FORMULARIO CREAR / EDITAR OBJETIVO
// ============================================================================
class _GoalFormModal extends StatefulWidget {
  final GoalItem? existingGoal;
  final String defaultCategory;
  final String defaultCurrencyCode;
  final Future<void> Function(GoalItem goal, bool isNew) onSave;

  const _GoalFormModal({
    this.existingGoal,
    required this.defaultCategory,
    required this.defaultCurrencyCode,
    required this.onSave,
  });

  @override
  State<_GoalFormModal> createState() => _GoalFormModalState();
}

class _GoalFormModalState extends State<_GoalFormModal> {
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _initialCtrl = TextEditingController();
  final _customSubCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();

  late String _category;
  late String _subcategory;
  late String _goalCurrency;
  bool _isCustomSub = false;
  late String _selectedImage;
  late String _iconKey;

  @override
  void initState() {
    super.initState();
    final g = widget.existingGoal;
    if (g != null) {
      _titleCtrl.text = g.title;
      _priceCtrl.text = g.price.toString();
      _goalCurrency = kCurrencies.any((c) => c.code == g.currencyCode)
          ? g.currencyCode
          : widget.defaultCurrencyCode;
      _category = kCategories.containsKey(g.category) ? g.category : 'Tecnología';
      final subs = kCategories[_category]!.subcategories;
      if (subs.contains(g.subcategory)) {
        _subcategory = g.subcategory;
        _isCustomSub = false;
      } else {
        _subcategory = 'Otra...';
        _isCustomSub = true;
        _customSubCtrl.text = g.subcategory;
      }
      _selectedImage = g.image;
      _iconKey = g.iconKey;
      if (g.image.startsWith('http')) _urlCtrl.text = g.image;
    } else {
      _goalCurrency = widget.defaultCurrencyCode;
      _category = kCategories.containsKey(widget.defaultCategory)
          ? widget.defaultCategory
          : 'Tecnología';
      final cfg = kCategories[_category]!;
      _subcategory = cfg.subcategories.first;
      _iconKey = cfg.iconKey;
      _selectedImage = 'preset:${cfg.iconKey}';
    }
  }

  Future<void> _pickGalleryImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    setState(() {
      _urlCtrl.clear();
      _selectedImage = dataUrl;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subs = [...kCategories[_category]!.subcategories, 'Otra...'];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF18181B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.existingGoal == null ? 'Nuevo Objetivo' : 'Editar Objetivo',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: _GoalBannerVisual(
                          goal: GoalItem(
                            id: 'preview',
                            title: 'Preview',
                            category: _category,
                            subcategory: _subcategory,
                            currencyCode: _goalCurrency,
                            price: 100,
                            iconKey: _iconKey,
                            image: _selectedImage,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickGalleryImage,
                            icon: const Icon(Icons.photo_library_outlined, size: 17),
                            label: const Text('Elegir foto'),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _urlCtrl,
                            decoration: InputDecoration(
                              hintText: 'O pega URL de imagen (https://...)',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onChanged: (v) {
                              if (v.trim().startsWith('http')) {
                                setState(() => _selectedImage = v.trim());
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: kCategories.values.map((cfg) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _urlCtrl.clear();
                              _iconKey = cfg.iconKey;
                              _selectedImage = 'preset:${cfg.iconKey}';
                            });
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [cfg.color, cfg.secondaryColor]),
                              borderRadius: BorderRadius.circular(12),
                              border: _selectedImage == 'preset:${cfg.iconKey}'
                                  ? Border.all(color: Colors.white, width: 2)
                                  : null,
                            ),
                            child: Icon(cfg.icon, color: Colors.white, size: 20),
                          ),
                        ),
                      );
                    }).toList(),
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
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: 'Categoría *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: kCategories.keys
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    final cfg = kCategories[val]!;
                    setState(() {
                      _category = val;
                      _subcategory = cfg.subcategories.first;
                      _isCustomSub = false;
                      if (_selectedImage.startsWith('preset:')) {
                        _iconKey = cfg.iconKey;
                        _selectedImage = 'preset:${cfg.iconKey}';
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _subcategory,
                  decoration: InputDecoration(
                    labelText: 'Subcategoría *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: subs.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _subcategory = val;
                      _isCustomSub = val == 'Otra...';
                    });
                  },
                ),
                if (_isCustomSub) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customSubCtrl,
                    decoration: InputDecoration(
                      labelText: 'Escribe tu subcategoría',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _goalCurrency,
                  decoration: InputDecoration(
                    labelText: 'Moneda de esta meta *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: kCurrencies
                      .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _goalCurrency = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Precio / Meta Total ($_goalCurrency) *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                if (widget.existingGoal == null) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _initialCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Avance Inicial ($_goalCurrency, Opcional)',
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

                    final finalSub = _isCustomSub
                        ? (_customSubCtrl.text.trim().isEmpty ? 'General' : _customSubCtrl.text.trim())
                        : _subcategory;

                    if (widget.existingGoal != null) {
                      final g = widget.existingGoal!;
                      g.title = title;
                      g.category = _category;
                      g.subcategory = finalSub;
                      g.currencyCode = _goalCurrency;
                      g.price = price;
                      g.image = _selectedImage;
                      g.iconKey = _iconKey;
                      Navigator.pop(context);
                      await widget.onSave(g, false);
                    } else {
                      final initAmt = double.tryParse(_initialCtrl.text.replaceAll(',', '.')) ?? 0;
                      final nowStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
                      final created = GoalItem(
                        id: 'goal-${DateTime.now().millisecondsSinceEpoch}',
                        title: title,
                        category: _category,
                        subcategory: finalSub,
                        currencyCode: _goalCurrency,
                        price: price,
                        iconKey: _iconKey,
                        image: _selectedImage,
                        transactions: initAmt > 0
                            ? [
                                GoalTransaction(
                                  id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
                                  date: nowStr,
                                  amount: initAmt,
                                  note: 'Avance inicial',
                                )
                              ]
                            : [],
                      );
                      Navigator.pop(context);
                      await widget.onSave(created, true);
                    }
                  },
                  child: const Text('Guardar Objetivo', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// MODAL AÑADIR / EDITAR MOVIMIENTO
// ============================================================================
class _TransactionFormModal extends StatefulWidget {
  final GoalTransaction? existingTx;
  final String currencyCode;
  final Future<void> Function(GoalTransaction tx, bool isNew) onSave;

  const _TransactionFormModal({
    this.existingTx,
    required this.currencyCode,
    required this.onSave,
  });

  @override
  State<_TransactionFormModal> createState() => _TransactionFormModalState();
}

class _TransactionFormModalState extends State<_TransactionFormModal> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isAdd = true;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTx;
    if (tx != null) {
      _isAdd = tx.amount >= 0;
      _amountCtrl.text = tx.amount.abs().toString();
      _noteCtrl.text = tx.note;
      _selectedDate = DateTime.tryParse(tx.date) ?? DateTime.now();
    } else {
      _selectedDate = DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF18181B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existingTx == null ? 'Añadir Avance / Movimiento' : 'Editar Movimiento',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _isAdd ? const Color(0xFF059669) : Colors.grey.withValues(alpha: 0.2),
                        foregroundColor: _isAdd ? Colors.white : Colors.grey,
                      ),
                      onPressed: () => setState(() => _isAdd = true),
                      child: const Text('+ Aumentar', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: !_isAdd ? const Color(0xFFE11D48) : Colors.grey.withValues(alpha: 0.2),
                        foregroundColor: !_isAdd ? Colors.white : Colors.grey,
                      ),
                      onPressed: () => setState(() => _isAdd = false),
                      child: const Text('- Quitar', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Importe (${widget.currencyCode}) *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2050),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text('Fecha: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  labelText: 'Concepto / Nota (Opcional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final raw = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
                  if (raw <= 0) return;
                  final signed = _isAdd ? raw : -raw;
                  final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
                  final tx = GoalTransaction(
                    id: widget.existingTx?.id ?? 'tx-${DateTime.now().millisecondsSinceEpoch}',
                    date: dateStr,
                    amount: signed,
                    note: _noteCtrl.text.trim(),
                  );
                  Navigator.pop(context);
                  await widget.onSave(tx, widget.existingTx == null);
                },
                child: const Text('Guardar Movimiento', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PANTALLA DE BLOQUEO POR PIN + FACE ID / TOUCH ID / HUELLA ANDROID
// ============================================================================
class PinLockScreen extends StatefulWidget {
  final String expectedPin;
  final bool biometricEnabled;
  final VoidCallback onUnlocked;

  const PinLockScreen({
    super.key,
    required this.expectedPin,
    required this.biometricEnabled,
    required this.onUnlocked,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  String _buffer = '';
  bool _hasError = false;
  bool _canUseBiometrics = false;

  @override
  void initState() {
    super.initState();
    _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    if (!widget.biometricEnabled || kIsWeb) return;
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!mounted) return;
      setState(() => _canUseBiometrics = supported && canCheck);
      if (_canUseBiometrics) {
        await _authenticateWithBiometrics();
      }
    } catch (_) {}
  }

  Future<void> _authenticateWithBiometrics() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Desbloquea tus metas privadas con Face ID, Touch ID o huella',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      if (authenticated && mounted) {
        widget.onUnlocked();
      }
    } catch (_) {}
  }

  void _press(String d) {
    if (_buffer.length >= widget.expectedPin.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      _hasError = false;
      _buffer += d;
    });

    if (_buffer == widget.expectedPin) {
      widget.onUnlocked();
    } else if (_buffer.length >= widget.expectedPin.length) {
      setState(() => _hasError = true);
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted) {
          setState(() {
            _buffer = '';
            _hasError = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF2563EB)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.lock_rounded, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 16),
                const Text('Metas Personales', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  _hasError ? 'PIN incorrecto, inténtalo de nuevo' : 'Introduce tu PIN o usa biometría',
                  style: TextStyle(
                    fontSize: 13,
                    color: _hasError ? const Color(0xFFE11D48) : Colors.grey,
                    fontWeight: _hasError ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(widget.expectedPin.length, (i) {
                    final filled = i < _buffer.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _hasError
                            ? const Color(0xFFE11D48)
                            : (filled ? const Color(0xFF0EA5E9) : Colors.grey.withValues(alpha: 0.35)),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: 260,
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      ...['1', '2', '3', '4', '5', '6', '7', '8', '9'].map(
                        (n) => _PinKeyBtn(label: n, onTap: () => _press(n)),
                      ),
                      _canUseBiometrics
                          ? IconButton(
                              tooltip: 'Face ID / Huella',
                              onPressed: _authenticateWithBiometrics,
                              icon: const Icon(Icons.fingerprint_rounded,
                                  size: 30, color: Color(0xFF0EA5E9)),
                            )
                          : const SizedBox.shrink(),
                      _PinKeyBtn(label: '0', onTap: () => _press('0')),
                      IconButton(
                        onPressed: () {
                          if (_buffer.isNotEmpty) {
                            setState(() => _buffer = _buffer.substring(0, _buffer.length - 1));
                          }
                        },
                        icon: const Icon(Icons.backspace_outlined),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinKeyBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PinKeyBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFF1F5F9),
        foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 0,
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
    );
  }
}

// ============================================================================
// PANTALLA DE BIENVENIDA (ONBOARDING)
// ============================================================================
class OnboardingScreen extends StatefulWidget {
  final String initialCurrency;
  final Future<void> Function(String currencyCode, bool loadDemo) onCompleted;

  const OnboardingScreen({
    super.key,
    required this.initialCurrency,
    required this.onCompleted,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late String _currency;
  bool _loadDemo = true;

  @override
  void initState() {
    super.initState();
    _currency = widget.initialCurrency;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)]),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.track_changes_rounded, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 16),
                  const Text('Tus metas, bajo control',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  const Text(
                    'Organiza tus objetivos en múltiples monedas, con respaldo privado en Google Drive y sin cuentas ni servidores.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 13.5),
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: InputDecoration(
                      labelText: '1. Elige tu divisa principal',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    items: kCurrencies
                        .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _currency = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeChoiceCard(
                          title: 'Con metas de ejemplo',
                          subtitle: '3 objetivos listos para probar',
                          selected: _loadDemo,
                          onTap: () => setState(() => _loadDemo = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeChoiceCard(
                          title: 'Empezar desde cero',
                          subtitle: 'Lista vacía personalizada',
                          selected: !_loadDemo,
                          onTap: () => setState(() => _loadDemo = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => widget.onCompleted(_currency, _loadDemo),
                      child: const Text('Comenzar ahora', style: TextStyle(fontWeight: FontWeight.w800)),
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
}

class _ModeChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChoiceCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0EA5E9).withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? const Color(0xFF0EA5E9) : Colors.grey.withValues(alpha: 0.35),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// VISTA INTEGRADA DE CONFIGURACIÓN, DIVISAS ONLINE Y SEGURIDAD (PESTAÑA 1)
// ============================================================================
class _SettingsBodyView extends StatefulWidget {
  final String currencyCode;
  final bool hasPin;
  final bool biometricEnabled;
  final int autoLockSeconds;
  final String autoCloudProvider;
  final String? lastCloudSyncText;
  final String? ratesLastUpdatedText;
  final bool isUpdatingRates;
  final VoidCallback onRefreshRates;
  final ValueChanged<String> onChangeCurrency;
  final Future<void> Function(bool enabled) onToggleBiometric;
  final Future<void> Function(int seconds) onChangeAutoLock;
  final Future<void> Function(String provider) onSelectCloudProvider;
  final Future<void> Function() onRestoreFromCloud;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;
  final Future<void> Function(String pin) onSetPin;
  final Future<void> Function() onRemovePin;
  final VoidCallback onReopenOnboarding;
  final VoidCallback onResetAll;

  const _SettingsBodyView({
    required this.currencyCode,
    required this.hasPin,
    required this.biometricEnabled,
    required this.autoLockSeconds,
    required this.autoCloudProvider,
    required this.lastCloudSyncText,
    required this.ratesLastUpdatedText,
    required this.isUpdatingRates,
    required this.onRefreshRates,
    required this.onChangeCurrency,
    required this.onToggleBiometric,
    required this.onChangeAutoLock,
    required this.onSelectCloudProvider,
    required this.onRestoreFromCloud,
    required this.onExportJson,
    required this.onImportJson,
    required this.onSetPin,
    required this.onRemovePin,
    required this.onReopenOnboarding,
    required this.onResetAll,
  });

  @override
  State<_SettingsBodyView> createState() => _SettingsBodyViewState();
}

class _SettingsBodyViewState extends State<_SettingsBodyView> {
  late bool _bio;
  late String _provider;

  @override
  void initState() {
    super.initState();
    _bio = widget.biometricEnabled;
    _provider = widget.autoCloudProvider;
  }

  String _formatAutoLockLabel(int seconds) {
    if (seconds == -1) return 'Desactivado (solo al abrir o bloquear manualmente)';
    if (seconds == 0) return 'Al instante de salir de la app';
    if (seconds < 60) return 'Tras $seconds segundos de inactividad o segundo plano';
    final mins = seconds ~/ 60;
    return 'Tras $mins ${mins == 1 ? 'minuto' : 'minutos'} de inactividad o segundo plano';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topSafe = MediaQuery.of(context).padding.top;
    final cardColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    const presetValues = [0, 30, 60, 300, 900, -1];

    return SafeArea(
      top: false,
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, topSafe + 16, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.settings_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Configuración y Seguridad',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // BLOQUE 1: DIVISA PRINCIPAL Y TASAS ONLINE
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.currency_exchange_rounded, color: Color(0xFF10B981), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Divisa principal y conversión',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: widget.currencyCode,
                        decoration: InputDecoration(
                          labelText: 'Moneda de resumen global',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: kCurrencies
                            .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) widget.onChangeCurrency(v);
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.ratesLastUpdatedText != null
                                  ? 'Tasas online (20 divisas): ${widget.ratesLastUpdatedText}'
                                  : 'Tasas offline predeterminadas',
                              style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: widget.isUpdatingRates ? null : widget.onRefreshRates,
                            icon: widget.isUpdatingRates
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.sync_rounded, size: 17),
                            label: Text(widget.isUpdatingRates ? 'Actualizando...' : 'Actualizar tasas'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // BLOQUE 2: NUBE PRIVADA GOOGLE DRIVE
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.cloud_sync_rounded, color: Color(0xFF38BDF8), size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Copia automática en tu nube privada',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.lastCloudSyncText != null
                            ? 'Última sincronización: ${widget.lastCloudSyncText}'
                            : 'Guarda metas_personales_backup.json directamente en tu cuenta sin servidores externos.',
                        style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                      const SizedBox(height: 10),
                      ChoiceChip(
                        avatar: const Icon(Icons.add_to_drive_rounded, size: 16),
                        label: const Text('Google Drive'),
                        selected: _provider == 'gdrive',
                        onSelected: (_) async {
                          final next = _provider == 'gdrive' ? 'none' : 'gdrive';
                          await widget.onSelectCloudProvider(next);
                          if (mounted) setState(() => _provider = next);
                        },
                      ),
                      if (_provider != 'none') ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: widget.onRestoreFromCloud,
                          icon: const Icon(Icons.cloud_download_rounded, size: 17),
                          label: const Text('Restaurar copia desde la nube ahora'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // BLOQUE 3: PIN, BIOMETRÍA Y BLOQUEO AUTOMÁTICO
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Bloqueo privado por PIN',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          Chip(
                            label: Text(widget.hasPin ? 'Activo' : 'Desactivado',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      if (widget.hasPin) ...[
                        if (!kIsWeb) ...[
                          const SizedBox(height: 6),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('Face ID / Touch ID / Huella',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            value: _bio,
                            onChanged: (v) async {
                              setState(() => _bio = v);
                              await widget.onToggleBiometric(v);
                            },
                          ),
                        ],
                        const Divider(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(Icons.timer_outlined, color: Color(0xFF38BDF8)),
                          title: const Text(
                            'Bloqueo automático',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            _formatAutoLockLabel(widget.autoLockSeconds),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: DropdownButton<int>(
                            value: presetValues.contains(widget.autoLockSeconds)
                                ? widget.autoLockSeconds
                                : -2,
                            underline: const SizedBox(),
                            items: [
                              const DropdownMenuItem(value: 0, child: Text('Inmediato')),
                              const DropdownMenuItem(value: 30, child: Text('30 seg')),
                              const DropdownMenuItem(value: 60, child: Text('1 min')),
                              const DropdownMenuItem(value: 300, child: Text('5 min')),
                              const DropdownMenuItem(value: 900, child: Text('15 min')),
                              const DropdownMenuItem(value: -1, child: Text('Nunca')),
                              DropdownMenuItem(
                                value: -2,
                                child: Text(
                                  !presetValues.contains(widget.autoLockSeconds)
                                      ? '${widget.autoLockSeconds ~/ 60} min'
                                      : 'Personalizado...',
                                ),
                              ),
                            ],
                            onChanged: (val) async {
                              if (val == null) return;
                              if (val == -2) {
                                final controller = TextEditingController();
                                final customMins = await showDialog<int>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Intervalo personalizado'),
                                    content: TextField(
                                      controller: controller,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Minutos de espera',
                                        hintText: 'Ej. 3',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Cancelar'),
                                      ),
                                      FilledButton(
                                        onPressed: () {
                                          final parsed = int.tryParse(controller.text.trim());
                                          if (parsed != null && parsed > 0) {
                                            Navigator.pop(ctx, parsed * 60);
                                          }
                                        },
                                        child: const Text('Guardar'),
                                      ),
                                    ],
                                  ),
                                );
                                if (customMins != null) {
                                  await widget.onChangeAutoLock(customMins);
                                }
                              } else {
                                await widget.onChangeAutoLock(val);
                              }
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () async {
                                final p1 = TextEditingController();
                                final p2 = TextEditingController();
                                final saved = await showDialog<String>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Configurar PIN (4-6 números)'),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextField(
                                          controller: p1,
                                          keyboardType: TextInputType.number,
                                          obscureText: true,
                                          maxLength: 6,
                                          decoration: const InputDecoration(labelText: 'Nuevo PIN'),
                                        ),
                                        TextField(
                                          controller: p2,
                                          keyboardType: TextInputType.number,
                                          obscureText: true,
                                          maxLength: 6,
                                          decoration: const InputDecoration(labelText: 'Confirmar PIN'),
                                        ),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Cancelar')),
                                      FilledButton(
                                        onPressed: () {
                                          final v1 = p1.text.trim();
                                          if (RegExp(r'^\d{4,6}$').hasMatch(v1) && v1 == p2.text.trim()) {
                                            Navigator.pop(ctx, v1);
                                          }
                                        },
                                        child: const Text('Guardar'),
                                      ),
                                    ],
                                  ),
                                );
                                if (saved != null) {
                                  await widget.onSetPin(saved);
                                }
                              },
                              child: Text(widget.hasPin ? 'Cambiar PIN' : 'Configurar PIN'),
                            ),
                          ),
                          if (widget.hasPin) ...[
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: widget.onRemovePin,
                              child: const Text('Quitar PIN'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // BLOQUE 4: RESPALDO JSON MANUAL
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0284C7),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: widget.onExportJson,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Exportar JSON'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: widget.onImportJson,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Restaurar JSON'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: widget.onReopenOnboarding,
                  child: const Text('Volver a ver pantalla de bienvenida'),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFFE11D48)),
                  onPressed: widget.onResetAll,
                  child: const Text('Borrar datos y reiniciar app'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, this.iconColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF18181B).withValues(alpha: 0.72)
              : const Color(0xFFF1F5F9).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0)),
        ),
        child: Icon(
          icon,
          size: 19,
          color: iconColor ?? (isDark ? const Color(0xFFD4D4D8) : const Color(0xFF334155)),
        ),
      ),
    );
  }
}

class _ConfettiParticle {
  final double xRatio;
  final double driftX;
  final double speed;
  final double rotation;
  final double size;
  final Color color;

  _ConfettiParticle({
    required this.xRatio,
    required this.driftX,
    required this.speed,
    required this.rotation,
    required this.size,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t = (progress * p.speed).clamp(0.0, 1.0);
      final x = p.xRatio * size.width + p.driftX * t;
      final y = -20 + (size.height + 60) * t;
      final opacity = t > 0.8 ? (1.0 - (t - 0.8) / 0.2).clamp(0.0, 1.0) : 1.0;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation * t);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 1.4),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}