import 'package:domain/domain.dart';
import 'package:injectable/injectable.dart';

import '../model/local_vocabulary_data.dart';
import 'base/base_data_mapper.dart';

@Injectable()
class LocalVocabularyDataMapper extends BaseDataMapper<LocalVocabularyData, Vocabulary>
    with DataMapperMixin {
  @override
  Vocabulary mapToEntity(LocalVocabularyData? data) {
    return Vocabulary(
      id: data?.id ?? 0,
      word: data?.word ?? '',
      phonetic: data?.phonetic ?? '',
      audioUrl: data?.audioUrl ?? '',
      partOfSpeech: data?.partOfSpeech ?? '',
      definitionEn: data?.definitionEn ?? '',
      meaning: data?.meaning ?? '',
      example: data?.example ?? '',
      synonyms: data?.synonyms ?? '',
      verbForms: data?.verbForms ?? '',
      topic: data?.topic ?? '',
      cefr: data?.cefr ?? '',
      imageUrl: data?.imageUrl ?? '',
      repetitions: data?.repetitions ?? 0,
      intervalDays: data?.intervalDays ?? 0,
      easeFactor: data?.easeFactor ?? 2.5,
      dueDateMillis: data?.dueDateMillis ?? 0,
      isLearned: data?.isLearned ?? false,
    );
  }

  @override
  LocalVocabularyData mapToData(Vocabulary entity) {
    return LocalVocabularyData(
      id: entity.id,
      word: entity.word,
      phonetic: entity.phonetic,
      audioUrl: entity.audioUrl,
      partOfSpeech: entity.partOfSpeech,
      definitionEn: entity.definitionEn,
      meaning: entity.meaning,
      example: entity.example,
      synonyms: entity.synonyms,
      verbForms: entity.verbForms,
      topic: entity.topic,
      cefr: entity.cefr,
      imageUrl: entity.imageUrl,
      repetitions: entity.repetitions,
      intervalDays: entity.intervalDays,
      easeFactor: entity.easeFactor,
      dueDateMillis: entity.dueDateMillis,
      isLearned: entity.isLearned,
    );
  }
}
