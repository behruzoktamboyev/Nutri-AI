import '../models/photo_models.dart';

abstract class PhotoRepository {
  Future<PhotoAnalysisResult> analyze({
    required String imagePath,
    String? note,
  });
  Future<void> saveCorrection(PhotoCorrectionSubmission submission);
}

/// Deterministic VLM stand-in until PHOTO-01 is backend-ready. Results still
/// require mandatory editable review before saving to the diary.
class MockPhotoRepository implements PhotoRepository {
  int _counter = 0;
  final List<PhotoCorrectionSubmission> savedCorrections = [];

  @override
  Future<PhotoAnalysisResult> analyze({
    required String imagePath,
    String? note,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    _counter++;
    return PhotoAnalysisResult(
      analysisId: 'photo-mock-$_counter',
      imagePath: imagePath,
      candidates: const [
        PhotoCandidate(
          nameUz: 'Osh (Palov)',
          confidence: 0.86,
          weightG: 250,
          kcal: 625,
          proteinG: 28.8,
          fatG: 25,
          carbsG: 72.5,
          dishId: 1,
        ),
        PhotoCandidate(
          nameUz: "Lag'mon",
          confidence: 0.09,
          weightG: 320,
          kcal: 528,
          proteinG: 22.4,
          fatG: 17.6,
          carbsG: 70.4,
          dishId: 3,
        ),
        PhotoCandidate(
          nameUz: 'Manti',
          confidence: 0.05,
          weightG: 300,
          kcal: 520,
          proteinG: 25.5,
          fatG: 19.5,
          carbsG: 60,
          dishId: 7,
        ),
      ],
      additions: const [
        PhotoAddition(
          id: 'extra_oil',
          nameUz: "Qo'shimcha yog'",
          kcal: 50,
          proteinG: 0,
          fatG: 5.5,
          carbsG: 0,
        ),
        PhotoAddition(
          id: 'bread',
          nameUz: 'Non',
          kcal: 182,
          proteinG: 6,
          fatG: 1.5,
          carbsG: 35,
        ),
        PhotoAddition(
          id: 'salad',
          nameUz: 'Achichuk',
          kcal: 60,
          proteinG: 2,
          fatG: 0.5,
          carbsG: 12,
        ),
      ],
    );
  }

  @override
  Future<void> saveCorrection(PhotoCorrectionSubmission submission) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    savedCorrections.add(submission);
  }
}
