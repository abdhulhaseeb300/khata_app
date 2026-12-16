import 'dart:io';
import 'package:flutter/material.dart';
import '../Database/model.dart';

class TransactionAccordionTile extends StatelessWidget {
  final Transaction tx;
  final dynamic t;

  const TransactionAccordionTile({
    super.key,
    required this.tx,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final defaultNote = tx.isCredit ? t.creditLabel : t.paymentLabel;

    // Split comma-separated image paths and filter out non-existent files
    final List<String> imagePaths = (tx.imagePath != null && tx.imagePath!.isNotEmpty)
        ? tx.imagePath!.split(',').where((path) => path.trim().isNotEmpty && File(path.trim()).existsSync()).toList()
        : [];
    final bool hasImages = imagePaths.isNotEmpty;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: tx.isCredit ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            tx.isCredit ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            color: tx.isCredit ? Colors.red.shade700 : Colors.green.shade700,
            size: 20,
          ),
        ),
        title: Text(
          tx.note.isEmpty ? defaultNote : tx.note,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Row(
          children: [
            Text(
              '${tx.date.day}/${tx.date.month}/${tx.date.year}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            if (hasImages) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.image_rounded, size: 12, color: Colors.blue),
                    const SizedBox(width: 3),
                    Text(
                      imagePaths.length > 1 ? '${imagePaths.length} Photos Attached' : 'Photo Attached',
                      style: const TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${tx.isCredit ? "+" : "-"} ${t.currency(tx.amount)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: tx.isCredit ? Colors.red.shade700 : Colors.green.shade700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tx.isCredit ? 'Credit' : 'Payment',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
        // Accordion Expanded Content with Horizontal Slide Bar for Multiple Images
        children: [
          if (hasImages)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 16),
                Text(
                  imagePaths.length > 1 ? 'Attached Receipts / Photos (${imagePaths.length}):' : 'Attached Receipt / Photo:',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 160,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: imagePaths.length,
                    itemBuilder: (context, index) {
                      final path = imagePaths[index];
                      return Padding(
                        padding: EdgeInsets.only(right: index == imagePaths.length - 1 ? 0 : 10),
                        child: GestureDetector(
                          onTap: () {
                            // Full-screen image zoom preview when tapped
                            showDialog(
                              context: context,
                              builder: (_) => Dialog(
                                backgroundColor: Colors.transparent,
                                child: Stack(
                                  alignment: Alignment.topRight,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: InteractiveViewer(
                                        child: Image.file(File(path)),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, color: Colors.white, size: 28),
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(path),
                              width: 160,
                              height: 160,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text(
                'No photo attached for this transaction.',
                style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
              ),
            ),
        ],
      ),
    );
  }
}