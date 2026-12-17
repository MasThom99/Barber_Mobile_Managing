import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../utils/wib_formatter.dart';

/// Database 3 (Lokal): SQLite (sqflite) untuk Mobile (Android/iOS) + Fallback JSON pada Web
/// Menyimpan:
/// 1. cached_services & cached_customers (Cache katalog POS cepat & offline-resilient)
/// 2. pos_cart_drafts (Draft keranjang POS sementara)
/// 3. generated_pdfs (Arsip laporan PDF AI untuk akses offline)
class LocalDbHelper {
  static const String _dbName = 'barber_manage_local.db';
  static const int _dbVersion = 2;

  static const String _webServicesKey = 'bm_local_cached_services';
  static const String _webCustomersKey = 'bm_local_cached_customers';
  static const String _webDraftKey = 'bm_local_pos_cart_draft';
  static const String _webPdfsKey = 'bm_local_generated_pdfs';
  static const String _webFaceAiKey = 'bm_local_face_ai_cache';

  final SharedPreferences prefs;
  Database? _db;

  LocalDbHelper(this.prefs);

  Future<Database?> _getDatabase() async {
    if (kIsWeb) return null;
    if (_db != null) return _db!;

    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cached_services (
            id_layanan INTEGER PRIMARY KEY,
            nama TEXT NOT NULL,
            kategori TEXT NOT NULL,
            harga REAL NOT NULL,
            stok INTEGER,
            synced_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE cached_customers (
            id_pelanggan INTEGER PRIMARY KEY,
            nama TEXT NOT NULL,
            no_hp TEXT NOT NULL,
            tier TEXT NOT NULL,
            stamps INTEGER NOT NULL DEFAULT 0,
            preferensi_model TEXT,
            alergi TEXT,
            synced_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE pos_cart_drafts (
            draft_id INTEGER PRIMARY KEY,
            id_pelanggan INTEGER,
            id_kapster INTEGER,
            items_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE generated_pdfs (
            pdf_id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            filename TEXT NOT NULL,
            file_path TEXT NOT NULL,
            period_label TEXT NOT NULL,
            report_type TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE face_ai_cache (
            cache_id INTEGER PRIMARY KEY,
            face_shape TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS face_ai_cache (
              cache_id INTEGER PRIMARY KEY,
              face_shape TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        }
      },
    );
    return _db!;
  }

  // ---------------- CACHE SERVICES & CUSTOMERS ----------------

  Future<void> cacheServices(List<Map<String, dynamic>> services) async {
    final now = WibFormatter.wibNowDateTime();
    if (kIsWeb) {
      await prefs.setString(_webServicesKey, jsonEncode(services));
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    final batch = db.batch();
    batch.delete('cached_services');
    for (final s in services) {
      batch.insert('cached_services', {
        'id_layanan': s['id_layanan'],
        'nama': s['nama'],
        'kategori': s['kategori'],
        'harga': (s['harga'] as num).toDouble(),
        'stok': s['stok'],
        'synced_at': now,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getCachedServices() async {
    if (kIsWeb) {
      final raw = prefs.getString(_webServicesKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    }
    final db = await _getDatabase();
    if (db == null) return [];
    return db.query('cached_services', orderBy: 'kategori ASC, nama ASC');
  }

  Future<void> cacheCustomers(List<Map<String, dynamic>> customers) async {
    final now = WibFormatter.wibNowDateTime();
    if (kIsWeb) {
      await prefs.setString(_webCustomersKey, jsonEncode(customers));
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    final batch = db.batch();
    batch.delete('cached_customers');
    for (final c in customers) {
      batch.insert('cached_customers', {
        'id_pelanggan': c['id_pelanggan'],
        'nama': c['nama'],
        'no_hp': c['no_hp'],
        'tier': c['tier'] ?? 'Reguler',
        'stamps': c['stamps'] ?? 0,
        'preferensi_model': c['preferensi_model'],
        'alergi': c['alergi'],
        'synced_at': now,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getCachedCustomers() async {
    if (kIsWeb) {
      final raw = prefs.getString(_webCustomersKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    }
    final db = await _getDatabase();
    if (db == null) return [];
    return db.query('cached_customers', orderBy: 'nama ASC');
  }

  // ---------------- POS CART DRAFTS ----------------

  Future<void> saveCartDraft({
    int? idPelanggan,
    int? idKapster,
    required List<Map<String, dynamic>> items,
  }) async {
    final now = WibFormatter.wibNowDateTime();
    final draft = {
      'draft_id': 1,
      'id_pelanggan': idPelanggan,
      'id_kapster': idKapster,
      'items_json': jsonEncode(items),
      'updated_at': now,
    };
    if (kIsWeb) {
      await prefs.setString(_webDraftKey, jsonEncode(draft));
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    await db.insert(
      'pos_cart_drafts',
      draft,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> loadCartDraft() async {
    if (kIsWeb) {
      final raw = prefs.getString(_webDraftKey);
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    }
    final db = await _getDatabase();
    if (db == null) return null;
    final rows = await db.query('pos_cart_drafts', where: 'draft_id = 1');
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> clearCartDraft() async {
    if (kIsWeb) {
      await prefs.remove(_webDraftKey);
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    await db.delete('pos_cart_drafts');
  }

  // ---------------- GENERATED PDFs ARCHIVE (OFFLINE) ----------------

  Future<int> saveGeneratedPdf({
    required String title,
    required String filename,
    required String filePath,
    required String periodLabel,
    required String reportType,
    required Map<String, dynamic> payload,
  }) async {
    final now = WibFormatter.wibNowDateTime();
    if (kIsWeb) {
      final existing = await listGeneratedPdfs();
      final nextId = DateTime.now().millisecondsSinceEpoch;
      final item = {
        'pdf_id': nextId,
        'title': title,
        'filename': filename,
        'file_path': filePath,
        'period_label': periodLabel,
        'report_type': reportType,
        'payload_json': jsonEncode(payload),
        'created_at': now,
      };
      existing.insert(0, item);
      await prefs.setString(_webPdfsKey, jsonEncode(existing));
      return nextId;
    }

    final db = await _getDatabase();
    if (db == null) return 0;
    return db.insert('generated_pdfs', {
      'title': title,
      'filename': filename,
      'file_path': filePath,
      'period_label': periodLabel,
      'report_type': reportType,
      'payload_json': jsonEncode(payload),
      'created_at': now,
    });
  }

  Future<List<Map<String, dynamic>>> listGeneratedPdfs() async {
    if (kIsWeb) {
      final raw = prefs.getString(_webPdfsKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    }
    final db = await _getDatabase();
    if (db == null) return [];
    return db.query('generated_pdfs', orderBy: 'pdf_id DESC');
  }

  Future<void> deleteGeneratedPdf(int pdfId) async {
    if (kIsWeb) {
      final list = await listGeneratedPdfs();
      list.removeWhere((e) => e['pdf_id'] == pdfId);
      await prefs.setString(_webPdfsKey, jsonEncode(list));
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    await db.delete('generated_pdfs', where: 'pdf_id = ?', whereArgs: [pdfId]);
  }

  // ---------------- FACE AI OFFLINE CACHE ----------------

  Future<void> saveFaceAiCache(Map<String, dynamic> analysisJson) async {
    final now = WibFormatter.wibNowDateTime();
    if (kIsWeb) {
      await prefs.setString(_webFaceAiKey, jsonEncode(analysisJson));
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    await db.insert(
      'face_ai_cache',
      {
        'cache_id': 1,
        'face_shape': (analysisJson['face_shape'] ?? 'Oval').toString(),
        'payload_json': jsonEncode(analysisJson),
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> loadFaceAiCache() async {
    if (kIsWeb) {
      final raw = prefs.getString(_webFaceAiKey);
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    }
    final db = await _getDatabase();
    if (db == null) return null;
    final rows = await db.query('face_ai_cache', where: 'cache_id = 1');
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['payload_json'].toString()) as Map<String, dynamic>;
  }

  /// Bersihkan seluruh cache lokal saat logout / ganti outlet agar data antar tenant tidak bocor
  Future<void> clearAllTenantData() async {
    if (kIsWeb) {
      await prefs.remove(_webServicesKey);
      await prefs.remove(_webCustomersKey);
      await prefs.remove(_webDraftKey);
      await prefs.remove(_webPdfsKey);
      await prefs.remove(_webFaceAiKey);
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    final batch = db.batch();
    batch.delete('cached_services');
    batch.delete('cached_customers');
    batch.delete('pos_cart_drafts');
    batch.delete('generated_pdfs');
    batch.delete('face_ai_cache');
    await batch.commit(noResult: true);
  }
}
