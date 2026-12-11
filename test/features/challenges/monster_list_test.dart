import 'package:flutter_test/flutter_test.dart';
import 'package:solaris_record_app/src/features/challenges/domain/monster_list.dart';

void main() {
  test('parseMonsterList reads class, element and icon', () {
    final list = parseMonsterList({
      'monsterList': [
        {
          'Id': 100,
          'Name': 'Tambourinist',
          'Icon': 'https://x.example/a.webp',
          'Rarity': 'Elite',
          'RarityId': 2,
          'Element': {'Name': 'Glacio', 'Icon': 'https://x.example/g.webp'},
        },
        {'Id': 101, 'Name': 'Plain', 'Icon': ''},
      ],
    });
    expect(list, hasLength(2));
    final first = list.first;
    expect(first.name, 'Tambourinist');
    expect(first.iconUrl, 'https://x.example/a.webp');
    expect(first.rarity, 'Elite');
    expect(first.rarityId, 2);
    expect(first.elements.single.name, 'Glacio');
    expect(list.last.iconUrl, isNull);
    expect(list.last.elements, isEmpty);
  });

  test('parseMonsterList drops entries without an id or a name', () {
    final list = parseMonsterList({
      'monsterList': [
        {'Name': 'No id'},
        {'Id': 1},
        'junk',
        {'Id': 2, 'Name': 'Kept'},
      ],
    });
    expect(list.map((m) => m.id), [2]);
    expect(parseMonsterList(null), isEmpty);
    expect(parseMonsterList({'monsterList': 'x'}), isEmpty);
  });
}
