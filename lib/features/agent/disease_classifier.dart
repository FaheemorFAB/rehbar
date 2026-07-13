import 'dart:async';
import 'dart:math';

class DiagnosticResult {
  final String diseaseName;
  final double confidence;
  final String treatment;
  final bool isCertain;

  DiagnosticResult({
    required this.diseaseName,
    required this.confidence,
    required this.treatment,
    required this.isCertain,
  });
}

class MockDiseaseClassifier {
  // TODO: replace with tflite_flutter + trained model
  
  static Future<DiagnosticResult> diagnoseCropLeaf(String sampleId) async {
    // Simulate on-device ML execution time (<2 seconds)
    await Future.delayed(const Duration(milliseconds: 1200));

    final randomConfidence = 80.0 + Random().nextDouble() * 15.0;

    switch (sampleId.toLowerCase()) {
      case 'apple_scab':
        return DiagnosticResult(
          diseaseName: "Apple Scab (Venturia inaequalis)",
          confidence: double.parse(randomConfidence.toStringAsFixed(1)),
          treatment: "Apply Dodine 65 WP or Captan 50 WP immediately. Prune and destroy infected fallen leaves to prevent fungal spore overwintering. Avoid overhead irrigation.",
          isCertain: true,
        );
      case 'apple_powdery_mildew':
        return DiagnosticResult(
          diseaseName: "Apple Powdery Mildew (Podosphaera leucotricha)",
          confidence: double.parse(randomConfidence.toStringAsFixed(1)),
          treatment: "Spray Hexaconazole 5 EC or wettable sulfur. Prune infected shoots during dormancy. Keep trees well spaced to encourage airflow.",
          isCertain: true,
        );
      case 'walnut_blight':
        return DiagnosticResult(
          diseaseName: "Walnut Blight (Xanthomonas arboricola)",
          confidence: double.parse((randomConfidence - 5).toStringAsFixed(1)),
          treatment: "Apply copper-based bactericides (e.g. Copper Oxychloride 50 WP) during early pre-bloom stage. Clean tools between trees to prevent transmission.",
          isCertain: true,
        );
      case 'paddy_blast':
        return DiagnosticResult(
          diseaseName: "Paddy Blast (Magnaporthe oryzae)",
          confidence: double.parse(randomConfidence.toStringAsFixed(1)),
          treatment: "Spray Tricyclazole 75 WP or Propiconazole 25 EC. Avoid excess nitrogen fertilizer which fosters fungal growth. Use disease-resistant paddy varieties.",
          isCertain: true,
        );
      case 'healthy':
        return DiagnosticResult(
          diseaseName: "Healthy Crop Leaf",
          confidence: 96.4,
          treatment: "No disease detected. Continue normal cultivation practices and maintain regular monitoring.",
          isCertain: true,
        );
      case 'uncertain':
      default:
        return DiagnosticResult(
          diseaseName: "Uncertain Crop Profile",
          confidence: 34.2, // Below confidence threshold (e.g. < 70.0)
          treatment: "Uncertain — consult your local agriculture extension officer. Do not apply chemicals without expert confirmation.",
          isCertain: false,
        );
    }
  }
}
