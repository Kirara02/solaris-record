import 'dart:convert';

/// How many echoes a build holds, so how many set pieces it can count.
const teamEchoPieces = 5;

/// The highest resonance chain node of a resonator (S6).
const teamMaxSequence = 6;

/// The highest rank of a weapon (R5).
const teamMaxWeaponRank = 5;

/// The highest level of an echo skill.
const teamMaxEchoLevel = 5;

/// How many resonators a team holds.
const teamSize = 3;

/// A sonata set an echo build counts, with the pieces of it.
class TeamSetPick {
  const TeamSetPick(this.setId, this.pieces);

  /// The sonata id of the API, so a pick survives a change of data language.
  final int setId;
  final int pieces;

  Map<String, Object> toJson() => {'set': setId, 'pieces': pieces};
}

/// One resonator of the team and the sonata sets of its echoes. The sets
/// share the five echo slots: their pieces never add up to more than
/// [teamEchoPieces].
class TeamMember {
  const TeamMember(
    this.resonatorId, [
    this.sets = const [],
    this.mainEchoId,
    this.weaponId,
    this.sequence = 0,
    this.weaponRank = 1,
    this.echoLevel = teamMaxEchoLevel,
  ]);

  final int resonatorId;
  final List<TeamSetPick> sets;

  /// The echo in the first slot, whose skill buffs the team, or null.
  final int? mainEchoId;

  /// The equipped weapon, whose passive may buff the team, or null.
  final int? weaponId;

  /// Resonance chain nodes unlocked, 0 to [teamMaxSequence].
  final int sequence;

  /// Weapon rank, 1 to [teamMaxWeaponRank].
  final int weaponRank;

  /// Level of the main echo's skill, 1 to [teamMaxEchoLevel].
  final int echoLevel;

  int get usedPieces => sets.fold(0, (n, s) => n + s.pieces);

  int get freePieces => teamEchoPieces - usedPieces;

  TeamMember _copy({
    List<TeamSetPick>? sets,
    Object? mainEchoId = _keep,
    Object? weaponId = _keep,
    int? sequence,
    int? weaponRank,
    int? echoLevel,
  }) => TeamMember(
    resonatorId,
    sets ?? this.sets,
    identical(mainEchoId, _keep) ? this.mainEchoId : mainEchoId as int?,
    identical(weaponId, _keep) ? this.weaponId : weaponId as int?,
    sequence ?? this.sequence,
    weaponRank ?? this.weaponRank,
    echoLevel ?? this.echoLevel,
  );

  static const _keep = Object();

  TeamMember withSets(List<TeamSetPick> next) => _copy(sets: next);

  TeamMember withMainEcho(int? echoId) => _copy(mainEchoId: echoId);

  TeamMember withWeapon(int? id) => _copy(weaponId: id);

  TeamMember withSequence(int n) =>
      _copy(sequence: n.clamp(0, teamMaxSequence).toInt());

  TeamMember withWeaponRank(int n) =>
      _copy(weaponRank: n.clamp(1, teamMaxWeaponRank).toInt());

  TeamMember withEchoLevel(int n) =>
      _copy(echoLevel: n.clamp(1, teamMaxEchoLevel).toInt());

  /// Adds [name] with [pieces], or changes its pieces when it is there. The
  /// pieces are cut to what is left of the five.
  TeamMember setPieces(int setId, int pieces) {
    final others = [
      for (final s in sets)
        if (s.setId != setId) s,
    ];
    final room = teamEchoPieces - others.fold(0, (n, s) => n + s.pieces);
    if (room < 1) return this;
    final count = pieces.clamp(1, room).toInt();
    final index = sets.indexWhere((s) => s.setId == setId);
    final pick = TeamSetPick(setId, count);
    if (index < 0) return withSets([...sets, pick]);
    return withSets([...sets]..[index] = pick);
  }

  TeamMember removeSet(int setId) => withSets([
    for (final s in sets)
      if (s.setId != setId) s,
  ]);

  Map<String, Object> toJson() => {
    'id': resonatorId,
    'sets': [for (final s in sets) s.toJson()],
    'echo': ?mainEchoId,
    'weapon': ?weaponId,
    if (sequence != 0) 'seq': sequence,
    if (weaponRank != 1) 'rank': weaponRank,
    if (echoLevel != teamMaxEchoLevel) 'level': echoLevel,
  };

  static TeamMember? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! num) return null;
    final picks = <TeamSetPick>[];
    var used = 0;
    final raw = json['sets'];
    for (final s in raw is List ? raw : const []) {
      if (s is! Map) continue;
      final setId = s['set'];
      final pieces = s['pieces'];
      if (setId is! num || pieces is! num) continue;
      final p = pieces.toInt();
      if (p < 1 || used + p > teamEchoPieces) continue;
      if (picks.any((e) => e.setId == setId.toInt())) continue;
      used += p;
      picks.add(TeamSetPick(setId.toInt(), p));
    }
    final echo = json['echo'];
    final weapon = json['weapon'];
    int pick(Object? v, int min, int max, int fallback) =>
        v is num ? v.toInt().clamp(min, max) : fallback;
    return TeamMember(
      id.toInt(),
      picks,
      echo is num ? echo.toInt() : null,
      weapon is num ? weapon.toInt() : null,
      pick(json['seq'], 0, teamMaxSequence, 0),
      pick(json['rank'], 1, teamMaxWeaponRank, 1),
      pick(json['level'], 1, teamMaxEchoLevel, teamMaxEchoLevel),
    );
  }
}

/// The team being planned: [teamSize] slots, each empty or holding a member.
/// A resonator takes one slot at most.
class TeamPlan {
  const TeamPlan([this.slots = const [null, null, null]]);

  final List<TeamMember?> slots;

  bool contains(int resonatorId) =>
      slots.any((m) => m?.resonatorId == resonatorId);

  /// Puts [resonatorId] in [slot], keeping the sets when the same resonator
  /// stays. Ignored when the resonator is already in another slot.
  TeamPlan withResonator(int slot, int resonatorId) {
    final current = slots[slot];
    if (current?.resonatorId == resonatorId) return this;
    if (contains(resonatorId)) return this;
    return _with(slot, TeamMember(resonatorId));
  }

  TeamPlan withMember(int slot, TeamMember? member) => _with(slot, member);

  /// The plan with the members of slots [a] and [b] traded: the slots are
  /// the order of the rotation.
  TeamPlan swap(int a, int b) => TeamPlan(
    [...slots]
      ..[a] = slots[b]
      ..[b] = slots[a],
  );

  TeamPlan _with(int slot, TeamMember? member) =>
      TeamPlan([...slots]..[slot] = member);

  List<Object?> toJson() => [for (final m in slots) m?.toJson()];

  /// The plan of [toJson]; an empty team when [json] is not a list. A
  /// resonator repeated in another slot is cleared.
  static TeamPlan fromJson(Object? json) {
    if (json is! List) return const TeamPlan();
    final slots = <TeamMember?>[];
    for (var i = 0; i < teamSize; i++) {
      final member = i < json.length ? TeamMember.fromJson(json[i]) : null;
      final repeated =
          member != null &&
          slots.any((m) => m?.resonatorId == member.resonatorId);
      slots.add(repeated ? null : member);
    }
    return TeamPlan(slots);
  }

  String encode() => jsonEncode(toJson());

  /// The plan saved by [encode]; an empty team when [raw] is missing or
  /// unreadable.
  static TeamPlan decode(String? raw) {
    if (raw == null) return const TeamPlan();
    try {
      return fromJson(jsonDecode(raw));
    } on Object {
      return const TeamPlan();
    }
  }
}

/// A saved team: its plan and the name the player gave it, if any. An unnamed
/// team is shown as "Team 1", "Team 2" in the player's language.
class TeamPreset {
  const TeamPreset(this.plan, [this.name]);

  final TeamPlan plan;
  final String? name;

  TeamPreset withPlan(TeamPlan next) => TeamPreset(next, name);

  Map<String, Object?> toJson() => {'name': ?name, 'slots': plan.toJson()};

  static TeamPreset fromJson(Object? json) {
    if (json is! Map) return const TeamPreset(TeamPlan());
    final name = json['name'];
    return TeamPreset(
      TeamPlan.fromJson(json['slots']),
      name is String && name.trim().isNotEmpty ? name.trim() : null,
    );
  }
}

/// Every saved team and which one is open. There is always at least one.
class TeamBook {
  const TeamBook([
    this.presets = const [TeamPreset(TeamPlan())],
    this.active = 0,
  ]);

  /// How many teams can be saved.
  static const maxPresets = 50;

  final List<TeamPreset> presets;
  final int active;

  TeamPreset get current => presets[active];

  bool get canAdd => presets.length < maxPresets;

  TeamBook withCurrentPlan(TeamPlan plan) =>
      _replace(active, presets[active].withPlan(plan));

  TeamBook _replace(int index, TeamPreset preset) =>
      TeamBook([...presets]..[index] = preset, active);

  TeamBook select(int index) =>
      index < 0 || index >= presets.length ? this : TeamBook(presets, index);

  /// A new empty team, opened.
  TeamBook add() => canAdd
      ? TeamBook([...presets, const TeamPreset(TeamPlan())], presets.length)
      : this;

  /// A copy of the open team right after it, opened. [name] is the copy's.
  TeamBook duplicate(String? name) => canAdd
      ? TeamBook([
          ...presets.take(active + 1),
          TeamPreset(current.plan, name),
          ...presets.skip(active + 1),
        ], active + 1)
      : this;

  TeamBook rename(String? name) {
    final trimmed = name?.trim();
    return _replace(
      active,
      TeamPreset(
        current.plan,
        trimmed == null || trimmed.isEmpty ? null : trimmed,
      ),
    );
  }

  /// Moves the open team by [delta] places (-1 earlier, 1 later).
  TeamBook move(int delta) {
    final to = active + delta;
    if (to < 0 || to >= presets.length) return this;
    final list = [...presets];
    list.insert(to, list.removeAt(active));
    return TeamBook(list, to);
  }

  /// Removes the open team; the last one is only emptied.
  TeamBook removeCurrent() {
    if (presets.length == 1) return const TeamBook();
    final list = [...presets]..removeAt(active);
    return TeamBook(list, active >= list.length ? list.length - 1 : active);
  }

  String encode() => jsonEncode({
    'active': active,
    'teams': [for (final p in presets) p.toJson()],
  });

  /// The book saved by [encode]; one empty team when [raw] is missing or
  /// unreadable.
  static TeamBook decode(String? raw) {
    if (raw == null) return const TeamBook();
    try {
      final json = jsonDecode(raw);
      final teams = json is Map ? json['teams'] : null;
      if (teams is! List || teams.isEmpty) return const TeamBook();
      final presets = [
        for (final t in teams.take(maxPresets)) TeamPreset.fromJson(t),
      ];
      final active = json['active'];
      final index = active is num ? active.toInt() : 0;
      return TeamBook(
        presets,
        index < 0 || index >= presets.length ? 0 : index,
      );
    } on Object {
      return const TeamBook();
    }
  }
}

/// [text] with each run of five values a weapon passive lists
/// (`4%/5%/6%/7%/8%`) cut down to the one of [rank]. A text without such a
/// run is returned as it is.
String weaponTextAtRank(String text, int rank) {
  final run = RegExp(r'\d+(?:\.\d+)?%?(?:/\d+(?:\.\d+)?%?){4}');
  return text.replaceAllMapped(run, (m) {
    final values = m[0]!.split('/');
    return values[(rank - 1).clamp(0, values.length - 1).toInt()];
  });
}

/// Whether [text] lists values per weapon rank, so a rank can be chosen.
bool hasWeaponRanks(String? text) =>
    text != null && weaponTextAtRank(text, 1) != text;
