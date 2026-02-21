part of 'studio_page.dart';

extension _StudioPagePromptControlsSection on _StudioPageState {
  Future<void> _openPromptControls() async {
    final StudioPromptControls? updated =
        await showModalBottomSheet<StudioPromptControls>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (context) {
            return SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.9,
              child: PromptControlsSheet(initial: _controller.promptControls),
            );
          },
        );

    if (!mounted || updated == null) {
      return;
    }

    _controller.setPromptControls(updated, announceInChat: true);
  }
}
