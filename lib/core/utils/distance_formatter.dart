class DistanceFormatter {
  DistanceFormatter._();

  static String formatMeters(double meters) {
    if (meters.isNaN || meters.isInfinite || meters < 0) return '--';
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000.0;
    if (km < 10) {
      return '${km.toStringAsFixed(1)} km';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  static String formatDurationMinutes(int minutes) {
    if (minutes <= 0) return '< 1 min';
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    return rem == 0 ? '${hours}h' : '${hours}h ${rem}m';
  }

  static String formatEtaClock(DateTime eta) {
    final hour = eta.hour % 12 == 0 ? 12 : eta.hour % 12;
    final minute = eta.minute.toString().padLeft(2, '0');
    final period = eta.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }
}
