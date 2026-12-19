/// Standard Pevzner therapeutic diet table block.
class DietTable {
  const DietTable({
    required this.number,
    required this.title,
    required this.description,
    required this.indications,
    required this.allowed,
    required this.avoid,
    required this.sampleMenu,
  });

  final int number;
  final String title;
  final String description;
  final String indications;
  final String allowed;
  final String avoid;
  final String sampleMenu;

  String get code => '№$number';
}
