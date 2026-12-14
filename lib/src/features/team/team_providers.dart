import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/preferences.dart';
import '../guide/domain/guide_entry.dart';
import '../guide/guide_providers.dart';
import 'domain/team_models.dart';

part 'team_providers.g.dart';

const _bookKey = 'team_book';

/// The single team the first version saved; read once into the book.
const _legacyPlanKey = 'team_plan';

/// Every saved team and the open one, kept in preferences so they survive a
/// restart. The edit methods act on the open team.
@Riverpod(keepAlive: true)
class TeamBookController extends _$TeamBookController {
  @override
  TeamBook build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getString(_bookKey);
    if (saved != null) return TeamBook.decode(saved);
    final legacy = prefs.getString(_legacyPlanKey);
    return legacy == null
        ? const TeamBook()
        : TeamBook([TeamPreset(TeamPlan.decode(legacy))]);
  }

  Future<void> _save(TeamBook book) async {
    state = book;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_bookKey, book.encode());
  }

  Future<void> _savePlan(TeamPlan plan) => _save(state.withCurrentPlan(plan));

  TeamPlan get _plan => state.current.plan;

  Future<void> setResonator(int slot, int resonatorId) =>
      _savePlan(_plan.withResonator(slot, resonatorId));

  Future<void> clearSlot(int slot) => _savePlan(_plan.withMember(slot, null));

  Future<void> _editMember(int slot, TeamMember Function(TeamMember m) edit) {
    final member = _plan.slots[slot];
    if (member == null) return Future.value();
    return _savePlan(_plan.withMember(slot, edit(member)));
  }

  Future<void> setSetPieces(int slot, int setId, int pieces) =>
      _editMember(slot, (m) => m.setPieces(setId, pieces));

  Future<void> setMainEcho(int slot, int? echoId) =>
      _editMember(slot, (m) => m.withMainEcho(echoId));

  Future<void> setWeapon(int slot, int? weaponId) =>
      _editMember(slot, (m) => m.withWeapon(weaponId));

  Future<void> setSequence(int slot, int n) =>
      _editMember(slot, (m) => m.withSequence(n));

  Future<void> setWeaponRank(int slot, int n) =>
      _editMember(slot, (m) => m.withWeaponRank(n));

  Future<void> setEchoLevel(int slot, int n) =>
      _editMember(slot, (m) => m.withEchoLevel(n));

  Future<void> removeSet(int slot, int setId) =>
      _editMember(slot, (m) => m.removeSet(setId));

  /// Empties the open team.
  Future<void> clearAll() => _savePlan(const TeamPlan());

  Future<void> openTeam(int index) => _save(state.select(index));

  Future<void> addTeam() => _save(state.add());

  Future<void> duplicate(String? name) => _save(state.duplicate(name));

  Future<void> rename(String? name) => _save(state.rename(name));

  Future<void> move(int delta) => _save(state.move(delta));

  Future<void> removeTeam() => _save(state.removeCurrent());
}

/// The plan of the open team.
@riverpod
TeamPlan activeTeamPlan(Ref ref) =>
    ref.watch(teamBookControllerProvider).current.plan;

/// A sonata set a build can count, with one echo that carries it (its detail
/// lists the effect of each piece count).
class TeamSetOption {
  const TeamSetOption(this.sonata, this.echoId);

  final GuideFacet sonata;
  final int echoId;
}

/// Every sonata set in [lang], in the game's order.
@Riverpod(keepAlive: true)
Future<List<TeamSetOption>> teamSetOptions(Ref ref, String lang) async {
  final echoes = await ref.watch(
    guideEntriesProvider(GuideKind.echo, lang).future,
  );
  return [
    for (final g in groupEchoesBySonata(echoes))
      if (g.entries.isNotEmpty && g.sonata.id != null)
        TeamSetOption(g.sonata, g.entries.first.id),
  ];
}

/// The effects of the set called [setName], read from [echoId]'s detail.
@Riverpod(keepAlive: true)
Future<EchoSet?> teamEchoSet(
  Ref ref,
  int echoId,
  String lang,
  String setName,
) async {
  try {
    final info = await ref.watch(echoInfoProvider(echoId, lang).future);
    return info?.sets.where((s) => s.name == setName).firstOrNull;
  } on Object catch (e, st) {
    Logger('team').warning('Set effects failed echo=$echoId lang=$lang', e, st);
    return null;
  }
}
