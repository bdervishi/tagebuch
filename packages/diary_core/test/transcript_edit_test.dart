import 'package:diary_core/diary_core.dart';
import 'package:test/test.dart';

import 'transfer_support.dart';

Transcript _original({String id = 't1', String text = 'Meier war da.'}) =>
    Transcript(
      id: id,
      recordingId: 'r1',
      engine: 'whisper',
      modelVersion: 'base',
      locale: 'de-DE',
      createdAt: DateTime(2027, 1, 1, 21),
      text: text,
      segments: const [
        TranscriptSegment(
          index: 0,
          start: Duration.zero,
          end: Duration(seconds: 2),
          text: 'Meier war da.',
          boundarySource: BoundarySource.vad,
        ),
      ],
      words: const [],
    );

void main() {
  late MemoryTranscripts transcripts;
  late TranscriptEditUseCase useCase;

  setUp(() {
    transcripts = MemoryTranscripts();
    useCase = TranscriptEditUseCase(
      transcripts: transcripts,
      ids: MemoryIds('n'),
      clock: FixedClock(DateTime(2027, 1, 2, 9)),
    );
  });

  test('Bearbeiten behält das Original als nicht primäre Version', () async {
    await transcripts.insert(_original());
    final edited = await useCase.edit(_original(), 'Maier war da.');

    expect(edited.editedByUser, isTrue);
    expect(edited.isPrimary, isTrue);
    expect(edited.text, 'Maier war da.');
    expect(edited.segments, hasLength(1), reason: 'Absätze bleiben');
    expect(edited.createdAt, DateTime(2027, 1, 2, 9));

    final primary = await transcripts.primaryForRecording('r1');
    expect(primary?.id, edited.id);
    final versions = await transcripts.listForRecording('r1');
    expect(versions, hasLength(2));
    final original = versions.singleWhere((t) => t.id == 't1');
    expect(original.isPrimary, isFalse);
    expect(original.editedByUser, isFalse);
    expect(original.text, 'Meier war da.');
  });

  test(
    'zweite Bearbeitung ersetzt nur den Text der bearbeiteten Version',
    () async {
      await transcripts.insert(_original());
      final first = await useCase.edit(_original(), 'Maier war da.');
      final second = await useCase.edit(first, 'Maier war heute da.');

      expect(second.id, first.id);
      expect(second.text, 'Maier war heute da.');
      expect(await transcripts.listForRecording('r1'), hasLength(2));
    },
  );

  test('unveränderter Text ändert nichts', () async {
    await transcripts.insert(_original());
    final same = await useCase.edit(_original(), ' Meier war da. ');
    expect(same.id, 't1');
    expect(await transcripts.listForRecording('r1'), hasLength(1));
  });

  test('Original wiederherstellen tauscht die primäre Version', () async {
    await transcripts.insert(_original());
    expect(
      await useCase.restoreOriginal('r1'),
      isFalse,
      reason: 'nichts bearbeitet',
    );

    await useCase.edit(_original(), 'Maier war da.');
    expect(await useCase.restoreOriginal('r1'), isTrue);

    final primary = await transcripts.primaryForRecording('r1');
    expect(primary?.id, 't1');
    expect(primary?.editedByUser, isFalse);
    final versions = await transcripts.listForRecording('r1');
    expect(versions.where((t) => t.isPrimary), hasLength(1));
    expect(versions.where((t) => t.editedByUser).single.isPrimary, isFalse);
  });

  test('originalFor liefert das jüngste unbearbeitete Original', () async {
    await transcripts.insert(_original());
    await transcripts.insert(
      Transcript(
        id: 't2',
        recordingId: 'r1',
        engine: 'whisper',
        modelVersion: 'small',
        locale: 'de-DE',
        createdAt: DateTime(2027, 1, 1, 22),
        text: 'Meier war dort.',
        segments: const [],
        words: const [],
        isPrimary: false,
      ),
    );
    expect((await useCase.originalFor('r1'))?.id, 't2');
    expect(await useCase.originalFor('r9'), isNull);
  });
}
