import 'challenge_models.dart';
import 'challenge_text.dart';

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
        iconUrl: icon is String && icon.isNotEmpty ? icon : null,
        rarity: textOf(e['Rarity']),
        rarityId: e['RarityId'] is num ? (e['RarityId'] as num).toInt() : null,
        elements: [
          if (elementName != null)
            ChallengeElement(
              elementName,
              elementIcon is String && elementIcon.isNotEmpty
                  ? elementIcon
                  : null,
            ),
        ],
      ),
    );
  }
  return out;
}
