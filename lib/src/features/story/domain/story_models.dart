/// One story in the archive list.
class StoryEntry {
  const StoryEntry({
    required this.id,
    required this.name,
    this.summary,
    this.imageUrl,
  });

  final int id;
  final String name;
  final String? summary;
  final String? imageUrl;
}

/// A chapter or category of stories (for example "Prologue").
class StoryGroup {
  const StoryGroup({required this.name, required this.entries});

  final String name;
  final List<StoryEntry> entries;
}

/// A top-level category (Main Quests, Companion Stories, events...).
class StoryType {
  const StoryType({required this.id, required this.name, required this.groups});

  final String id;
  final String name;
  final List<StoryGroup> groups;

  int get count => groups.fold(0, (n, g) => n + g.entries.length);
}

/// One line of a conversation.
class StoryLine {
  const StoryLine({
    required this.text,
    this.speaker,
    this.options = const [],
    this.outline = false,
  });

  /// Null for narration.
  final String? speaker;
  final String text;

  /// The replies the player could pick at this line.
  final List<String> options;

  /// A scene description rather than speech.
  final bool outline;
}

/// A titled part of a story; [title] is null for text before the first title.
class StorySection {
  const StorySection({this.title, required this.lines});

  final String? title;
  final List<StoryLine> lines;
}

/// A whole story: its sections in reading order.
class StoryDetail {
  const StoryDetail({
    required this.id,
    required this.name,
    this.description,
    required this.sections,
  });

  final int id;
  final String name;
  final String? description;
  final List<StorySection> sections;

  int get lineCount => sections.fold(0, (n, s) => n + s.lines.length);
}

Map<String, dynamic>? _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : null;

List<Object?> _list(Object? v) => v is List ? v : const [];

String? _text(Object? v) {
  final s = v?.toString().trim();
  return s == null || s.isEmpty ? null : s;
}

int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v');

/// The story list from `/story`. Lenient: entries without an id or a name are
/// dropped, as are empty groups and types.
List<StoryType> parseStoryIndex(Object? json) {
  final types = <StoryType>[];
  for (final rawType in _list(_map(json)?['storyTypes'])) {
    final type = _map(rawType);
    if (type == null) continue;
    final groups = <StoryGroup>[];
    for (final rawGroup in _list(type['Stories'])) {
      final group = _map(rawGroup);
      if (group == null) continue;
      final entries = <StoryEntry>[];
      for (final rawEntry in _list(group['Stories'])) {
        final e = _map(rawEntry);
        final id = _int(e?['Id']);
        final name = _text(e?['Name']);
        if (e == null || id == null || name == null) continue;
        entries.add(
          StoryEntry(
            id: id,
            name: name,
            summary: _text(e['QuestDesc']),
            imageUrl: _text(e['MaleTexture']),
          ),
        );
      }
      if (entries.isEmpty) continue;
      groups.add(
        StoryGroup(name: _text(group['Group']) ?? '', entries: entries),
      );
    }
    if (groups.isEmpty) continue;
    final typeId = _text(type['TypeId']) ?? '${types.length}';
    var name = _text(type['TypeDescription']) ?? typeId;
    // One category is labelled with its bare number; its first group names it
    // better.
    if (int.tryParse(name) != null && groups.first.name.isNotEmpty) {
      name = groups.first.name;
    }
    types.add(StoryType(id: typeId, name: name, groups: groups));
  }
  return types;
}

/// One story from `/story/{id}`; null when the answer is not a story. Its
/// `Chapters` alternate between `{Title}` and `{Dialogues}` entries.
StoryDetail? parseStoryDetail(Object? json) {
  final root = _map(json);
  final id = _int(root?['Id']);
  final name = _text(root?['Name']);
  if (root == null || id == null || name == null) return null;
  final sections = <StorySection>[];
  String? title;
  var lines = <StoryLine>[];
  void flush() {
    if (lines.isNotEmpty || title != null) {
      sections.add(StorySection(title: title, lines: lines));
    }
    lines = <StoryLine>[];
  }

  for (final raw in _list(root['Chapters'])) {
    final chapter = _map(raw);
    if (chapter == null) continue;
    final newTitle = _text(chapter['Title']);
    if (newTitle != null) {
      flush();
      title = newTitle;
    }
    for (final rawLine in _list(chapter['Dialogues'])) {
      final d = _map(rawLine);
      final text = _text(d?['PlotLineKey']);
      if (d == null || text == null) continue;
      lines.add(
        StoryLine(
          speaker: _text(d['Speaker']),
          text: text,
          outline: d['Type'] == 'Outline',
          options: [
            for (final o in _list(d['Options']))
              ?_text(_map(o)?['PlotLineKey']),
          ],
        ),
      );
    }
  }
  flush();
  return StoryDetail(
    id: id,
    name: name,
    description: _text(root['Description']),
    sections: sections,
  );
}
