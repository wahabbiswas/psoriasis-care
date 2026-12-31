import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/medication.dart';
import '../models/personal_note.dart';
import '../models/prescription.dart';
import '../models/progress_photo.dart';
import '../models/symptom_entry.dart';
import '../models/trigger_entry.dart';
import 'database_helper.dart';
import 'notification_service.dart';
import 'settings_service.dart';

class DriveBackupException implements Exception {
  final String message;
  const DriveBackupException(this.message);

  @override
  String toString() => message;
}

class RemoteBackupMeta {
  final String fileId;
  final DateTime? modifiedTime;
  final int sizeBytes;

  const RemoteBackupMeta({
    required this.fileId,
    required this.modifiedTime,
    required this.sizeBytes,
  });
}

class RemoteBackupPreview {
  final String fileId;
  final DateTime? modifiedTime;
  final DateTime? createdAt;
  final int sizeBytes;
  final int symptomsCount;
  final int triggersCount;
  final int medicationsCount;
  final int photosCount;
  final int prescriptionsCount;
  final int personalNotesCount;
  final List<int> zipBytes;

  const RemoteBackupPreview({
    required this.fileId,
    required this.modifiedTime,
    required this.createdAt,
    required this.sizeBytes,
    required this.symptomsCount,
    required this.triggersCount,
    required this.medicationsCount,
    required this.photosCount,
    required this.prescriptionsCount,
    this.personalNotesCount = 0,
    required this.zipBytes,
  });

  DateTime? get displayTime => createdAt ?? modifiedTime;

  int get totalItems =>
      symptomsCount +
      triggersCount +
      medicationsCount +
      photosCount +
      prescriptionsCount +
      personalNotesCount;
}

class BackupSummary {
  final DateTime timestamp;
  final int sizeBytes;
  final int symptomsCount;
  final int triggersCount;
  final int medicationsCount;
  final int photosCount;
  final int prescriptionsCount;
  final int personalNotesCount;
  final int skippedImages;

  const BackupSummary({
    required this.timestamp,
    required this.sizeBytes,
    required this.symptomsCount,
    required this.triggersCount,
    required this.medicationsCount,
    required this.photosCount,
    required this.prescriptionsCount,
    this.personalNotesCount = 0,
    this.skippedImages = 0,
  });
}

class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}

/// Top-level helper for isolate-safe JPEG compression.
Uint8List _compressImageBytes(Uint8List rawBytes) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) {
    return rawBytes;
  }
  final oriented = img.bakeOrientation(decoded);
  final resized = oriented.width > 1280
      ? img.copyResize(oriented, width: 1280)
      : oriented;
  return Uint8List.fromList(img.encodeJpg(resized, quality: 72));
}

class GoogleDriveBackupService {
  static final GoogleDriveBackupService instance =
      GoogleDriveBackupService._internal();
  GoogleDriveBackupService._internal();

  static const String _backupFileName = 'psoriasis_care_backup.zip';
  static const int _backupSchemaVersion = 2;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const [drive.DriveApi.driveAppdataScope],
  );

  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  bool get isSignedIn =>
      _googleSignIn.currentUser != null ||
      SettingsService.instance.googleEmail.isNotEmpty;

  String get displayName {
    final live = _googleSignIn.currentUser?.displayName?.trim() ?? '';
    if (live.isNotEmpty) return live;
    return SettingsService.instance.googleDisplayName;
  }

  String get email {
    final live = _googleSignIn.currentUser?.email.trim() ?? '';
    if (live.isNotEmpty) return live;
    return SettingsService.instance.googleEmail;
  }

  Future<GoogleSignInAccount?> trySilentSignIn() async {
    try {
      final account = await _googleSignIn.signInSilently();
      if (account != null) {
        await SettingsService.instance.setGoogleAccount(
          email: account.email,
          displayName: account.displayName ?? '',
        );
      }
      return account;
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return null;
      }
      await SettingsService.instance.setGoogleAccount(
        email: account.email,
        displayName: account.displayName ?? '',
      );
      return account;
    } catch (e) {
      throw DriveBackupException(
        'Gmail লগইন করা যায়নি। ইন্টারনেট সংযোগ ও Google OAuth কনফিগারেশন পরীক্ষা করুন। ($e)',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Clear cached local account info even if sign-out fails offline.
    }
    await SettingsService.instance.clearGoogleAccount();
  }

  Future<GoogleSignInAccount> _requireAccount() async {
    final existing =
        _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
    if (existing != null) {
      await SettingsService.instance.setGoogleAccount(
        email: existing.email,
        displayName: existing.displayName ?? '',
      );
      return existing;
    }

    final signedIn = await signIn();
    if (signedIn == null) {
      throw const DriveBackupException('Gmail লগইন বাতিল করা হয়েছে।');
    }
    return signedIn;
  }

  Future<RemoteBackupMeta?> _findRemoteBackup(drive.DriveApi driveApi) async {
    final list = await driveApi.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      $fields: 'files(id, name, modifiedTime, size)',
      pageSize: 5,
    );
    final files = list.files;
    if (files == null || files.isEmpty) return null;
    final first = files.first;
    final id = first.id;
    if (id == null || id.isEmpty) return null;
    final parsedSize = int.tryParse(first.size ?? '') ?? 0;
    return RemoteBackupMeta(
      fileId: id,
      modifiedTime: first.modifiedTime?.toLocal(),
      sizeBytes: parsedSize,
    );
  }

  Future<RemoteBackupMeta?> fetchRemoteBackupInfo() async {
    final account = await _requireAccount();
    final headers = await account.authHeaders;
    final client = _GoogleAuthClient(headers);
    try {
      final driveApi = drive.DriveApi(client);
      return await _findRemoteBackup(driveApi);
    } on DriveBackupException {
      rethrow;
    } on drive.DetailedApiRequestError catch (e) {
      throw DriveBackupException('Drive ${e.status}: ${e.message}');
    } catch (e) {
      final msg = e.toString();
      final shortMsg = msg.length > 160 ? msg.substring(0, 160) : msg;
      throw DriveBackupException('চেক ত্রুটি: $shortMsg');
    } finally {
      client.close();
    }
  }

  Future<RemoteBackupPreview?> fetchRemoteBackupPreview() async {
    final account = await _requireAccount();
    final headers = await account.authHeaders;
    final client = _GoogleAuthClient(headers);
    try {
      final driveApi = drive.DriveApi(client);
      final remote = await _findRemoteBackup(driveApi);
      if (remote == null) return null;

      final response = await driveApi.files.get(
        remote.fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );
      if (response is! drive.Media) {
        throw const DriveBackupException('ব্যাকআপ ফাইল ডাউনলোড করা যায়নি।');
      }

      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        builder.add(chunk);
      }
      final zipBytes = builder.takeBytes();

      final archive = ZipDecoder().decodeBytes(zipBytes);
      ArchiveFile? backupJsonFile;
      for (final f in archive.files) {
        if (f.isFile && f.name.replaceAll('\\', '/') == 'backup.json') {
          backupJsonFile = f;
          break;
        }
      }
      if (backupJsonFile == null) {
        throw const DriveBackupException(
          'ব্যাকআপ ফাইলটি অসম্পূর্ণ বা সঠিক ফরম্যাটে নেই (backup.json পাওয়া যায়নি)।',
        );
      }

      final decoded = jsonDecode(
        utf8.decode(backupJsonFile.content as List<int>),
      ) as Map<String, dynamic>;

      int countList(String key) {
        final raw = decoded[key];
        return raw is List ? raw.length : 0;
      }

      final rawCreatedAt = (decoded['created_at'] ?? '').toString();
      final createdAt = DateTime.tryParse(rawCreatedAt);

      return RemoteBackupPreview(
        fileId: remote.fileId,
        modifiedTime: remote.modifiedTime,
        createdAt: createdAt,
        sizeBytes: zipBytes.isNotEmpty ? zipBytes.length : remote.sizeBytes,
        symptomsCount: countList('symptoms'),
        triggersCount: countList('triggers'),
        medicationsCount: countList('medications'),
        photosCount: countList('photos'),
        prescriptionsCount: countList('prescriptions'),
        personalNotesCount: countList('personal_notes'),
        zipBytes: zipBytes,
      );
    } on DriveBackupException {
      rethrow;
    } on drive.DetailedApiRequestError catch (e) {
      throw DriveBackupException('Drive ${e.status}: ${e.message}');
    } catch (e) {
      final msg = e.toString();
      final shortMsg = msg.length > 160 ? msg.substring(0, 160) : msg;
      throw DriveBackupException('ব্যাকআপ যাচাই ত্রুটি: $shortMsg');
    } finally {
      client.close();
    }
  }

  Future<BackupSummary> backupNow() async {
    final account = await _requireAccount();
    final db = DatabaseHelper.instance;

    final symptoms = await db.getSymptoms();
    final triggers = await db.getTriggers();
    final medications = await db.getMedications();
    final photos = await db.getPhotos();
    final prescriptions = await db.getPrescriptions();
    final personalNotes = await db.getPersonalNotes();
    final profile = SettingsService.instance.exportProfileMap();

    final archive = Archive();
    final now = DateTime.now();
    int skippedImages = 0;

    final serializedPhotos = <Map<String, dynamic>>[];
    for (int i = 0; i < photos.length; i++) {
      final photo = photos[i];
      final map = photo.toMap()..remove('id');
      final file = File(photo.imagePath);
      if (await file.exists()) {
        try {
          final rawBytes = await file.readAsBytes();
          final compressed = await compute(_compressImageBytes, rawBytes);
          final safeBase = p.basenameWithoutExtension(photo.imagePath);
          final archiveName = 'images/photos/${i}_$safeBase.jpg';
          archive.addFile(
            ArchiveFile(archiveName, compressed.length, compressed),
          );
          map['archive_path'] = archiveName;
        } catch (_) {
          skippedImages++;
          map['archive_path'] = '';
        }
      } else {
        skippedImages++;
        map['archive_path'] = '';
      }
      map['image_path'] = '';
      serializedPhotos.add(map);
    }

    final serializedPrescriptions = <Map<String, dynamic>>[];
    for (int i = 0; i < prescriptions.length; i++) {
      final rx = prescriptions[i];
      final map = rx.toMap()..remove('id');
      final file = File(rx.imagePath);
      if (await file.exists()) {
        try {
          final rawBytes = await file.readAsBytes();
          final compressed = await compute(_compressImageBytes, rawBytes);
          final safeBase = p.basenameWithoutExtension(rx.imagePath);
          final archiveName = 'images/prescriptions/${i}_$safeBase.jpg';
          archive.addFile(
            ArchiveFile(archiveName, compressed.length, compressed),
          );
          map['archive_path'] = archiveName;
        } catch (_) {
          skippedImages++;
          map['archive_path'] = '';
        }
      } else {
        skippedImages++;
        map['archive_path'] = '';
      }
      map['image_path'] = '';
      serializedPrescriptions.add(map);
    }

    final payload = <String, dynamic>{
      'schema_version': _backupSchemaVersion,
      'created_at': now.toIso8601String(),
      'profile': profile,
      'symptoms': symptoms.map((e) => e.toMap()..remove('id')).toList(),
      'triggers': triggers.map((e) => e.toMap()..remove('id')).toList(),
      'medications': medications.map((e) => e.toMap()..remove('id')).toList(),
      'photos': serializedPhotos,
      'prescriptions': serializedPrescriptions,
      'personal_notes':
          personalNotes.map((e) => e.toMap()..remove('id')).toList(),
    };

    final jsonBytes = utf8.encode(jsonEncode(payload));
    archive.addFile(ArchiveFile('backup.json', jsonBytes.length, jsonBytes));

    final zipBytes = ZipEncoder().encode(archive);
    if (zipBytes == null) {
      throw const DriveBackupException('ব্যাকআপ আর্কাইভ তৈরি করা যায়নি।');
    }

    final headers = await account.authHeaders;
    final client = _GoogleAuthClient(headers);
    try {
      final driveApi = drive.DriveApi(client);
      final existing = await _findRemoteBackup(driveApi);
      final media = drive.Media(
        Stream<List<int>>.value(zipBytes),
        zipBytes.length,
        contentType: 'application/zip',
      );

      if (existing != null) {
        final updateMeta = drive.File()..name = _backupFileName;
        await driveApi.files.update(
          updateMeta,
          existing.fileId,
          uploadMedia: media,
        );
      } else {
        final createMeta = drive.File()
          ..name = _backupFileName
          ..parents = ['appDataFolder'];
        await driveApi.files.create(
          createMeta,
          uploadMedia: media,
        );
      }
    } on DriveBackupException {
      rethrow;
    } catch (e) {
      throw DriveBackupException(
        'Google Drive-এ ব্যাকআপ আপলোড ব্যর্থ হয়েছে। ($e)',
      );
    } finally {
      client.close();
    }

    await SettingsService.instance.setLastBackupMeta(
      timestamp: now,
      sizeBytes: zipBytes.length,
    );

    if (SettingsService.instance.backupReminderEnabled) {
      try {
        await NotificationService.instance.scheduleBackupReminder();
      } catch (_) {
        // Keep backup successful even if notification rescheduling fails.
      }
    }

    return BackupSummary(
      timestamp: now,
      sizeBytes: zipBytes.length,
      symptomsCount: symptoms.length,
      triggersCount: triggers.length,
      medicationsCount: medications.length,
      photosCount: photos.length,
      prescriptionsCount: prescriptions.length,
      personalNotesCount: personalNotes.length,
      skippedImages: skippedImages,
    );
  }

  Future<BackupSummary> restoreFromCloud({
    List<int>? preloadedZipBytes,
    DateTime? preloadedModifiedTime,
  }) async {
    List<int> zipBytes;
    DateTime? remoteTime = preloadedModifiedTime;
    if (preloadedZipBytes != null) {
      zipBytes = preloadedZipBytes;
    } else {
      final account = await _requireAccount();
      final headers = await account.authHeaders;
      final client = _GoogleAuthClient(headers);
      try {
        final driveApi = drive.DriveApi(client);
        final remote = await _findRemoteBackup(driveApi);
        if (remote == null) {
          throw const DriveBackupException(
            'আপনার Google Drive-এ এখনো কোনো ব্যাকআপ পাওয়া যায়নি।',
          );
        }
        remoteTime = remote.modifiedTime;

        final response = await driveApi.files.get(
          remote.fileId,
          downloadOptions: drive.DownloadOptions.fullMedia,
        );
        if (response is! drive.Media) {
          throw const DriveBackupException('ব্যাকআপ ফাইল ডাউনলোড করা যায়নি।');
        }

        final builder = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          builder.add(chunk);
        }
        zipBytes = builder.takeBytes();
      } on DriveBackupException {
        rethrow;
      } catch (e) {
        throw DriveBackupException(
          'ক্লাউড থেকে ব্যাকআপ ডাউনলোড ব্যর্থ হয়েছে। ($e)',
        );
      } finally {
        client.close();
      }
    }

    final archive = ZipDecoder().decodeBytes(zipBytes);
    final filesByPath = <String, ArchiveFile>{};
    for (final f in archive.files) {
      if (f.isFile) {
        filesByPath[f.name.replaceAll('\\', '/')] = f;
      }
    }

    final backupJsonFile = filesByPath['backup.json'];
    if (backupJsonFile == null) {
      throw const DriveBackupException(
        'ব্যাকআপ ফাইলটি অসম্পূর্ণ বা সঠিক ফরম্যাটে নেই (backup.json পাওয়া যায়নি)।',
      );
    }

    final decoded = jsonDecode(
      utf8.decode(backupJsonFile.content as List<int>),
    ) as Map<String, dynamic>;

    final appDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(appDir.path, 'progress_photos'));
    final rxDir = Directory(p.join(appDir.path, 'prescriptions'));
    if (!await photosDir.exists()) await photosDir.create(recursive: true);
    if (!await rxDir.exists()) await rxDir.create(recursive: true);

    Future<String> extractImage(String archivePath, Directory targetDir) async {
      final cleaned = archivePath.replaceAll('\\', '/').trim();
      if (cleaned.isEmpty) return '';
      final af = filesByPath[cleaned];
      if (af == null) return '';
      final safeName = p.basename(cleaned);
      final destPath = p.join(targetDir.path, safeName);
      final bytes = af.content as List<int>;
      await File(destPath).writeAsBytes(bytes, flush: true);
      return destPath;
    }

    final symptomsList = ((decoded['symptoms'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SymptomEntry.fromMap)
        .toList();

    final triggersList = ((decoded['triggers'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(TriggerEntry.fromMap)
        .toList();

    final medicationsList = ((decoded['medications'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Medication.fromMap)
        .toList();

    int skippedImages = 0;

    final photosList = <ProgressPhoto>[];
    for (final raw in ((decoded['photos'] as List<dynamic>?) ?? [])) {
      if (raw is! Map<String, dynamic>) continue;
      final archivePath = (raw['archive_path'] ?? '').toString();
      final extracted = await extractImage(archivePath, photosDir);
      if (archivePath.isNotEmpty && extracted.isEmpty) skippedImages++;
      final copy = Map<String, dynamic>.from(raw)..['image_path'] = extracted;
      photosList.add(ProgressPhoto.fromMap(copy));
    }

    final prescriptionsList = <Prescription>[];
    for (final raw in ((decoded['prescriptions'] as List<dynamic>?) ?? [])) {
      if (raw is! Map<String, dynamic>) continue;
      final archivePath = (raw['archive_path'] ?? '').toString();
      final extracted = await extractImage(archivePath, rxDir);
      if (archivePath.isNotEmpty && extracted.isEmpty) skippedImages++;
      final copy = Map<String, dynamic>.from(raw)..['image_path'] = extracted;
      prescriptionsList.add(Prescription.fromMap(copy));
    }

    final personalNotesList =
        ((decoded['personal_notes'] as List<dynamic>?) ?? [])
            .whereType<Map<String, dynamic>>()
            .map(PersonalNote.fromMap)
            .toList();

    await DatabaseHelper.instance.replaceAllFromBackup(
      symptoms: symptomsList,
      photos: photosList,
      triggers: triggersList,
      medications: medicationsList,
      prescriptions: prescriptionsList,
      personalNotes: personalNotesList,
    );

    final profileRaw = decoded['profile'];
    if (profileRaw is Map<String, dynamic>) {
      await SettingsService.instance.applyProfileMap(profileRaw);
    }

    // Reschedule offline notifications based on restored medications & toggle.
    final restoredMeds = await DatabaseHelper.instance.getMedications();
    try {
      await NotificationService.instance.rescheduleAll(restoredMeds);
    } catch (_) {
      // Keep restore successful even if notification permissions aren't granted yet.
    }

    final rawCreatedAt = (decoded['created_at'] ?? '').toString();
    final createdAt =
        DateTime.tryParse(rawCreatedAt) ?? remoteTime ?? DateTime.now();

    await SettingsService.instance.setLastBackupMeta(
      timestamp: createdAt,
      sizeBytes: zipBytes.length,
    );

    return BackupSummary(
      timestamp: createdAt,
      sizeBytes: zipBytes.length,
      symptomsCount: symptomsList.length,
      triggersCount: triggersList.length,
      medicationsCount: medicationsList.length,
      photosCount: photosList.length,
      prescriptionsCount: prescriptionsList.length,
      personalNotesCount: personalNotesList.length,
      skippedImages: skippedImages,
    );
  }
}
