import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/review_service.dart';
import 'review_screen.dart';

/// Challans waiting for the logged-in category incharge.
class ReviewListScreen extends StatefulWidget {
  const ReviewListScreen({super.key});
  @override
  State<ReviewListScreen> createState() => _ReviewListScreenState();
}

class _ReviewListScreenState extends State<ReviewListScreen> {
  late Future<List<PendingReview>> _future;

  @override
  void initState() {
    super.initState();
    _future = ReviewService.pending();
  }

  void _refresh() => setState(() => _future = ReviewService.pending());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inspect Challans')),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: FutureBuilder<List<PendingReview>>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load challans.';
              return ListView(children: [
                const SizedBox(height: 120),
                Center(child: Text(msg)),
                Center(child: TextButton(onPressed: _refresh, child: const Text('Retry'))),
              ]);
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!;
            if (list.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 120),
                Icon(Icons.task_alt, size: 56, color: Colors.green),
                SizedBox(height: 8),
                Center(child: Text('Nothing waiting for inspection.')),
              ]);
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final c = list[i];
                return Card(
                  child: ListTile(
                    leading: c.thumbnail != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(imageUrl: c.thumbnail!, width: 48, height: 48, fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => const Icon(Icons.receipt_long)),
                          )
                        : const Icon(Icons.receipt_long, size: 36),
                    title: Text('${c.challanNo}  •  ${c.poOrderNo}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text('${c.vendorName}\n${c.categoryName} • ${c.receivedDate} • ${c.receivedBy}'),
                    isThreeLine: true,
                    trailing: c.hasObjection
                        ? const Tooltip(message: 'Gate objection', child: Icon(Icons.warning_amber, color: Colors.deepOrange))
                        : const Icon(Icons.chevron_right),
                    onTap: () async {
                      final done = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(builder: (_) => ReviewScreen(challanId: c.id)),
                      );
                      if (done == true) _refresh();
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
