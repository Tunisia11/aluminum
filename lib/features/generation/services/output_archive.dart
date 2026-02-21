import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/services/output_archive_stub.dart'
    if (dart.library.io) 'package:aluminum/features/generation/services/output_archive_io.dart';

class ArchivedOutputs {
  const ArchivedOutputs({this.modelPath, this.videoPath, this.directoryPath});

  final String? modelPath;
  final String? videoPath;
  final String? directoryPath;

  bool get hasSavedFiles =>
      (modelPath != null && modelPath!.isNotEmpty) ||
      (videoPath != null && videoPath!.isNotEmpty);
}

abstract class OutputArchive {
  Future<ArchivedOutputs> save(GenerationResult result);
}

class NoopOutputArchive implements OutputArchive {
  const NoopOutputArchive();

  @override
  Future<ArchivedOutputs> save(GenerationResult result) async {
    return const ArchivedOutputs();
  }
}

OutputArchive createOutputArchive() {
  return createPlatformOutputArchive();
}
