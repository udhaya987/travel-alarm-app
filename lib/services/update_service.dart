import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/update_manifest.dart';

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.appName,
    required this.version,
    required this.buildNumber,
  });

  final String appName;
  final String version;
  final int buildNumber;
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.installed,
    required this.updateAvailable,
    required this.isMandatory,
    this.manifest,
    this.errorMessage,
  });

  final InstalledAppInfo installed;
  final bool updateAvailable;
  final bool isMandatory;
  final UpdateManifest? manifest;
  final String? errorMessage;
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<InstalledAppInfo> getInstalledAppInfo() async {
    final info = await PackageInfo.fromPlatform();
    return InstalledAppInfo(
      appName: info.appName.isEmpty ? 'DestAlert' : info.appName,
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 1,
    );
  }

  Future<UpdateCheckResult> checkForUpdates(String manifestUrl) async {
    final installed = await getInstalledAppInfo();
    final uri = Uri.tryParse(manifestUrl.trim());
    if (uri == null || uri.scheme != 'https') {
      return UpdateCheckResult(
        installed: installed,
        updateAvailable: false,
        isMandatory: false,
        errorMessage: 'Update endpoint must be a valid HTTPS URL.',
      );
    }

    try {
      final response = await _client
          .get(uri, headers: {'User-Agent': 'TravelAlarmApp/${installed.version}'})
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        return UpdateCheckResult(
          installed: installed,
          updateAvailable: false,
          isMandatory: false,
          errorMessage: 'Update server (${uri.host}) returned HTTP ${response.statusCode}.',
        );
      }
      final manifest = UpdateManifest.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );

      final newer = isNewerVersion(
        installedVersion: installed.version,
        installedBuild: installed.buildNumber,
        latestVersion: manifest.latestVersion,
        latestBuild: manifest.buildNumber,
      );

      final belowMin = compareSemVer(installed.version, manifest.minimumSupportedVersion) < 0;
      return UpdateCheckResult(
        installed: installed,
        updateAvailable: newer,
        isMandatory: newer && (manifest.forceUpdate || belowMin),
        manifest: manifest,
      );
    } catch (e) {
      return UpdateCheckResult(
        installed: installed,
        updateAvailable: false,
        isMandatory: false,
        errorMessage: 'Unable to reach ${uri.host}: $e',
      );
    }
  }

  Future<String?> downloadAndInstallApk({
    required UpdateManifest manifest,
    required void Function(double progress) onProgress,
  }) async {
    final uri = Uri.tryParse(manifest.downloadUrl);
    if (uri == null || uri.scheme != 'https') {
      return 'Invalid HTTPS download URL in update manifest.';
    }

    try {
      final request = http.Request('GET', uri);
      final response = await _client.send(request).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        return 'Download failed (HTTP ${response.statusCode}).';
      }

      final totalBytes = response.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final apkFile = File('${dir.path}/travel_alarm_update_${manifest.latestVersion}.apk');
      final sink = apkFile.openWrite();
      int received = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0) {
          onProgress((received / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();

      // Verify SHA-256 checksum before invoking installer
      if (manifest.sha256.trim().isNotEmpty &&
          !manifest.sha256.contains('REPLACE_WITH_REAL')) {
        final bytes = await apkFile.readAsBytes();
        final actualHash = sha256.convert(bytes).toString().toLowerCase();
        if (actualHash != manifest.sha256.trim().toLowerCase()) {
          await apkFile.delete();
          return 'Security check failed: APK SHA-256 checksum mismatch.';
        }
      }

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        const channel = MethodChannel('com.travelalarm.travel_alarm_app/navigation_actions');
        final opened = await channel.invokeMethod<bool>('openUrl', {
          'url': 'https://udhaya987.github.io/travel-alarm-app/',
        });
        if (opened == true) {
          return null;
        }
      }
      return 'Open https://udhaya987.github.io/travel-alarm-app/ in your browser to install DestAlert.';
    } catch (e) {
      return 'Download interrupted: $e';
    }
  }

  static bool isNewerVersion({
    required String installedVersion,
    required int installedBuild,
    required String latestVersion,
    required int latestBuild,
  }) {
    final cmp = compareSemVer(latestVersion, installedVersion);
    if (cmp > 0) return true;
    if (cmp == 0 && latestBuild > installedBuild) return true;
    return false;
  }

  static int compareSemVer(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (int i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
