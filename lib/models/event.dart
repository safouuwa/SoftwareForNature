class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.startdate,
    required this.enddate,
    required this.mediapath,
    required this.createdById,
    required this.groupId,
    required this.lat,
    required this.lng,
  });

  final int id;
  final String title;
  final String description;
  final int categoryId;
  final DateTime startdate;
  final DateTime enddate;
  final String mediapath;
  final int createdById;
  final int groupId;
  final String lat;
  final String lng;
}
