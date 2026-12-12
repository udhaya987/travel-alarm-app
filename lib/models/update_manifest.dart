class UpdateManifest {
  const UpdateManifest({
    required this.appName,
    required this.latestVersion,
    required this.buildNumber,
    required this.minimumSupportedVersion,
    required this.releaseDate,
    required this.downloadUrl,
    required this.sha256,
    required this.fileSize,
    required this.forceUpdate,
    required this.releaseNotes,
  });

  final String appName;
  final String latestVersion;
  final int buildNumber;
  final String minimumSupportedVersion;
  final String releaseDate;
  final String downloadUrl;
  final String sha256;
  final String fileSize;
  final bool forceUpdate;
  final List<String> releaseNotes;

  factory UpdateManifest.fromJson(Map<String, dynamic> json) => UpdateManifest(
        appName: (json['app_name'] as String?) ?? 'Travel Alarm',
        latestVersion: (json['latest_version'] as String?) ?? '1.0.0',
        buildNumber: (json['build_number'] as num?)?.toInt() ?? 1,
        minimumSupportedVersion: (json['minimum_supported_version'] as String?) ?? '1.0.0',
        releaseDate: (json['release_date'] as String?) ?? '',
        downloadUrl: (json['download_url'] as String?) ?? '',
        sha256: (json['sha256'] as String?) ?? '',
        fileSize: (json['file_size'] as String?) ?? '',
        forceUpdate: (json['force_update'] as bool?) ?? false,
        releaseNotes: (json['release_notes'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}
