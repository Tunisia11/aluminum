import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/services/output_archive.dart';

OutputArchive createPlatformOutputArchive() {
  return const _NoopOutputArchive();
}

class _NoopOutputArchive implements OutputArchive {
  const _NoopOutputArchive();

  @override
  Future<ArchivedOutputs> save(GenerationResult result) async {
    return const ArchivedOutputs();
  }
}
