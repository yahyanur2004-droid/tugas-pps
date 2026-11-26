import 'dart:math' as math;

/// Mesin pencocokan identitas berdasarkan Face Embedding.
///
/// Embedding harus dihasilkan oleh model Face Recognition,
/// bukan oleh Google ML Kit Face Detection.
class FaceRecognitionService {
  final double threshold;

  FaceRecognitionService({this.threshold = 0.75})
    : assert(threshold >= -1 && threshold <= 1);

  /// Normalisasi embedding agar panjang vektornya menjadi 1.
  List<double> normalizeEmbedding(List<double> embedding) {
    if (embedding.isEmpty) {
      throw ArgumentError('Embedding tidak boleh kosong.');
    }

    if (embedding.any((value) => !value.isFinite)) {
      throw ArgumentError('Embedding mengandung nilai tidak valid.');
    }

    final magnitude = math.sqrt(
      embedding.fold<double>(0, (sum, value) => sum + value * value),
    );

    if (magnitude == 0) {
      throw ArgumentError('Embedding tidak boleh bernilai nol semua.');
    }

    return embedding.map((value) => value / magnitude).toList();
  }

  /// Membandingkan dua embedding menggunakan Cosine Similarity.
  double compare(List<double> first, List<double> second) {
    if (first.length != second.length) {
      throw ArgumentError('Dimensi kedua embedding tidak sama.');
    }

    final a = normalizeEmbedding(first);
    final b = normalizeEmbedding(second);

    double similarity = 0;

    for (int i = 0; i < a.length; i++) {
      similarity += a[i] * b[i];
    }

    return similarity.clamp(-1.0, 1.0).toDouble();
  }

  /// Memeriksa apakah wajah sesuai dengan template pegawai.
  FaceRecognitionResult verify({
    required List<double> currentEmbedding,
    required List<double> registeredEmbedding,
  }) {
    final similarity = compare(currentEmbedding, registeredEmbedding);

    final matched = similarity >= threshold;

    return FaceRecognitionResult(
      matched: matched,
      similarity: similarity,
      message: matched
          ? 'Identitas wajah berhasil diverifikasi.'
          : 'Wajah tidak cocok dengan data pegawai.',
    );
  }

  /// Membuat template dari beberapa sampel pendaftaran.
  List<double> createTemplate(List<List<double>> samples) {
    if (samples.isEmpty) {
      throw ArgumentError('Sampel wajah belum tersedia.');
    }

    final dimension = samples.first.length;

    if (dimension == 0 || samples.any((sample) => sample.length != dimension)) {
      throw ArgumentError('Dimensi sampel wajah tidak konsisten.');
    }

    final average = List<double>.filled(dimension, 0);

    for (final sample in samples) {
      final normalized = normalizeEmbedding(sample);

      for (int i = 0; i < dimension; i++) {
        average[i] += normalized[i] / samples.length;
      }
    }

    return normalizeEmbedding(average);
  }
}

class FaceRecognitionResult {
  final bool matched;
  final double similarity;
  final String message;

  const FaceRecognitionResult({
    required this.matched,
    required this.similarity,
    required this.message,
  });
}
