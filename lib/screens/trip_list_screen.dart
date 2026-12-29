import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../providers/trip_provider.dart';
import '../services/database_helper.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/state_views.dart';
import '../widgets/trip_card.dart';
import 'trip_detail_screen.dart';
import 'trip_form_screen.dart';

class TripListScreen extends StatefulWidget {
  const TripListScreen({super.key});

  @override
  State<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends State<TripListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TripProvider>().loadTrips();
    });
  }

  Future<void> _openCreateTrip() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TripFormScreen()),
    );
  }

  Future<void> _openTripDetail(int tripId) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: tripId)),
    );
    if (!mounted) return;
    await context.read<TripProvider>().loadTrips();
  }

  Future<void> _openEditTrip(TripOverview overview) async {
    final provider = context.read<TripProvider>();
    await provider.loadTripDetail(overview.trip.id!);
    if (!mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TripFormScreen(
          existingTrip: overview.trip,
          existingParticipants: provider.participants,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTrip(TripOverview overview) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Perjalanan?'),
        content: Text(
          'Menghapus perjalanan "${overview.trip.destination}" juga akan '
          'menghapus seluruh peserta, jadwal kegiatan, pengeluaran, dan '
          'checklist yang terkait secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.secondary,
              foregroundColor: Theme.of(dialogContext).colorScheme.onSecondary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final error =
        await context.read<TripProvider>().deleteTrip(overview.trip.id!);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Perjalanan "${overview.trip.destination}" telah dihapus.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final themeProvider = context.watch<ThemeProvider>();
    final tripProvider = context.watch<TripProvider>();
    final hasTrips = tripProvider.trips.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header bersih tanpa eyebrow di atas judul dan tanpa stat duplikat.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const AppBrandLogo(size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rencana Wisata',
                          style: theme.textTheme.titleLarge,
                        ),
                        if (hasTrips) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${tripProvider.trips.length} perjalanan tersimpan offline',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Material(
                    color: colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: colors.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      tooltip: themeProvider.isDarkMode
                          ? 'Ganti ke Mode Terang'
                          : 'Ganti ke Mode Gelap',
                      onPressed: themeProvider.toggleTheme,
                      icon: Icon(
                        themeProvider.isDarkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(theme, tripProvider)),
          ],
        ),
      ),
      floatingActionButton: hasTrips
          ? FloatingActionButton.extended(
              onPressed: _openCreateTrip,
              icon: const Icon(Icons.add),
              label: const Text('Buat Perjalanan'),
            )
          : null,
    );
  }

  Widget _buildBody(ThemeData theme, TripProvider provider) {
    if (provider.isLoadingTrips && provider.trips.isEmpty) {
      return const LoadingStateView(
        message: 'Memuat daftar perjalanan tersimpan...',
      );
    }

    if (provider.tripsError != null && provider.trips.isEmpty) {
      return ErrorStateView(
        title: 'Daftar perjalanan gagal dimuat',
        message: provider.tripsError!,
        retryLabel: 'Muat Ulang Perjalanan',
        onRetry: provider.loadTrips,
      );
    }

    if (provider.trips.isEmpty) {
      return EmptyStateView(
        icon: Icons.explore_outlined,
        title: 'Belum ada rencana perjalanan',
        description:
            'Buat perjalanan pertama untuk mencatat jadwal kegiatan dan '
            'anggaran secara offline di perangkat ini.',
        actionLabel: 'Buat Perjalanan Pertama',
        onAction: _openCreateTrip,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadTrips,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: provider.trips.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final overview = provider.trips[index];
          return TripCard(
            overview: overview,
            index: index,
            featured: index == 0,
            onTap: () => _openTripDetail(overview.trip.id!),
            onEdit: () => _openEditTrip(overview),
            onDelete: () => _confirmDeleteTrip(overview),
          );
        },
      ),
    );
  }
}
