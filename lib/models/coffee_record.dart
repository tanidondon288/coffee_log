/// 抽出方法。
enum BrewMethod {
  handDrip('ハンドドリップ'),
  frenchPress('フレンチプレス'),
  espresso('エスプレッソ'),
  siphon('サイフォン'),
  americano('アメリカーノ'),
  coffeeMaker('コーヒーメーカー'),
  other('その他');

  const BrewMethod(this.label);

  final String label;

  static BrewMethod? fromName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}

/// 焙煎度。浅い順。
enum RoastLevel {
  light('浅煎り'),
  medium('中煎り'),
  mediumDark('中深煎り'),
  dark('深煎り');

  const RoastLevel(this.label);

  final String label;

  static RoastLevel? fromName(String? name) {
    for (final r in values) {
      if (r.name == name) return r;
    }
    return null;
  }
}

/// 原産国が「不明」であることを表す値。ほかの国とは一緒に選べない。
const String unknownOrigin = 'unknown';

/// 飲んだコーヒー1杯の記録。
class CoffeeRecord {
  CoffeeRecord({
    required this.id,
    required this.drankAt,
    required this.origins,
    this.rating = 0,
    this.roast,
    this.brewMethod,
    this.place = '',
    this.memo = '',
    this.imageId,
  });

  final String id;

  /// 飲んだ日時。
  DateTime drankAt;

  /// 原産国の国コード（'br' など）。不明なら [unknownOrigin] だけが入る。
  List<String> origins;

  /// 評価（星1〜5）。0 は未評価。
  int rating;

  RoastLevel? roast;
  BrewMethod? brewMethod;
  String place;
  String memo;

  /// 付けた画像の ID。画像そのものは ImageStorage にある。
  final String? imageId;

  bool get isOriginUnknown => origins.contains(unknownOrigin);

  Map<String, dynamic> toJson() => {
    'id': id,
    'drankAt': drankAt.toIso8601String(),
    'origins': origins,
    'rating': rating,
    'roast': roast?.name,
    'brewMethod': brewMethod?.name,
    'place': place,
    'memo': memo,
    'imageId': imageId,
  };

  factory CoffeeRecord.fromJson(Map<String, dynamic> json) => CoffeeRecord(
    id: json['id'] as String,
    drankAt: DateTime.parse(json['drankAt'] as String),
    origins: [for (final o in json['origins'] as List) o as String],
    rating: json['rating'] as int? ?? 0,
    roast: RoastLevel.fromName(json['roast'] as String?),
    brewMethod: BrewMethod.fromName(json['brewMethod'] as String?),
    place: json['place'] as String? ?? '',
    memo: json['memo'] as String? ?? '',
    imageId: json['imageId'] as String?,
  );
}
