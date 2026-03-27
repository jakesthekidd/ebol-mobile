import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final _navItems = const [
    NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
    NavigationDestination(icon: Icon(Icons.assignment_outlined), label: 'Workflows'),
    NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
    NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EBOL'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          _DashboardHome(),
          _WorkflowsPlaceholder(),
          _AlertsPlaceholder(),
          _ProfilePlaceholder(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: _navItems,
      ),
    );
  }
}

class _DashboardHome extends StatelessWidget {
  const _DashboardHome();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WelcomeBanner(),
          const SizedBox(height: 24),
          Text('Overview', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _StatsGrid(),
          const SizedBox(height: 24),
          Text('Recent Workflows', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _RecentWorkflowsList(),
        ],
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good morning!',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You have 3 pending\nworkflows today',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.assignment_outlined, color: Colors.white, size: 32),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: const [
        _StatCard(label: 'Active', value: '12', color: AppColors.statusInProgress, icon: Icons.play_circle_outline),
        _StatCard(label: 'Pending', value: '3', color: AppColors.statusPending, icon: Icons.pending_outlined),
        _StatCard(label: 'Completed', value: '47', color: AppColors.statusCompleted, icon: Icons.check_circle_outline),
        _StatCard(label: 'Rejected', value: '2', color: AppColors.statusRejected, icon: Icons.cancel_outlined),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentWorkflowsList extends StatelessWidget {
  const _RecentWorkflowsList();

  static const _workflows = [
    (title: 'Procurement Request #1042', status: 'In Progress', date: 'Mar 27'),
    (title: 'Vendor Onboarding - Acme Corp', status: 'Pending', date: 'Mar 26'),
    (title: 'Contract Review - Q1 2026', status: 'Completed', date: 'Mar 25'),
    (title: 'Budget Approval - Marketing', status: 'Rejected', date: 'Mar 24'),
  ];

  Color _statusColor(String status) => switch (status) {
    'In Progress' => AppColors.statusInProgress,
    'Pending' => AppColors.statusPending,
    'Completed' => AppColors.statusCompleted,
    'Rejected' => AppColors.statusRejected,
    _ => AppColors.statusDraft,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _workflows
          .map(
            (w) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(w.title, style: Theme.of(context).textTheme.titleSmall),
                subtitle: Text(w.date, style: Theme.of(context).textTheme.bodySmall),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor(w.status).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    w.status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _statusColor(w.status),
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _WorkflowsPlaceholder extends StatelessWidget {
  const _WorkflowsPlaceholder();

  @override
  Widget build(BuildContext context) => const Center(child: Text('Workflows — coming soon'));
}

class _AlertsPlaceholder extends StatelessWidget {
  const _AlertsPlaceholder();

  @override
  Widget build(BuildContext context) => const Center(child: Text('Alerts — coming soon'));
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) => const Center(child: Text('Profile — coming soon'));
}
