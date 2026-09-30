import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import '../../services/api_client.dart';
import '../../widgets/category_icon.dart';
import 'category_po_list_screen.dart';

class ChallanCategoryScreen extends StatefulWidget {
  const ChallanCategoryScreen({super.key});
  @override
  State<ChallanCategoryScreen> createState() => _ChallanCategoryScreenState();
}

class _ChallanCategoryScreenState extends State<ChallanCategoryScreen> {
  late Future<List<CategoryOption>> _future;
  static const _order = ['yarn', 'greige', 'processed', 'packaging', 'purchasing'];

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<CategoryOption>> _load() async {
    final list = await ChallanService.categories();
    int rank(CategoryOption c) {
      final i = _order.indexOf(c.code);
      return i == -1 ? 99 : i;
    }
    list.sort((a, b) => rank(a).compareTo(rank(b)));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('What are you receiving?')),
      body: FutureBuilder<List<CategoryOption>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load categories.';
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(msg), const SizedBox(height: 8),
              ElevatedButton(onPressed: () => setState(() => _future = _load()), child: const Text('Retry')),
            ]));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final cats = snap.data!;
          return GridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            children: cats.map((c) {
              final color = categoryColor(c.code);
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryPoListScreen(category: c))),
                child: Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.3))),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(clipBehavior: Clip.none, children: [
                        categoryIcon(c.code, size: 46, color: color),
                        if (c.openPoCount > 0)
                          Positioned(
                            right: -14, top: -8,
                            child: CircleAvatar(radius: 10, backgroundColor: Colors.red, child: Text('${c.openPoCount}', style: const TextStyle(fontSize: 10, color: Colors.white))),
                          ),
                      ]),
                      const SizedBox(height: 12),
                      Text(c.name, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}