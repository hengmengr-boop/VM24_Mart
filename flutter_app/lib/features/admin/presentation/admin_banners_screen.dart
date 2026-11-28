import 'package:flutter/material.dart';

class AdminBannersScreen extends StatefulWidget {
  const AdminBannersScreen({super.key});

  @override
  State<AdminBannersScreen> createState() => _AdminBannersScreenState();
}

class _AdminBannersScreenState extends State<AdminBannersScreen> {
  final List<Map<String, dynamic>> _banners = [
    {
      'id': 'bn-1',
      'name': 'MOMO Fresh Style Hero',
      'headline': 'Fresh Deals Daily • Up to 25% Off',
      'placement': 'Customer Homepage Hero',
      'status': 'Published',
      'impressions': 18420,
      'clicks': 2490,
    },
    {
      'id': 'bn-2',
      'name': 'Totes & Sneakers Carousel',
      'headline': 'Step Into Street & Tote Essentials',
      'placement': 'Homepage Promotional Carousel',
      'status': 'Published',
      'impressions': 11250,
      'clicks': 1320,
    },
    {
      'id': 'bn-3',
      'name': 'Holiday VIP Pre-Sale',
      'headline': 'Early VIP Access: 20% Off Bundles',
      'placement': 'Special Campaign Section',
      'status': 'Scheduled',
      'impressions': 2400,
      'clicks': 195,
    },
  ];

  void _addBanner() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final nameCtrl = TextEditingController(text: 'New Campaign');
        final headlineCtrl = TextEditingController(text: 'Special Offer Up to 30% Off');
        return AlertDialog(
          title: const Text('Create New Promotional Banner'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Campaign Name')),
              const SizedBox(height: 10),
              TextField(controller: headlineCtrl, decoration: const InputDecoration(labelText: 'Headline')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                setState(() {
                  _banners.insert(0, {
                    'id': 'bn-${DateTime.now().millisecondsSinceEpoch}',
                    'name': nameCtrl.text.trim(),
                    'headline': headlineCtrl.text.trim(),
                    'placement': 'Customer Homepage Hero',
                    'status': 'Published',
                    'impressions': 120,
                    'clicks': 14,
                  });
                });
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Banner created and published successfully!')));
              },
              child: const Text('Publish'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Banners & Campaigns Hub', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  const Text('Create, schedule, preview, and publish banners to Web & Mobile App', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _addBanner,
                icon: const Icon(Icons.add),
                label: const Text('Create Banner'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Metrics Grid
          LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final cols = w >= 900 ? 4 : 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MetricCard(title: 'Total Active Banners', value: '${_banners.length}', width: (w - 12) / cols),
                  _MetricCard(title: 'Total Impressions', value: '32,070', width: (w - 12) / cols),
                  _MetricCard(title: 'Total Clicks', value: '4,005', width: (w - 12) / cols),
                  _MetricCard(title: 'Average CTR', value: '12.5%', width: (w - 12) / cols),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text('Campaign Banners List', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _banners.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final b = _banners[index];
                return ListTile(
                  title: Text(b['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${b['headline']} • ${b['placement']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(b['status'], style: const TextStyle(fontSize: 11)),
                        backgroundColor: b['status'] == 'Published' ? const Color(0xFFDCF2E3) : const Color(0xFFFEF3C7),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () {
                          setState(() => _banners.removeAt(index));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Banner deleted')));
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value, required this.width});
  final String title;
  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
              const SizedBox(height: 6),
              Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
