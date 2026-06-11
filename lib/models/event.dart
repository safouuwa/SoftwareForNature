class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.tags,
    required this.category,
    required this.startdate,
    required this.enddate,
    required this.mediapath,
    required this.commentsID,
    required this.createdByID,
    required this.groupID,
    required this.lat,
    required this.lng,
  });

  final int id;
  final String title;
  final String description;
  final List<String> tags;
  final String category;
  final DateTime startdate;
  final DateTime enddate;
  final String mediapath;
  final List<String> commentsID;
  final String createdByID;
  final String groupID;
  final String lat;
  final String lng;
}
