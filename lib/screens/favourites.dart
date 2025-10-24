import 'package:flutter/material.dart';
import 'package:app_quotes_test/services/quote_service.dart';

class Favourites extends StatefulWidget {
  const Favourites({super.key});

  @override
  State<Favourites> createState() => _FavouritesState();
}

class _FavouritesState extends State<Favourites>
    with SingleTickerProviderStateMixin {
  bool _isTextOverflow(String text, double maxWidth, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 2,
      textDirection: TextDirection.ltr,
      ellipsis: '...',
    )..layout(maxWidth: maxWidth);

    if (tp.didExceedMaxLines) return true;

    final words = text.split(RegExp(r'\s+'));
    for (final w in words) {
      if (w.isEmpty) continue;
      final wtp = TextPainter(
        text: TextSpan(text: w, style: style),
        textDirection: TextDirection.ltr,
      )..layout();

      if (wtp.width > maxWidth) return true;
    }

    return false;
  }

  void _showFullQuoteDialog(BuildContext context, Quote quote) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: _AnimatedDialog(quote: quote),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<Quote>>(
          valueListenable: QuoteService.favouritesNotifier,
          builder: (context, favourites, _) {
            return favourites.isEmpty
                ? const Center(
                    child: Text(
                      "No favourites yet.",
                      style: TextStyle(fontSize: 18),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final availableTextWidth = constraints.maxWidth - 48;

                      return ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: favourites.length,
                        itemBuilder: (context, index) {
                          final quote = favourites[index];
                          final textStyle = const TextStyle(
                            fontSize: 16,
                            color: Colors.black,
                          );

                          final isOverflow = _isTextOverflow(
                            quote.text,
                            availableTextWidth,
                            textStyle,
                          );

                          return Card(
                            color: Colors.grey.shade300,
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: InkWell(
                              onTap: isOverflow
                                  ? () => _showFullQuoteDialog(context, quote)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      quote.text,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textStyle,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      "- ${quote.author}",
                                      style: const TextStyle(
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Spacer(),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          onPressed: () async {
                                            await QuoteService.removeFromFavourites(
                                              quote,
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).hideCurrentSnackBar();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  "Removed from favourites 🗑️",
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
          },
        ),
      ),
    );
  }
}

class _AnimatedDialog extends StatelessWidget {
  final Quote quote;

  const _AnimatedDialog({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      constraints: const BoxConstraints(maxHeight: 400),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(50),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(100),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            quote.author.isNotEmpty ? quote.author : 'Unknown',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quote.text,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                  // const SizedBox(height: 8),
                  // Text(
                  //   "- ${quote.author}",
                  //   style: const TextStyle(
                  //     fontSize: 16,
                  //     color: Colors.white70,
                  //     fontStyle: FontStyle.italic,
                  //   ),
                  // ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Close', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
