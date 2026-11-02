/// Local-only evaluation IDs. Cloud will replace this with approved UUID tooling.
class DemoIds {
  static int _sequence = 0;
  static String next(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';
}
