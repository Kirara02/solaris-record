import 'package:flutter_test/flutter_test.dart';
import 'package:solaris_record_app/src/features/team/domain/team_models.dart';

void main() {
  group('TeamMember', () {
    test('sets share the five echo pieces', () {
      var m = const TeamMember(1105);
      m = m.setPieces(11, 2).setPieces(12, 2).setPieces(13, 3);
      // 2 + 2 leaves one piece: the third set is cut to it.
      expect(m.sets.map((s) => (s.setId, s.pieces)), [
        (11, 2),
        (12, 2),
        (13, 1),
      ]);
      expect(m.freePieces, 0);
      // Nothing is left for a fourth set.
      expect(m.setPieces(14, 1).sets, hasLength(3));
    });

    test('changing a set keeps the others and respects the rest', () {
      final m = const TeamMember(1).setPieces(1, 2).setPieces(2, 2);
      expect(m.setPieces(1, 5).sets.first.pieces, 3);
      expect(m.removeSet(2).freePieces, 3);
    });
  });

  group('TeamPlan', () {
    test('a resonator takes one slot at most', () {
      final plan = const TeamPlan().withResonator(0, 10);
      expect(plan.withResonator(1, 10).slots[1], isNull);
      expect(plan.withResonator(1, 11).slots[1]?.resonatorId, 11);
    });

    test('picking the same resonator again keeps its sets', () {
      final plan = const TeamPlan().withMember(
        0,
        const TeamMember(10).setPieces(1, 2),
      );
      expect(plan.withResonator(0, 10).slots[0]?.sets, hasLength(1));
      expect(plan.withResonator(0, 11).slots[0]?.sets, isEmpty);
      final withEcho = plan.withMember(0, plan.slots[0]!.withMainEcho(5));
      expect(withEcho.withResonator(0, 10).slots[0]?.mainEchoId, 5);
      expect(withEcho.withResonator(0, 11).slots[0]?.mainEchoId, isNull);
      // The weapon follows the resonator too: a new one may use another type.
      final armed = plan.withMember(0, plan.slots[0]!.withWeapon(7));
      expect(armed.withResonator(0, 10).slots[0]?.weaponId, 7);
      expect(armed.withResonator(0, 11).slots[0]?.weaponId, isNull);
    });

    test('encode and decode round-trip', () {
      final plan = const TeamPlan()
          .withMember(
            0,
            const TeamMember(10)
                .setPieces(1, 2)
                .setPieces(2, 3)
                .withMainEcho(6000042)
                .withWeapon(21010011),
          )
          .withResonator(2, 12);
      final back = TeamPlan.decode(plan.encode());
      expect(back.slots[0]?.resonatorId, 10);
      expect(back.slots[0]?.sets.map((s) => s.pieces), [2, 3]);
      expect(back.slots[0]?.mainEchoId, 6000042);
      expect(back.slots[0]?.weaponId, 21010011);
      expect(back.slots[2]?.mainEchoId, isNull);
      expect(back.slots[1], isNull);
      expect(back.slots[2]?.resonatorId, 12);
    });

    test('unreadable or impossible saved data gives a safe plan', () {
      expect(TeamPlan.decode(null).slots, [null, null, null]);
      expect(TeamPlan.decode('not json').slots, [null, null, null]);
      expect(TeamPlan.decode('{"a":1}').slots, [null, null, null]);
      final over = TeamPlan.decode(
        '[{"id":1,"sets":[{"set":1,"pieces":4},{"set":2,"pieces":3},'
        '{"set":1,"pieces":1}]},{"id":1},{"id":3}]',
      );
      // The second set no longer fits and the repeat is dropped; a resonator
      // repeated in another slot is cleared.
      expect(over.slots[0]?.sets.map((s) => (s.setId, s.pieces)), [(1, 4)]);
      expect(over.slots[1], isNull);
      expect(over.slots[2]?.resonatorId, 3);
    });
  });

  group('TeamBook', () {
    TeamBook two() => const TeamBook()
        .withCurrentPlan(const TeamPlan().withResonator(0, 10))
        .add()
        .withCurrentPlan(const TeamPlan().withResonator(0, 20));

    test('starts with one empty team', () {
      const book = TeamBook();
      expect(book.presets, hasLength(1));
      expect(book.current.plan.slots, [null, null, null]);
    });

    test('add opens a new team and edits only touch the open one', () {
      final book = two();
      expect(book.presets, hasLength(2));
      expect(book.active, 1);
      expect(book.presets[0].plan.slots[0]?.resonatorId, 10);
      expect(book.current.plan.slots[0]?.resonatorId, 20);
    });

    test('duplicate copies the open team right after it', () {
      final book = two().select(0).duplicate('A (copy)');
      expect(book.presets, hasLength(3));
      expect(book.active, 1);
      expect(book.current.name, 'A (copy)');
      expect(book.current.plan.slots[0]?.resonatorId, 10);
      expect(book.presets[2].plan.slots[0]?.resonatorId, 20);
    });

    test('rename trims and an empty name goes back to the default', () {
      expect(two().rename('  Boss  ').current.name, 'Boss');
      expect(two().rename('Boss').rename('   ').current.name, isNull);
    });

    test('move keeps the open team open and stops at the ends', () {
      final moved = two().move(-1);
      expect(moved.active, 0);
      expect(moved.current.plan.slots[0]?.resonatorId, 20);
      expect(moved.move(-1).active, 0);
      expect(moved.select(1).move(1).active, 1);
    });

    test('removing opens a neighbour and the last team is only emptied', () {
      final book = two().removeCurrent();
      expect(book.presets, hasLength(1));
      expect(book.current.plan.slots[0]?.resonatorId, 10);
      final empty = book.removeCurrent();
      expect(empty.presets, hasLength(1));
      expect(empty.current.plan.slots[0], isNull);
    });

    test('many teams can be saved, up to the limit', () {
      var book = const TeamBook();
      for (var i = 0; i < TeamBook.maxPresets + 5; i++) {
        book = book.add();
      }
      expect(book.presets, hasLength(TeamBook.maxPresets));
      expect(book.canAdd, isFalse);
      expect(book.duplicate(null).presets, hasLength(TeamBook.maxPresets));
    });

    test('encode and decode round-trip with names and the open team', () {
      final book = two().rename('Boss').select(0);
      final back = TeamBook.decode(book.encode());
      expect(back.presets, hasLength(2));
      expect(back.active, 0);
      expect(back.presets[1].name, 'Boss');
      expect(back.presets[1].plan.slots[0]?.resonatorId, 20);
    });

    test('unreadable saved data gives one empty team', () {
      expect(TeamBook.decode(null).presets, hasLength(1));
      expect(TeamBook.decode('nope').presets, hasLength(1));
      expect(TeamBook.decode('{"teams":[]}').presets, hasLength(1));
      final bad = TeamBook.decode('{"active":9,"teams":[{"slots":"x"},5]}');
      expect(bad.presets, hasLength(2));
      expect(bad.active, 0);
    });
  });

  group('rank, sequence and level', () {
    test('a weapon text is cut to the chosen rank', () {
      const text = 'Grants 12%/15%/18%/21%/24% DMG for 5/5/5/5/5s.';
      expect(weaponTextAtRank(text, 1), 'Grants 12% DMG for 5s.');
      expect(weaponTextAtRank(text, 5), 'Grants 24% DMG for 5s.');
      expect(weaponTextAtRank('No values here.', 3), 'No values here.');
      expect(hasWeaponRanks(text), isTrue);
      expect(hasWeaponRanks('No values here.'), isFalse);
    });

    test('they are kept, clamped and saved', () {
      final m = const TeamMember(1)
          .withSequence(9)
          .withWeaponRank(3)
          .withEchoLevel(2);
      expect(m.sequence, teamMaxSequence);
      final back = TeamMember.fromJson(m.toJson())!;
      expect(back.sequence, teamMaxSequence);
      expect(back.weaponRank, 3);
      expect(back.echoLevel, 2);
      expect(TeamMember.fromJson(const TeamMember(1).toJson())!.echoLevel, 5);
    });
  });
}
