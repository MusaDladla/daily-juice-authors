import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/app_update.dart';
import '../core/juice_date.dart';
import '../core/juice_search.dart';
import '../data/juice_repository.dart';
import '../models/daily_juice.dart';
import '../models/profile.dart';
import 'editor_screen.dart';
import 'profile_screen.dart';
import 'result_screen.dart';
import 'theme.dart';
import 'widgets/brand.dart';
import 'widgets/photo_framer.dart';
import 'widgets/stored_image.dart';

enum _Filter { all, drafts, generated }

const _monthNames = [
  'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', //
  'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER',
];

/// The author's dashboard: start a new Daily Juice, and find any Daily
/// Juice (drafts to continue, or generated ones) by title or date.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.checkForUpdate = AppUpdate.checkOnAndroid});

  /// Looks for a newer version of the app (Android only).
  final Future<AppUpdate?> Function() checkForUpdate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  DateTime? _dateFilter;

  /// A newer version to offer, until the author taps LATER.
  AppUpdate? _update;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    widget.checkForUpdate().then((update) {
      if (mounted && update != null) setState(() => _update = update);
    });
  }

  Future<void> _downloadUpdate(AppUpdate update) async {
    final opened = await launchUrl(
      update.downloadUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The download could not be opened. Try again later.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _create() {
    final state = AppScope.read(context);
    final juice = DailyJuice.create(
      id: JuiceRepository.newId(),
      profile: state.profile!,
      date: DateTime.now(),
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditorScreen(initial: juice, isNew: true),
      ),
    );
  }

  void _openProfile() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));

  Future<void> _pickDateFilter(List<DailyJuice> juices) async {
    final days = juices.map((j) => j.date).toSet();
    final initial = _dateFilter ?? juices.first.date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'SHOW DAILY JUICES FOR',
      // Only days that have a Daily Juice can be chosen.
      selectableDayPredicate: (d) => days.contains(dateOnly(d)),
    );
    if (picked != null) setState(() => _dateFilter = dateOnly(picked));
  }

  void _clearSearch() {
    _search.clear();
    setState(() {
      _dateFilter = null;
      _filter = _Filter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.profile!;
    final juices = state.juices;
    final results = juices.where((j) {
      if (_filter == _Filter.generated && j.status != JuiceStatus.generated) {
        return false;
      }
      if (_filter == _Filter.drafts && j.status != JuiceStatus.draft) {
        return false;
      }
      if (_dateFilter != null && j.date != _dateFilter) return false;
      return matchesQuery(j, _search.text);
    }).toList();
    final searching =
        _search.text.trim().isNotEmpty ||
        _dateFilter != null ||
        _filter != _Filter.all;
    final drafts = juices.where((j) => j.status == JuiceStatus.draft).length;
    final width = MediaQuery.sizeOf(context).width;
    // Two page thumbnails side by side on a phone, more on wider screens.
    final columns = ((width - 20) / 200).floor().clamp(2, 6);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: _Hero(
                  profile: profile,
                  greeting:
                      '${juices.isEmpty ? 'Welcome' : 'Welcome back'}, '
                      '${profile.name.trim()}',
                  onProfile: _openProfile,
                  onCreate: _create,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                sliver: SliverList.list(
                  children: [
                    if (_update case final update?) ...[
                      _UpdateCard(
                        update: update,
                        onDownload: () => _downloadUpdate(update),
                        onLater: () => setState(() => _update = null),
                      ),
                      const SizedBox(height: 18),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            'MY DAILY JUICES',
                            style: Brand.heading(22),
                          ),
                        ),
                        if (juices.isNotEmpty)
                          Text(
                            juices.length == 1
                                ? '1 page'
                                : '${juices.length} pages',
                            style: const TextStyle(
                              color: Brand.muted,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                    if (juices.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _searchField(juices),
                      const SizedBox(height: 10),
                      _FilterSwitch(
                        value: _filter,
                        drafts: drafts,
                        generated: juices.length - drafts,
                        onChanged: (f) => setState(() => _filter = f),
                      ),
                      if (_dateFilter != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InputChip(
                            avatar: const Icon(Icons.event, size: 18),
                            label: Text(friendlyDate(_dateFilter!)),
                            onDeleted: () => setState(() => _dateFilter = null),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                    ],
                  ],
                ),
              ),
              if (results.isEmpty)
                SliverToBoxAdapter(
                  child: _EmptyResults(
                    hasAny: juices.isNotEmpty,
                    searching: searching,
                    onClear: _clearSearch,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.list(
                    children: _groupedGrid(results, columns),
                  ),
                ),
              const SliverToBoxAdapter(
                child: SafeArea(top: false, child: YfcFooter()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchField(List<DailyJuice> juices) {
    final round = BorderRadius.circular(26);
    return TextField(
      controller: _search,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search by title or date',
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: round),
        enabledBorder: OutlineInputBorder(
          borderRadius: round,
          borderSide: const BorderSide(color: Brand.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: round,
          borderSide: const BorderSide(color: Brand.teal, width: 2),
        ),
        prefixIcon: const Icon(Icons.search, color: Brand.muted),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_search.text.isNotEmpty)
              IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: _search.clear,
              ),
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: IconButton.filledTonal(
                tooltip: 'Find by date',
                onPressed: () => _pickDateFilter(juices),
                icon: const Icon(Icons.calendar_month_outlined, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Page thumbnails in rows of [columns], grouped under month headings
  /// ("OCTOBER 2026").
  List<Widget> _groupedGrid(List<DailyJuice> results, int columns) {
    final groups = <String, List<DailyJuice>>{};
    for (final j in results) {
      final m = '${_monthNames[j.date.month - 1]} ${j.date.year}';
      (groups[m] ??= []).add(j);
    }
    final out = <Widget>[];
    for (final MapEntry(key: month, value: items) in groups.entries) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            month,
            style: Brand.heading(
              15,
              color: Brand.tealDark,
            ).copyWith(letterSpacing: 1.2),
          ),
        ),
      );
      for (var i = 0; i < items.length; i += columns) {
        if (i > 0) out.add(const SizedBox(height: 12));
        out.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  Expanded(
                    child: i + c < items.length
                        ? _JuiceCard(juice: items[i + c])
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }
    return out;
  }
}

/// All / Drafts / Generated, as one switch with counts.
class _FilterSwitch extends StatelessWidget {
  const _FilterSwitch({
    required this.value,
    required this.drafts,
    required this.generated,
    required this.onChanged,
  });

  final _Filter value;
  final int drafts;
  final int generated;
  final ValueChanged<_Filter> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: Brand.tealSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        for (final f in _Filter.values)
          Expanded(
            child: Semantics(
              selected: value == f,
              button: true,
              child: Material(
                color: value == f ? Brand.teal : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => onChanged(f),
                  child: SizedBox(
                    height: 40,
                    child: Center(
                      child: Text(
                        switch (f) {
                          _Filter.all => 'All',
                          _Filter.drafts => 'Drafts · $drafts',
                          _Filter.generated => 'Generated · $generated',
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: value == f
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: value == f ? Colors.white : Brand.tealDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// "New version available", with what changed and how to install it.
class _UpdateCard extends StatelessWidget {
  const _UpdateCard({
    required this.update,
    required this.onDownload,
    required this.onLater,
  });

  final AppUpdate update;
  final VoidCallback onDownload;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) => Card(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: SectionStyle.accent, width: 1.5),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.system_update, color: SectionStyle.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'NEW VERSION AVAILABLE (${update.version})',
                  style: Brand.heading(18, color: SectionStyle.accent),
                ),
              ),
            ],
          ),
          if (update.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              update.notes,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Tap DOWNLOAD, then open the downloaded file and tap Update. '
            'Your Daily Juices and profile stay on your phone.',
            style: TextStyle(color: Brand.muted, fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: onLater, child: const Text('LATER')),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: onDownload,
                icon: const Icon(Icons.download),
                label: const Text('DOWNLOAD'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// The teal header: app name, the author's photo, greeting, ministry line
/// and the main button.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.profile,
    required this.greeting,
    required this.onProfile,
    required this.onCreate,
  });

  final Profile profile;
  final String greeting;
  final VoidCallback onProfile;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    const soft = Color(0xD9FFFFFF);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
      child: ColoredBox(
        color: Brand.teal,
        child: Stack(
          children: [
            const Positioned.fill(child: BandStripes()),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: AppNameMark(size: 26)),
                      const SizedBox(width: 12),
                      _ProfilePhoto(profile: profile, onTap: onProfile),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    dayAndMonth(DateTime.now()),
                    style: const TextStyle(color: soft, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(greeting, style: Brand.heading(32, color: Colors.white)),
                  const SizedBox(height: 6),
                  const Text(
                    Ministry.tagline,
                    style: TextStyle(color: soft, fontSize: 13.5),
                  ),
                  const SizedBox(height: 3),
                  const Row(
                    children: [
                      Icon(Icons.public, size: 15, color: soft),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          Ministry.reach,
                          style: TextStyle(color: soft, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _NewJuiceButton(onTap: onCreate),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The coral "NEW DAILY JUICE" button.
class _NewJuiceButton extends StatelessWidget {
  const _NewJuiceButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'New Daily Juice',
    excludeSemantics: true,
    child: Material(
      color: Brand.coral,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0x1F1C1C1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add, size: 26, color: Brand.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEW DAILY JUICE',
                      style: Brand.heading(22).copyWith(letterSpacing: 1),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Write, preview and share a page',
                      style: TextStyle(color: Color(0xCC1C1C1A), fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Brand.ink),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The author's photo (opens the profile), with a small edit badge.
class _ProfilePhoto extends StatelessWidget {
  const _ProfilePhoto({required this.profile, required this.onTap});

  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Edit profile',
    child: GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            padding: const EdgeInsets.all(2),
            child: ClipOval(
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 48,
                  child: StoredImage(
                    path: profile.photoPath,
                    builder: (_, image) =>
                        CroppedPhoto(image: image, crop: profile.photoCrop),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Brand.coral,
                shape: BoxShape.circle,
                border: Border.all(color: Brand.teal, width: 1.5),
              ),
              child: const Icon(Icons.edit, size: 12, color: Brand.ink),
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({
    required this.hasAny,
    required this.searching,
    required this.onClear,
  });

  final bool hasAny;
  final bool searching;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
    child: Column(
      children: [
        Icon(
          hasAny ? Icons.search_off : Icons.auto_stories_outlined,
          size: 40,
          color: Brand.muted,
        ),
        const SizedBox(height: 8),
        Text(
          !hasAny
              ? 'You have not written a Daily Juice yet. Tap “New Daily '
                    'Juice” to start.'
              : 'No Daily Juice matches your search.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Brand.muted, fontSize: 15),
        ),
        if (hasAny && searching)
          TextButton(onPressed: onClear, child: const Text('Show all')),
      ],
    ),
  );
}

/// One Daily Juice: its page, status, title and date.
class _JuiceCard extends StatelessWidget {
  const _JuiceCard({required this.juice});

  final DailyJuice juice;

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this Daily Juice?'),
        content: Text(
          '“${juice.title.isEmpty ? 'Untitled' : juice.title}” will be '
          'permanently deleted from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Brand.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await AppScope.read(context).deleteJuice(juice);
    }
  }

  void _edit(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => EditorScreen(initial: juice)));

  void _view(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ResultScreen(juiceId: juice.id)));

  @override
  Widget build(BuildContext context) {
    final generated = juice.status == JuiceStatus.generated;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => generated ? _view(context) : _edit(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Brand.line)),
              ),
              child: JuiceThumbnail(
                juice: juice,
                width: double.infinity,
                bordered: false,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 0, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          juice.title.trim().isEmpty
                              ? 'UNTITLED'
                              : juice.title.trim().toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Brand.heading(17),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          generated
                              ? shortDate(juice.date)
                              : '${shortDate(juice.date)} · '
                                    'edited ${timeAgo(juice.updatedAt)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Brand.muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _StatusChip(generated: generated),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: PopupMenuButton<String>(
                      tooltip: 'More options',
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.more_vert,
                        size: 20,
                        color: Brand.muted,
                      ),
                      onSelected: (v) {
                        if (v == 'edit') _edit(context);
                        if (v == 'view') _view(context);
                        if (v == 'delete') _delete(context);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(generated ? 'Edit' : 'Continue writing'),
                        ),
                        if (generated)
                          const PopupMenuItem(
                            value: 'view',
                            child: Text('View, save or share'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.generated});

  final bool generated;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 3, 8, 2),
    decoration: BoxDecoration(
      color: generated ? Brand.ok : Brand.coral,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (generated) ...[
          const Icon(Icons.check, size: 12, color: Colors.white),
          const SizedBox(width: 3),
        ],
        Text(
          generated ? 'GENERATED' : 'DRAFT',
          style: TextStyle(
            fontFamily: Brand.condensed,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            letterSpacing: 0.8,
            color: generated ? Colors.white : Brand.ink,
          ),
        ),
      ],
    ),
  );
}
