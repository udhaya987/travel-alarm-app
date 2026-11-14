class Destination {
  final String id;
  final String title;
  final String subtitle;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final int estimatedMinutes;
  final String zone;

  const Destination({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.estimatedMinutes,
    this.zone = 'Zone 1',
  });

  static const Destination chennaiCentral = Destination(
    id: 'chennai_central',
    title: 'Chennai Central',
    subtitle: 'Platform 4 & Main Concourse',
    address: 'Poonamallee High Rd, Periyamet, Chennai',
    latitude: 13.0827,
    longitude: 80.2707,
    distanceKm: 14.2,
    estimatedMinutes: 38,
    zone: 'Zone 1',
  );

  static const List<Destination> presets = [
    chennaiCentral,
    Destination(
      id: 'egmore_station',
      title: 'Chennai Egmore Railway Station',
      subtitle: 'Main Terminal & Suburbs',
      address: 'Gandhi Irwin Rd, Egmore, Chennai',
      latitude: 13.0784,
      longitude: 80.2608,
      distanceKm: 12.8,
      estimatedMinutes: 32,
      zone: 'Zone 1',
    ),
    Destination(
      id: 'airport_terminal',
      title: 'Chennai International Airport T2',
      subtitle: 'Departure Terminal 2',
      address: 'GST Road, Meenambakkam, Chennai',
      latitude: 12.9815,
      longitude: 80.1636,
      distanceKm: 18.5,
      estimatedMinutes: 45,
      zone: 'Zone 3',
    ),
    Destination(
      id: 'koyambedu_hub',
      title: 'Koyambedu Bus Terminus (CMBT)',
      subtitle: 'Interstate Bus Terminal',
      address: 'Jawaharlal Nehru Rd, Koyambedu, Chennai',
      latitude: 13.0694,
      longitude: 80.1948,
      distanceKm: 4.1,
      estimatedMinutes: 12,
      zone: 'Zone 2',
    ),
    Destination(
      id: 'tambaram_junction',
      title: 'Tambaram Railway Station',
      subtitle: 'Southern Suburban Terminal',
      address: 'Grand Southern Trunk Rd, Tambaram, Chennai',
      latitude: 12.9249,
      longitude: 80.1189,
      distanceKm: 26.0,
      estimatedMinutes: 55,
      zone: 'Zone 4',
    ),
  ];
}
