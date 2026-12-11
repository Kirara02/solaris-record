import 'package:flutter_test/flutter_test.dart';
import 'package:solaris_record_app/src/features/story/domain/story_models.dart';

void main() {
  group('parseStoryIndex', () {
    test('groups stories under their type and drops incomplete entries', () {
      final types = parseStoryIndex({
        'storyTypes': [
          {
            'TypeId': '1',
            'TypeDescription': 'Main Quests',
            'Stories': [
              {
                'Group': 'Prologue',
                'Stories': [
                  {'Id': 10, 'Name': 'Awakening', 'QuestDesc': ' A start '},
                  {'Id': 11, 'Name': ''},
                  {'Name': 'No id'},
                ],
              },
              {
                'Group': 'Empty',
                'Stories': [<String, dynamic>{}],
              },
            ],
          },
          {'TypeId': '2', 'Stories': []},
        ],
      });
      expect(types, hasLength(1));
      expect(types.single.name, 'Main Quests');
      expect(types.single.groups.map((g) => g.name), ['Prologue']);
      expect(types.single.count, 1);
      final entry = types.single.groups.single.entries.single;
      expect(entry.id, 10);
      expect(entry.summary, 'A start');
    });

    test('a bare number type takes the name of its first group', () {
      final types = parseStoryIndex({
        'storyTypes': [
          {
            'TypeId': '5',
            'TypeDescription': '5',
            'Stories': [
              {
                'Group': 'Side Quests',
                'Stories': [
                  {'Id': 1, 'Name': 'A'},
                ],
              },
            ],
          },
        ],
      });
      expect(types.single.name, 'Side Quests');
    });

    test('anything that is not a story list gives an empty result', () {
      expect(parseStoryIndex(null), isEmpty);
      expect(parseStoryIndex('<html>'), isEmpty);
      expect(parseStoryIndex({'storyTypes': 'x'}), isEmpty);
    });
  });

  group('parseStoryDetail', () {
    test('chapters alternate between titles and dialogues', () {
      final story = parseStoryDetail({
        'Id': 7,
        'Name': 'Meeting',
        'Description': 'Intro',
        'Chapters': [
          {
            'Dialogues': [
              {'PlotLineKey': 'It rains.', 'Type': 'Outline'},
            ],
          },
          {'Title': 'Part 1'},
          {
            'Dialogues': [
              {
                'Speaker': 'Rover',
                'PlotLineKey': 'Hello?',
                'Options': [
                  {'PlotLineKey': 'Yes'},
                  {'PlotLineKey': ''},
                  {'PlotLineKey': 'No'},
                ],
              },
              {'Speaker': 'Rover'},
            ],
          },
        ],
      })!;
      expect(story.name, 'Meeting');
      expect(story.description, 'Intro');
      expect(story.sections.map((s) => s.title), [null, 'Part 1']);
      expect(story.lineCount, 2);
      expect(story.sections.first.lines.single.outline, isTrue);
      final line = story.sections.last.lines.single;
      expect(line.speaker, 'Rover');
      expect(line.options, ['Yes', 'No']);
      expect(line.outline, isFalse);
    });

    test('a title with no lines still becomes a section', () {
      final story = parseStoryDetail({
        'Id': 1,
        'Name': 'X',
        'Chapters': [
          {'Title': 'Only title'},
        ],
      })!;
      expect(story.sections.single.title, 'Only title');
      expect(story.lineCount, 0);
    });

    test('is null when the answer is not a story', () {
      expect(parseStoryDetail(null), isNull);
      expect(parseStoryDetail({'Name': 'No id'}), isNull);
      expect(parseStoryDetail({'Id': 1}), isNull);
    });
  });
}
