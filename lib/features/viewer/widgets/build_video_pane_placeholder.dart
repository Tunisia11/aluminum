part of 'build_video_pane.dart';

class _VideoPlaceholder extends StatelessWidget {
  const _VideoPlaceholder({
    required this.title,
    required this.subtitle,
    this.loading = false,
  });

  final String title;
  final String subtitle;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 140;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF071A28),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF1B3A50)),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: compact
                  ? const Icon(
                      Icons.ondemand_video,
                      color: Color(0xFF8EB2C9),
                      size: 28,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (loading)
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          const Icon(
                            Icons.ondemand_video,
                            color: Color(0xFF8EB2C9),
                            size: 34,
                          ),
                        const SizedBox(height: 10),
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFBCD2E2),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
