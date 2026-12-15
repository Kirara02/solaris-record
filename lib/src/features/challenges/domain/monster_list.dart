import 'challenge_models.dart';
import 'challenge_text.dart';

/// An icon URL as the list gives it. The list names `.png` files, which the
/// server does not have: it serves the same art as `.webp`.
String? _icon(Object? v) => v is String && v.isNotEmpty
    ? v.replaceFirst(RegExp(r'\.png$', caseSensitive: false), '.webp')
    : null;

/// The enemy list from `/monster`, as the tiles the challenge screens use.
/// Lenient: entries without an id or a name are dropped.
List<ChallengeMonster> parseMonsterList(Object? json) {
  final raw = json is Map ? json['monsterList'] : null;
  final out = <ChallengeMonster>[];
  for (final e in listOf(raw)) {
    if (e is! Map) continue;
    final id = e['Id'] is num ? (e['Id'] as num).toInt() : null;
    final name = textOf(e['Name']);
    if (id == null || name == null) continue;
    final icon = e['Icon'];
    final element = e['Element'];
    final elementName = element is Map ? textOf(element['Name']) : null;
    final elementIcon = element is Map ? element['Icon'] : null;
    out.add(
      ChallengeMonster(
        id: id,
        name: name,
        iconUrl: _icon(icon),
        rarity: textOf(e['Rarity']),
        rarityId: e['RarityId'] is num ? (e['RarityId'] as num).toInt() : null,
        elements: [
          if (elementName != null)
            ChallengeElement(elementName, _icon(elementIcon)),
        ],
      ),
    );
  }
  return out;
}
